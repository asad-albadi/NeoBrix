"""Fit the production bar and exercise its real input paths with synthetic hardware."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import unittest

from fixtures.layout_services import write_services

REPO = Path(__file__).resolve().parents[1]


@unittest.skipUnless(shutil.which("node"), "Node is required")
class BarBudgetTest(unittest.TestCase):
    def test_fitting_order_and_bounded_islands(self):
        layout = REPO / "quickshell/Bar/BarLayout.js"
        self.assertTrue(layout.is_file(), "Missing deterministic bar width budget")
        check = """
const input = {gap: 6, leftMinimum: 42, title: 250, workspace: 130, media: 170,
               rightMinimum: 108, statusWidths: [24,18,18,18,18,45,22], statusGap: 5,
               trayCount: 4, trayWidth: 18, trayGap: 3, trayDecoration: 12, overflowWidth: 24};
const assert = require("node:assert/strict");
for (const width of [1280, 1920]) {
    const r = fit({...input, width});
    assert.deepEqual([r.trayCount,r.statusCount,r.mediaVisible,r.leftWidth,r.centerWidth],
                     [4,7,true,292,306]);
}
const mid = fit({...input, width: 650});
assert.deepEqual([mid.trayCount,mid.statusCount,mid.mediaVisible], [4,7,false]);
assert.ok(mid.leftWidth < 292);
let partialTray = false, partialStatus = false;
for (let width = 320; width <= 1280; width++) {
    const i = {...input, width, workspace: 300, trayCount: 20, title: 4000};
    const r = fit(i);
    assert.ok(r.leftWidth >= 42 && r.rightWidth >= 108 && r.workspaceWidth >= 80);
    assert.ok(r.leftWidth + r.centerWidth + r.rightWidth + 2*i.gap <= width);
    if (r.statusCount < 7) { assert.equal(r.trayCount, 0); partialStatus = true; }
    if (r.trayCount > 0 && r.trayCount < 20) partialTray = true;
    if (r.trayCount < 20 || r.statusCount < 7) assert.equal(r.mediaVisible, false);
    if (width === 320) assert.ok(r.workspaceWidth < i.workspace);
}
assert.ok(partialStatus && partialTray);
"""
        subprocess.run(["node", "-e", layout.read_text() + check], check=True)


@unittest.skipUnless(shutil.which("qs"), "Quickshell is required")
class BarInputTest(unittest.TestCase):
    def test_compact_bar_and_overflow_routes(self):
        self.run_case("bar")

    def test_center_and_left_controls_after_profile_and_palette_round_trips(self):
        self.run_case("centering")

    def test_scroll_and_select_last_sink_and_source(self):
        self.run_case("devices")

    def test_single_device_without_default(self):
        self.run_case("recovery")

    def test_device_hints_distinguish_long_names_before_selection(self):
        self.run_case("hints")

    def test_direct_tray_menu_releases_dismissed_item(self):
        self.run_case("tray")

    def test_origin_through_handoff_unmap_and_reopen(self):
        self.run_case("screens")

    def test_short_calendar_includes_bottom_week(self):
        self.run_case("calendar")

    def run_case(self, case):
        with tempfile.TemporaryDirectory(prefix="neobrix-bar-") as path:
            root = Path(path)
            for module in ("Components", "Theme", "Bar", "Panels", "Notifications", "Launcher"):
                shutil.copytree(REPO / "quickshell" / module, root / module)
            write_services(root / "Services")
            shutil.copyfile(REPO / "quickshell/Services/Panels.qml", root / "Services/Panels.qml")
            shutil.copyfile(REPO / "tests/fixtures/layout-bar-shell.qml", root / "shell.qml")
            def rewrite(file, old, new):
                file = root / file
                file.write_text(file.read_text().replace(old, new))
            # Only substitute boundaries unavailable offscreen: the layer shell,
            # Hyprland, the StatusNotifierWatcher, and the hardware services.
            for file in ("Components/BrixPopup.qml", "Bar/Bar.qml"):
                rewrite(file, "PanelWindow {", "FloatingWindow {")
                (root / file).write_text("\n".join(line for line in (root / file).read_text().splitlines()
                    if not line.strip().startswith(("anchors { top: true;", "exclusiveZone:",
                                                    "WlrLayershell.", "exclusionMode:", "mask: open ?"))))
            rewrite("Bar/Tray.qml", "SystemTray.items ? SystemTray.items.values : []", "Fixture.tray")
            rewrite("Bar/Tray.qml", "import qs.Components", "import qs.Components\nimport qs.Services")
            rewrite("Bar/Workspaces.qml", "Hyprland.workspaces ? Hyprland.workspaces.values : []", "Fixture.workspaces")
            rewrite("Bar/TrayMenu.qml", "import qs.Components", "import qs.Components\nimport qs.Services")
            rewrite("Bar/TrayMenu.qml", "opener.children ? opener.children.values : []", "Fixture.menuEntries")
            if case == "tray":
                rewrite("Bar/TrayMenu.qml", "property var trayItem:", "property alias menuHandle: opener.menu\n    property var trayItem:")
                rewrite("Bar/TrayMenu.qml", "QsMenuOpener {\n        id: opener", "QtObject {\n        property var menu\n        id: opener")
            rewrite("Bar/TrayMenu.qml", "menu: entryCol.modelData", "menu: null")
            rewrite("Bar/Bar.qml", "Hyprland.monitorFor(bar.screen)", "null")
            rewrite("Bar/ActiveWindow.qml", "Hyprland.activeToplevel", "Fixture.toplevel")
            rewrite("Bar/ActiveWindow.qml", "Hyprland.focusedWorkspace", "Fixture.focusedWorkspace")
            services = root / "Services"
            with (services / "qmldir").open("a") as qmldir:
                qmldir.write("singleton Apps 1.0 Apps.qml\nsingleton Fixture 1.0 Fixture.qml\nsingleton Keyboard 1.0 Keyboard.qml\nsingleton Hypr 1.0 Hypr.qml\n")
            (services / "Apps.qml").write_text("""pragma Singleton
