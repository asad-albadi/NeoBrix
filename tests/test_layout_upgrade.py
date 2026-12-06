"""Exercise a running pre-profile Quickshell across the configuration symlink swap."""
import io
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import time
import unittest

from fixtures.layout_services import write_services

REPO = Path(__file__).resolve().parents[1]
ORIGINAL = "cd1a2e56fea587bd45c6bb76a195aecc01cd7be7"
MODULES = ("Theme", "Services", "Components", "Panels", "Notifications")
ENTRY = """import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Panels
import qs.Services

ShellRoot {
    id: fixture
    readonly property bool ready: ShellControl.ready
    property bool captured: false
    ControlCenter {
        id: center
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region {}
    }
    IpcHandler {
        target: "fixture"
        function capture(): void {
            if (!center.open || !center.visible) return;
            const card = Array.from(center.content).find(child => child.shadowOffset !== undefined);
            card.grabToImage(result => { fixture.captured = result.saveToFile(Quickshell.env("HOME") + "/center.ppm"); });
        }
        function captured(): bool {
            return fixture.captured;
        }
    }
}
"""


def prepare(config):
    panels = (config / "Services/Panels.qml").read_text()
    shell_control = (config / "Services/ShellControl.qml").read_text()
    shutil.rmtree(config / "Services")
    write_services(config / "Services")
    # Keep the production panel and reload IPC, without registering desktop shortcuts.
    (config / "Services/Panels.qml").write_text(panels.split("    GlobalShortcut {")[0] + "}\n")
    (config / "Services/ShellControl.qml").write_text(shell_control)
    with (config / "Services/qmldir").open("a") as registry:
        registry.write("singleton ShellControl 1.0 ShellControl.qml\n")
    (config / "shell.qml").write_text(ENTRY)


@unittest.skipUnless(shutil.which("qs") and os.environ.get("NEOBRIX_TEST_WAYLAND_DISPLAY"),
                     "set NEOBRIX_TEST_WAYLAND_DISPLAY to a native layer-shell socket")
class LayoutUpgradeTest(unittest.TestCase):
    def test_original_shell_reloads_feature_on_same_pid(self):
        with tempfile.TemporaryDirectory(prefix="neobrix-upgrade-") as temp:
            root = Path(temp)
            original = root / "original"
            feature = root / "feature"
            archive = subprocess.check_output(["git", "archive", ORIGINAL, *["quickshell/" + m for m in MODULES]], cwd=REPO)
            with tarfile.open(fileobj=io.BytesIO(archive)) as files:
                files.extractall(original, filter="data")
            for module in MODULES:
                shutil.copytree(REPO / "quickshell" / module, feature / "quickshell" / module)
            for config in (original, feature):
                prepare(config / "quickshell")

            installed = root / "config/quickshell/neobrix"
            installed.parent.mkdir(parents=True)
            installed.symlink_to(original / "quickshell", target_is_directory=True)
            run = root / "run"
            run.mkdir(mode=0o700)
            binary = root / "bin"
            binary.mkdir()
            theme = binary / "neobrix-theme"
            theme.write_text("#!/bin/sh\nexit 0\n")
            theme.chmod(0o700)
            display = Path(os.environ["NEOBRIX_TEST_WAYLAND_DISPLAY"])
            self.assertTrue(display.is_absolute() and display.is_socket(), "Pass an absolute Wayland socket path")
            env = {"HOME": temp, "XDG_CONFIG_HOME": str(root / "config"), "XDG_STATE_HOME": str(root / "state"),
                   "XDG_DATA_HOME": str(root / "data"), "XDG_CACHE_HOME": str(root / "cache"), "XDG_RUNTIME_DIR": str(run),
                   "LANG": "C.UTF-8", "PATH": str(binary), "WAYLAND_DISPLAY": str(display), "QT_QPA_PLATFORM": "wayland",
                   "QT_QUICK_BACKEND": "software", "DBUS_SESSION_BUS_ADDRESS": "unix:path=" + str(run / "no-bus")}
            qs = shutil.which("qs")
            log = root / "upgrade.log"
            with log.open("w") as out, subprocess.Popen([qs, "-c", "neobrix", "--no-color"], env=env,
                                                        stdout=out, stderr=subprocess.STDOUT) as process:
                def call(*args):
                    return subprocess.run([qs, "ipc", "--pid", str(process.pid), "call", *args],
                                          env=env, capture_output=True, text=True, timeout=3)
                def until(condition):
                    end = time.monotonic() + 5
                    while time.monotonic() < end and process.poll() is None:
                        if condition():
                            return
                        time.sleep(.05)
                    self.fail(str(call("theme", "get")) + "\n" + log.read_text())
                try:
                    until(lambda: call("theme", "get").stdout.strip() == "dawn")
                    self.assertNotEqual(call("layout", "get").stdout.strip(), "classic")
                    pending = installed.with_name(".pending")
                    pending.symlink_to(feature / "quickshell", target_is_directory=True)
                    pending.replace(installed)
                    self.assertEqual(call("shell", "reload").returncode, 0)
                    until(lambda: call("layout", "get").stdout.strip() == "classic")
                    self.assertEqual(call("layout", "set", "compact").returncode, 0)
                    self.assertEqual(call("layout", "get").stdout.strip(), "compact")
                    self.assertEqual(call("panels", "open", "control").returncode, 0)
                    until(lambda: call("panels", "state").stdout.strip() == "control")
                    call("fixture", "capture")
                    until(lambda: call("fixture", "captured").stdout.strip() == "true")
                    with (root / "center.ppm").open("rb") as frame:
                        self.assertEqual(frame.readline(), b"P6\n")
                        width, height = map(int, frame.readline().split())
                        self.assertGreater(min(width, height), 100)
                        self.assertEqual(frame.readline(), b"255\n")
                        pixels = iter(frame.read())
                        self.assertGreater(len(set(zip(pixels, pixels, pixels))), 16)
                    self.assertIsNone(process.poll())
                finally:
                    process.terminate()
                    process.wait(timeout=5)
