"""Exercise the shell profile and dashboard with isolated state and no desktop bus."""
import itertools
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import unittest

REPO = Path(__file__).resolve().parents[1]
METRICS = {
    "classic": [38, 6, 53, 8, 840, 4, 6, 10, 14, 20, 4, 7, 13, 15, 3, 4, 6],
    "compact": [30, 4, 41, 6, 840, 3, 5, 8, 10, 14, 4, 5, 9, 11, 2, 2, 3],
    "lean": [26, 4, 36, 5, 840, 3, 4, 6, 8, 12, 4, 5, 7, 9, 2, 2, 2],
}
TYPOGRAPHY = ["JetBrainsMono Nerd Font", "JetBrainsMono Nerd Font Mono", 9, 10, 11, 13, 17, 30, 2, 3]


@unittest.skipUnless(shutil.which("qs"), "Quickshell is required")
class LayoutProfilesTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory(prefix="neobrix-layout-")
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        shutil.copytree(REPO / "quickshell/Theme", self.root / "Theme")
        shutil.copyfile(REPO / "tests/fixtures/layout-profile-shell.qml", self.root / "shell.qml")
        self.state = self.root / "state/neobrix"
        runtime = self.root / "run"
        runtime.mkdir(mode=0o700)
        binary = self.root / "bin"
        binary.mkdir()
        for name in ("neobrix-theme", "neobrix-wallpaper", "neobrix-screenshot"):
            command = binary / name
            command.write_text('#!/bin/sh\necho "${0##*/} $*" >> "$HOME/calls"\n')
            command.chmod(0o700)
        self.env = os.environ | {
            "HOME": str(self.root), "XDG_RUNTIME_DIR": str(runtime),
            "XDG_STATE_HOME": str(self.root / "state"), "XDG_CONFIG_HOME": str(self.root / "config"),
            "XDG_DATA_HOME": str(self.root / "data"), "XDG_CACHE_HOME": str(self.root / "cache"),
            "PATH": str(binary) + os.pathsep + os.environ["PATH"],
            "DBUS_SESSION_BUS_ADDRESS": "unix:path=" + str(self.root / "no-bus"),
            "QT_QPA_PLATFORM": "offscreen", "QT_QUICK_BACKEND": "software",
        }
        for name in ("HYPRLAND_INSTANCE_SIGNATURE", "WAYLAND_DISPLAY", "DISPLAY", "QS_CONFIG_PATH"):
            self.env.pop(name, None)

    def launch(self, **variables):
        result = subprocess.run(["qs", "-p", str(self.root / "shell.qml"), "--no-color"],
                                env=self.env | variables, capture_output=True, text=True, timeout=18)
        output = result.stdout + result.stderr
        self.assertEqual(result.returncode, 0, output)
        return output

    def profiles(self, *choices):
        output = self.launch(LAYOUT_CHOICES=json.dumps(choices))
        rows = [json.loads(line.split("PROFILE ", 1)[1]) for line in output.splitlines() if "PROFILE " in line]
        self.assertEqual(len(rows), 1 + len(choices), output)
        return rows

    def test_fresh_invalid_and_persistence_across_restart(self):
        self.assertEqual(self.profiles()[0]["layout"], "classic")
        self.profiles("classic")
        saved = self.state / "layout"
        self.assertTrue(saved.exists(), "An explicit selection should persist on a fresh installation")
        self.assertEqual(saved.read_text(), "classic\n")
        saved.write_text("invalid\n")
        self.assertEqual([row["layout"] for row in self.profiles("compact", "lean", "bad", None)],
                         ["classic", "compact", "lean", "lean", "lean"])
        self.assertEqual(saved.read_text(), "lean\n")
        self.assertEqual(self.profiles()[0]["layout"], "lean")

    def test_every_palette_and_profile_round_trip(self):
        self.state.mkdir(parents=True)
        # Isolate the mode at a known filename while retaining both FileViews.
        theme = self.root / "Theme/Theme.qml"
        mode_file = self.root / "theme-mode"
        theme.write_text(theme.read_text().replace('Quickshell.statePath("theme-mode")', json.dumps(str(mode_file))))
        surfaces = {"neobrix": ["#fcf6ee", "#2e241c"], "lifebinder": ["#fff8ef", "#1d1925"]}
        for family, mode in itertools.product(surfaces, ["dawn", "dusk"]):
            with self.subTest(family=family, mode=mode):
                family_file = self.state / "theme-family"
                family_file.write_text(family + "\n")
                mode_file.write_text(mode + "\n")
                calls = self.root / "calls"
                calls.write_text("")
                rows = self.profiles("compact", "lean", "classic")
                for row, layout in zip(rows, ["classic", "compact", "lean", "classic"]):
                    self.assertEqual(row["layout"], layout)
                    self.assertEqual(row["metrics"], METRICS[layout])
                    self.assertEqual(row["compact"], layout != "classic")
                    self.assertEqual(row["lean"], layout == "lean")
                    self.assertEqual(row["type"], TYPOGRAPHY)
                    self.assertEqual(row["palette"], [family, mode, surfaces[family][int(mode == "dusk")]])
                self.assertEqual(rows[0], rows[-1])
                self.assertEqual(calls.read_text().splitlines(), [f"neobrix-theme {mode} {family}"])
                self.assertEqual(family_file.read_text(), family + "\n")
                self.assertEqual(mode_file.read_text(), mode + "\n")

    def test_layout_ipc_preserves_theme_ipc_and_writes_canonical_state(self):
        from fixtures.layout_services import write_services
        write_services(self.root / "Services")
        shutil.copyfile(REPO / "quickshell/Services/Panels.qml", self.root / "Services/Panels.qml")
        shell = self.root / "shell.qml"
        shell.write_text("""import Quickshell
import qs.Services
ShellRoot { readonly property string current: Panels.current }
""")
        with subprocess.Popen(["qs", "-p", str(shell), "--no-color"], env=self.env,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as process:
            try:
                def call(*args):
                    return subprocess.run(["qs", "ipc", "--pid", str(process.pid), "call", *args],
                                          env=self.env, capture_output=True, text=True, timeout=3)
                deadline = time.monotonic() + 5
                while True:
                    initial = call("layout", "get")
                    if initial.returncode == 0 or time.monotonic() >= deadline:
                        break
                    time.sleep(.05)
                self.assertEqual(initial.stdout.strip(), "classic", initial.stderr)
                self.assertEqual(call("layout", "set", "lean").returncode, 0)
                self.assertEqual(call("layout", "get").stdout.strip(), "lean")
                self.assertEqual(call("theme", "get").stdout.strip(), "dawn")
                self.assertEqual(call("theme", "family").stdout.strip(), "neobrix")
                self.assertEqual((self.state / "layout").read_text(), "lean\n")
            finally:
                process.terminate()
                process.wait(timeout=5)

    def test_pointer_controls_and_responsive_geometry(self):
        from fixtures.layout_services import write_services
        for module in ("Components", "Panels", "Notifications"):
            shutil.copytree(REPO / "quickshell" / module, self.root / module)
        write_services(self.root / "Services")
        # Qt offscreen has no layer-shell backend. Keep the real popup content,
        # focus scope and scrim, substituting only its platform window.
        popup = self.root / "Components/BrixPopup.qml"
        source = popup.read_text().replace("PanelWindow {", "FloatingWindow {", 1)
        popup.write_text("\n".join(line for line in source.splitlines()
            if not line.strip().startswith(("anchors { top: true; bottom: true; left: true; right: true }",
                                            "exclusionMode:", "WlrLayershell.", "mask: open ?"))))
        shutil.copyfile(REPO / "tests/fixtures/layout-dashboard-shell.qml", self.root / "shell.qml")
        for width, layout in [(1000, "compact"), (1000, "lean"), (320, "compact"), (320, "lean")]:
            with self.subTest(width=width, layout=layout):
                self.state.mkdir(exist_ok=True, parents=True)
                (self.state / "layout").write_text(layout + "\n")
                (self.root / "calls").write_text("")
                (self.root / "reloading").unlink(missing_ok=True)
                output = self.launch(VIEWPORT=str(width), PROFILE_NAME=layout)
                self.assertIn("DASHBOARD_PASS", output, output)
                self.assertNotIn("DASHBOARD_FAIL", output, output)
                calls = (self.root / "calls").read_text().splitlines()
                self.assertIn("neobrix-screenshot region", calls)
                self.assertIn("neobrix-wallpaper next", calls)