import QtQuick
QtObject { property var all: []; function search(text) { return []; } }""")
            (services / "Fixture.qml").write_text("""pragma Singleton
import QtQuick
QtObject {
    property var tray: []; property var workspaces: []; property var menuEntries: []; property int triggered: -1
    property var focusedWorkspace: ({id: 10})
    property var toplevel: ({title: "Very long window title ".repeat(80), address: "fixture",
                             lastIpcObject: ({}), workspace: focusedWorkspace})
}""")
            (services / "Keyboard.qml").write_text("""pragma Singleton
import QtQuick
QtObject { property bool available: true; property string label: "EN"; property string layoutName: "English" }""")
            (services / "Hypr.qml").write_text("""pragma Singleton
import QtQuick
QtObject {
    property int chosen: 0; property string addressed: ""; property string cycled: ""
    function focusWorkspaceRelative(dir) { cycled = dir }
    function focusWorkspace(id) { chosen = id }
    function focusWindow(address) { addressed = "focus " + address }
    function closeWindow(address) { addressed = "close " + address }
}""")
            rewrite("Services/Hw.qml", "QtObject {", "QtObject {\n property bool hasBattery: true")
            rewrite("Services/Bt.qml", "QtObject {", "QtObject {\n function toggle() { enabled = !enabled }")
            rewrite("Services/Audio.qml", "QtObject {", """QtObject {
                property var sources: []
                property var source: sources[0] ?? null
                function setDefaultSource(node) { source = node }
                function stepVolume(v) { volume += v }""")
            rewrite("Services/Notifs.qml", "QtObject {", """QtObject {
                property bool hasUnread: true
                property int unreadCount: 12
                function clearHistory() { unreadCount = 0 }""")
            rewrite("Services/Net.qml", "QtObject {", """QtObject {
                property string typeLabel: "Wired"
                property string interfaceName: "en0"
                property string ipv4: ""
                property string connectionName: "Wired fixture" """)
            runtime = root / "runtime"
            runtime.mkdir(mode=0o700)
            binary = root / "bin"
            binary.mkdir()
            theme = binary / "neobrix-theme"
            theme.write_text("#!/bin/sh\nexit 0\n")
            theme.chmod(0o700)
            screens = root / "screens.json"
            screens.write_text(json.dumps({"screens": [
                {"name": "Wide", "x": 0, "y": 0, "width": 1920, "height": 1080},
                {"name": "Narrow", "x": 1920, "y": 0, "width": 320, "height": 620}]}))
            env = os.environ | {"QT_QPA_PLATFORM": "offscreen:configfile=" + str(screens), "QT_QUICK_BACKEND": "software",
                "BAR_CASE": case, "HOME": path, "XDG_RUNTIME_DIR": str(runtime), "XDG_STATE_HOME": str(root / "state"),
                "XDG_CONFIG_HOME": str(root / "config"), "XDG_CACHE_HOME": str(root / "cache"),
                "XDG_DATA_HOME": str(root / "data"), "PATH": str(binary) + os.pathsep + os.environ["PATH"],
                "DBUS_SESSION_BUS_ADDRESS": "unix:path=" + str(root / "no-bus")}
            for key in ("DISPLAY", "WAYLAND_DISPLAY", "HYPRLAND_INSTANCE_SIGNATURE", "QS_CONFIG_PATH"):
                env.pop(key, None)
            result = subprocess.run(["qs", "-p", str(root / "shell.qml"), "--no-color"],
                                    capture_output=True, text=True, timeout=15, env=env)
            log = result.stdout + result.stderr
            self.assertEqual(result.returncode, 0, log)
            self.assertIn("BAR_PASS", log, log)
            self.assertNotIn("BAR_FAIL", log, log)
            self.assertNotRegex(log, r"TypeError|ReferenceError|Binding loop|Unable to assign")
