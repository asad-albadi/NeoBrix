"""Palette selection must reach generators and survive shell restarts."""
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile
import unittest

from test_theme_contrast import contrast


REPO = Path(__file__).resolve().parents[1]
PALETTE = REPO / "scripts/lib/palette.sh"


class PaletteFamiliesTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="neobrix-palettes-")
        self.addCleanup(self.temp.cleanup)
        self.home = Path(self.temp.name)
        self.env = os.environ | {
            "HOME": str(self.home),
            "XDG_CONFIG_HOME": str(self.home / "config"),
            "XDG_STATE_HOME": str(self.home / "state"),
        }
        self.env.pop("NEOBRIX_PALETTE_FAMILY", None)

    def palette(self, mode="dawn", family=None, env=None):
        names = "DESKTOP BG BG_DEEP FG FG_DIM PRIMARY OUTLINE N_RED N_GREEN N_YELLOW N_BLUE N_MAGENTA N_CYAN N_WHITE B_BLACK B_RED B_GREEN B_YELLOW B_BLUE B_MAGENTA B_CYAN B_WHITE INK_PRIMARY INK_SECONDARY INK_TERTIARY INK_PINK INK_ERROR INK_WARNING INK_INFO"
        command = (
            "source " + shlex.quote(str(PALETTE)) + "\n"
            'neobrix_palette "$@" || exit $?\n'
            'for name in ' + names + '; do printf "%s=%s\\n" "$name" "${!name}"; done\n'
        )
        args = ["bash", "-c", command, "palette", mode]
        if family is not None:
            args.append(family)
        result = subprocess.run(args, env=env or self.env, capture_output=True,
                                text=True, timeout=10)
        self.assertEqual(result.returncode, 0, result.stderr)
        return dict(line.split("=", 1) for line in result.stdout.splitlines())

    def test_original_palette_is_the_default(self):
        self.assertEqual(self.palette()["PRIMARY"], "f6a97e")
        self.assertEqual(self.palette("dusk")["BG"], "2e241c")

    def test_lifebinder_has_light_and_dark_palettes(self):
        light = self.palette("dawn", "lifebinder")
        dark = self.palette("dusk", "lifebinder")
        self.assertEqual(light["PRIMARY"], "cde8b5")
        self.assertEqual(light["BG"], "fff8ef")
        self.assertEqual(dark["PRIMARY"], "cde8b5")
        self.assertEqual(dark["BG"], "1d1925")

    def test_saved_family_reaches_standalone_generators(self):
        state = self.home / "state/neobrix/theme-family"
        state.parent.mkdir(parents=True)
        state.write_text("lifebinder\n")
        self.assertEqual(self.palette()["BG"], "fff8ef")
        env = self.env | {"NEOBRIX_PALETTE_FAMILY": "neobrix"}
        self.assertEqual(self.palette(env=env)["BG"], "fcf6ee")
        state.write_text("unknown-future-family\n")
        self.assertEqual(self.palette()["BG"], "fcf6ee")

    def test_lifebinder_light_terminal_and_editor_inks_are_readable(self):
        palette = self.palette("dawn", "lifebinder")
        foregrounds = [value for key, value in palette.items()
                       if key.startswith(("N_", "B_", "INK_")) or key in ("FG", "FG_DIM")]
        failures = [(color, background, contrast(color, background))
                    for background in (palette["BG"], palette["DESKTOP"], palette["BG_DEEP"])
                    for color in foregrounds if contrast(color, background) < 4.5]
        self.assertEqual(failures, [])

    def test_editor_generation_uses_selected_family_and_preserves_settings(self):
        (self.home / ".cursor").mkdir()
        settings = self.home / "config/Cursor/User/settings.json"
        settings.parent.mkdir(parents=True)
        settings.write_text('{"editor.fontSize": 17, "editor.fontFamily": "My Font"}')
        env = self.env | {"NEOBRIX_PALETTE_FAMILY": "lifebinder"}
        subprocess.run([str(REPO / "scripts/neobrix-generate-editor-theme"), "dawn"],
                       env=env, check=True, capture_output=True, text=True, timeout=20)
        generated = json.loads((self.home / ".cursor/extensions/neobrix-theme/themes/neobrix-dawn.json").read_text())
        self.assertEqual(generated["colors"]["editor.background"], "#fff8ef")
        self.assertEqual(generated["colors"]["button.background"], "#cde8b5")
        saved = json.loads(settings.read_text())
        self.assertEqual(saved["editor.fontSize"], 17)
        self.assertEqual(saved["editor.fontFamily"], "My Font")

    @unittest.skipUnless(shutil.which("lua"), "Lua is required")
    def test_hyprland_colors_apply_live_and_survive_configuration_reload(self):
        # Removing the live apply, startup load or any palette role must break
        # this check. Execute the emitted Lua and real appearance module.
        generator = REPO / "scripts/neobrix-generate-hypr-theme"
        self.assertTrue(generator.exists(), "Hyprland still uses a fixed Dawn palette")
        binary = self.home / "bin"
        binary.mkdir()
        helper = binary / "hyprctl"
        helper.write_text('#!/bin/sh\n[ "$1" = eval ] || exit 7\ncase "$2" in --*) exit 0 ;; esac\nprintf \'%s\\n\' "$2" > "$HYPR_TEST_LIVE"\n')
        helper.chmod(0o700)
        live = self.home / "live.lua"
        env = self.env | {"PATH": str(binary) + os.pathsep + self.env["PATH"],
                          "HYPRLAND_INSTANCE_SIGNATURE": "isolated-test", "HYPR_TEST_LIVE": str(live)}
        capture = self.home / "capture.lua"
        capture.write_text('''local actual = {}
local function merge(target, value)
    for key, v in pairs(value) do
        if type(v) == "table" then
            target[key] = target[key] or {}; merge(target[key], v)
        else target[key] = v end
    end
end
hl = { config = function(value) merge(actual, value) end }
if arg[2] == "reload" then
    local appearance = dofile(arg[1])
    appearance({ palette = { peach="rgba(f6a97eff)", ink="rgba(171210ff)",
        ink_soft="rgba(17121080)", lavender="rgba(c4aef2ff)", cream="rgba(f0e2d2ff)" } })
else dofile(arg[1]) end
print(actual.general.col.active_border)
print(actual.general.col.inactive_border)
print(actual.group.col.border_locked_active)
print(actual.group.groupbar.col.inactive)
print(actual.group.groupbar.text_color_inactive)
''')
        for family, mode, active, inactive, locked, surface, foreground in (
            ("lifebinder", "dawn", "cde8b5", "242424", "d5c2ef", "eae2d6", "191919"),
            ("lifebinder", "dusk", "cde8b5", "3b3444", "d5c2ef", "2b2634", "f5eee3"),
            ("neobrix", "dawn", "f6a97e", "171210", "c4aef2", "f0e2d2", "1e1815"),
            ("neobrix", "dusk", "f0a377", "0d0a08", "b9a2ec", "191310", "f6ede2"),
        ):
            with self.subTest(family=family, mode=mode):
                selected = env | {"NEOBRIX_PALETTE_FAMILY": family}
                subprocess.run([str(generator), mode], env=selected, check=True,
                               capture_output=True, text=True, timeout=10)
                want = ["rgba(" + color + "ff)" for color in (active, inactive, locked, surface, foreground)]
                for target, kind in ((live, "live"), (REPO / "hypr/config/appearance.lua", "reload")):
                    result = subprocess.run(["lua", str(capture), str(target), kind], env=selected,
                                            capture_output=True, text=True, timeout=10)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assertEqual(result.stdout.splitlines(), want)

    @unittest.skipUnless(shutil.which("magick"), "ImageMagick is required")
    def test_wallpapers_offer_only_the_selected_family_and_keep_custom_images(self):
        wallpapers = self.home / "data/neobrix/wallpapers"
        env = self.env | {"XDG_DATA_HOME": str(self.home / "data")}
        subprocess.run([str(REPO / "scripts/neobrix-generate-wallpapers"), str(wallpapers), "160x90"],
                       env=env, check=True, capture_output=True, text=True, timeout=30)
        variants = ("", "-blocks", "-wadi", "-courtyard", "-switchyard", "-paper-stack")
        expected = {
            family: {f"{family}{variant}-{mode}.png" for variant in variants for mode in ("dawn", "dusk")}
            for family in ("neobrix", "lifebinder")
        }
        self.assertEqual({path.name for path in wallpapers.glob("*.png")},
                         expected["neobrix"] | expected["lifebinder"])
        custom = wallpapers / "My photo.png"
        custom.write_bytes(b"custom image")
        for family in ("neobrix", "lifebinder"):
            result = subprocess.run([str(REPO / "scripts/neobrix-wallpaper"), "list"],
                                    env=env | {"NEOBRIX_PALETTE_FAMILY": family},
                                    check=True, capture_output=True, text=True, timeout=10)
            names = [Path(path).name for path in result.stdout.splitlines()]
            self.assertEqual(set(names), expected[family] | {custom.name})

        existing = wallpapers / "neobrix-dawn.png"
        existing.write_bytes(b"existing wallpaper")
        missing = wallpapers / "lifebinder-paper-stack-dusk.png"
        missing.unlink()
        subprocess.run([str(REPO / "scripts/neobrix-generate-wallpapers"), str(wallpapers),
                        "160x90", "all", "--missing"],
                       env=env, check=True, capture_output=True, text=True, timeout=30)
        self.assertEqual(existing.read_bytes(), b"existing wallpaper")
        self.assertEqual(custom.read_bytes(), b"custom image")
        self.assertTrue(missing.read_bytes().startswith(b"\x89PNG\r\n\x1a\n"))



@unittest.skipUnless(shutil.which("qs"), "Quickshell is required")
class PaletteFamilyRuntimeTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="neobrix-palette-runtime-")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.state = self.root / "state/neobrix"
        self.state.mkdir(parents=True)
        module = self.root / "Theme"
        module.mkdir()
        source = (REPO / "quickshell/Theme/Theme.qml").read_text().replace(
            'Quickshell.statePath("theme-mode")', json.dumps(str(self.root / "theme-mode")))
        shutil.copyfile(REPO / "quickshell/Theme/LayoutProfiles.js", module / "LayoutProfiles.js")
        (module / "Theme.qml").write_text(source)
        (module / "qmldir").write_text("singleton Theme 1.0 Theme.qml\n")
        binary = self.root / "bin"
        binary.mkdir()
        helper = binary / "neobrix-theme"
        helper.write_text('''#!/usr/bin/python3
import os, sys, time
from pathlib import Path
log = Path(os.environ["PALETTE_TEST_CALLS"])
assert os.environ.get("NEOBRIX_PALETTE_PERSIST") == "0"
with log.open("a") as stream:
    stream.write("start " + " ".join(sys.argv[1:]) + "\\n")
time.sleep(0.12)
with log.open("a") as stream:
    stream.write("end " + " ".join(sys.argv[1:]) + "\\n")
''')
        helper.chmod(0o700)
        self.env = os.environ | {
            "HOME": str(self.root), "XDG_STATE_HOME": str(self.root / "state"),
            "XDG_CONFIG_HOME": str(self.root / "config"), "QT_QPA_PLATFORM": "offscreen",
            "PATH": str(binary) + os.pathsep + os.environ["PATH"],
            "PALETTE_TEST_CALLS": str(self.root / "calls"),
        }
        self.env.pop("QS_CONFIG_PATH", None)
        (self.root / "shell.qml").write_text('''import QtQuick
import Quickshell
import "Theme"
ShellRoot {
    readonly property string family: Theme.family
    property bool changed: false
    property int ticks: 0
    function fail(message) { console.log("PALETTE_TEST_FAIL " + message); Qt.quit(); }
    Timer {
        interval: 20; running: true; repeat: true
        onTriggered: {
            if (++ticks > 250) return fail("application queue timed out");
            if (Theme.applying) return;
            if (!changed) {
                const expected = JSON.parse(Quickshell.env("PALETTE_TEST_EXPECTED"));
                if (Theme.family !== expected.family || Theme.mode !== expected.mode
                    || String(Theme.surface).toLowerCase() !== expected.surface)
                    return fail("saved palette was not restored");
                const idle = expected.family === "lifebinder" ? "#cde8b5" : (expected.mode === "dusk" ? "#ee9bb0" : "#f5a8bc");
                const open = expected.family === "lifebinder" ? "#b8dfea" : (expected.mode === "dusk" ? "#f0a377" : "#f6a97e");
                if (String(Theme.controlAccent).toLowerCase() !== idle
                    || String(Theme.controlActiveAccent).toLowerCase() !== open)
                    return fail("control button did not follow palette");
                if (Theme.border !== 2 || Theme.radiusMd !== 13 || Theme.shadowMd !== 4
                    || Theme.fontFamily !== "JetBrainsMono Nerd Font")
                    return fail("geometry or typography changed");
                changed = true;
                if (Quickshell.env("PALETTE_TEST_RAPID") === "1") {
                    Theme.setFamily("lifebinder");
                    Theme.setMode("dusk");
                    Theme.setFamily("neobrix");
                    Theme.setFamily("lifebinder");
                    return;
                }
            }
            if (Theme.applicationError !== "") return fail(Theme.applicationError);
            console.log("PALETTE_TEST_PASS " + Theme.family + " " + Theme.mode);
            Qt.quit();
        }
    }
}''')

    def run_shell(self, family, mode, surface, rapid=False):
        env = self.env | {
            "PALETTE_TEST_EXPECTED": json.dumps(dict(family=family, mode=mode, surface=surface)),
            "PALETTE_TEST_RAPID": "1" if rapid else "0",
        }
        result = subprocess.run(["qs", "-p", str(self.root / "shell.qml"), "--no-color"],
                                env=env, capture_output=True, text=True, timeout=12)
        output = result.stdout + result.stderr
        self.assertEqual(result.returncode, 0, output)
        self.assertIn("PALETTE_TEST_PASS", output)
        self.assertNotIn("PALETTE_TEST_FAIL", output)

    def test_all_four_palettes_restore_without_changing_geometry(self):
        for family, mode, surface in (
            ("neobrix", "dawn", "#fcf6ee"), ("neobrix", "dusk", "#2e241c"),
            ("lifebinder", "dawn", "#fff8ef"), ("lifebinder", "dusk", "#1d1925"),
        ):
            with self.subTest(family=family, mode=mode):
                (self.state / "theme-family").write_text(family + "\n")
                (self.root / "theme-mode").write_text(mode + "\n")
                self.run_shell(family, mode, surface)

    def test_appearance_selectors_change_all_four_palettes_without_layout_shift(self):
        shutil.copytree(REPO / "quickshell/Components", self.root / "Components")
        panels = self.root / "Panels"
        panels.mkdir()
        shutil.copyfile(REPO / "quickshell/Panels/OtherTab.qml", panels / "OtherTab.qml")
        services = self.root / "Services"
        services.mkdir()
        (services / "qmldir").write_text("singleton WorkspaceMode 1.0 WorkspaceMode.qml\n")
        (services / "WorkspaceMode.qml").write_text('''pragma Singleton
import QtQuick
QtObject {
    property bool enabled: true
    property int spaces: 5
    function refresh() {}
    function setEnabled(value) { enabled = value; }
    function setSpaces(value) { spaces = value; }
}''')
        (self.root / "shell.qml").write_text('''import QtQuick
import QtTest
import Quickshell
import "Theme"
import "Panels"
ShellRoot {
    FloatingWindow {
        id: testWindow
        implicitWidth: 812; implicitHeight: 450; visible: true
        OtherTab { id: body; anchors.fill: parent }
    }
    TestCase {
        id: checks
        when: false
        function find(item, predicate) {
            if (predicate(item)) return item;
            for (const child of item.children || []) {
                const match = find(child, predicate);
                if (match) return match;
            }
            return null;
        }
        function ensure(value, message) { if (!value) throw new Error(message); }
        function pick(select, value) {
            mouseClick(select, select.width / 2, 13);
            wait(30);
            ensure(select.open, "selector did not open");
            const index = select.options.findIndex(option => option.value === value);
            ensure(index !== -1, "option is missing: " + value);
            const pos = select.mapToItem(testWindow.contentItem, select.width / 2,
                                        26 + Theme.spaceXs + 2 + index * 22 + 11);
            mouseClick(testWindow.contentItem, pos.x, pos.y);
            wait(30);
            ensure(!select.open && select.value === value, "option did not apply: " + value + ", open=" + select.open + ", actual=" + select.value);
        }
        function exercise() {
            try {
                wait(200);
                const family = find(body, item => item.options && item.options.some(o => o.value === "lifebinder"));
                const mode = find(body, item => item.options && item.options.some(o => o.value === "dawn"));
                const workspace = find(body, item => item.text === "PER-MONITOR WORKSPACES");
                ensure(family && mode && workspace, "settings controls are missing");
                const y = workspace.mapToItem(body, 0, 0).y;
                mouseClick(family, family.width / 2, 13);
                wait(30);
                keyClick(Qt.Key_Escape);
                wait(30);
                ensure(!family.open, "Escape did not dismiss selector");
                const spaces = find(body, item => item.options && item.options.indexOf(3) !== -1);
                mouseClick(family, family.width / 2, 13);
                wait(30);
                mouseClick(spaces, spaces.width / 2, 13);
                wait(30);
                ensure(!family.open && spaces.open, "opening another selector kept old menu open");
                mouseClick(testWindow.contentItem, 20, 400);
                wait(30);
                ensure(!spaces.open, "outside click did not dismiss selector");
                for (const f of ["lifebinder", "neobrix"]) {
                    pick(family, f);
                    for (const m of ["dusk", "dawn"]) {
                        mouseClick(mode, mode.width / 2, 13);
                        wait(30);
                        ensure(workspace.mapToItem(body, 0, 0).y === y, "opening selector moved workspace card");
                        mouseClick(mode, mode.width / 2, 13);
                        pick(mode, m);
                        ensure(Theme.family === f && Theme.mode === m, "wrong combination");
                        ensure(workspace.mapToItem(body, 0, 0).y === y, "palette change moved workspace card");
                    }
                }
                console.log("PALETTE_TEST_PASS selectors");
            } catch (error) { console.log("PALETTE_TEST_FAIL " + error); }
            finally { Qt.quit(); }
        }
    }
    Timer { interval: 100; running: true; onTriggered: checks.exercise() }
}''')
        result = subprocess.run(["qs", "-p", str(self.root / "shell.qml"), "--no-color"],
                                env=self.env, capture_output=True, text=True, timeout=12)
        output = result.stdout + result.stderr
        self.assertEqual(result.returncode, 0, output)
        self.assertIn("PALETTE_TEST_PASS selectors", output)
        self.assertNotIn("PALETTE_TEST_FAIL", output)

    def test_wallpaper_refresh_preserves_custom_images_and_pairs(self):
        module = self.root / "Services"
        module.mkdir()
        shutil.copyfile(REPO / "quickshell/Services/Wall.qml", module / "Wall.qml")
        (module / "qmldir").write_text("singleton Wall 1.0 Wall.qml\n")
        wallpapers = self.root / "wallpapers"
        wallpapers.mkdir()
        for name in ("custom-dusk", "paired-dawn", "paired-dusk", "neobrix-dawn",
                     "neobrix-dusk", "lifebinder-dawn", "lifebinder-dusk"):
            (wallpapers / (name + ".png")).touch()
        for family in ("neobrix", "lifebinder"):
            for variant in ("wadi", "courtyard", "switchyard", "paper-stack"):
                for mode in ("dawn", "dusk"):
                    (wallpapers / f"{family}-{variant}-{mode}.png").touch()
        (self.state / "wallpaper").write_text(str(wallpapers / "custom-dusk.png") + "\n")
        helper = self.root / "bin/neobrix-wallpaper"
        helper.write_text("#!/bin/sh\nexit 0\n")
        helper.chmod(0o700)
        self.env["NEOBRIX_WALLPAPERS"] = str(wallpapers) + "/"
        (self.root / "shell.qml").write_text('''import QtQuick
import Quickshell
import "Theme"
import "Services"
ShellRoot {
    readonly property string wallpaper: Wall.current
    property int phase: 0
    property int ticks: 0
    property int variantIndex: 0
    readonly property var variants: ["wadi", "courtyard", "switchyard", "paper-stack"]
    function path(name) { return Wall.wallpaperDir + "/" + name + ".png"; }
    function fail(message) { console.log("PALETTE_TEST_FAIL " + message); Qt.quit(); }
    Timer {
        interval: 20; running: true; repeat: true
        onTriggered: {
            if (++ticks > 250) return fail("wallpaper update timed out at phase " + phase);
            if (Theme.applying || !Wall.selectionResolved || Wall.available.length === 0) return;
            if (phase === 0) {
                if (Wall.current !== path("custom-dusk")) return fail("unpaired custom image replaced");
                Theme.setFamily("lifebinder");
                phase = 1;
            } else if (phase === 1 && Wall.available.indexOf(path("lifebinder-dawn")) !== -1) {
                if (Wall.current !== path("custom-dusk")) return fail("family replaced custom image");
                Wall.setWallpaper(path("paired-dusk"));
                phase = 2;
                ticks = 0;
            } else if (phase === 2 && ticks > 35) {
                if (Wall.current !== path("paired-dusk")) return fail("refresh replaced custom pair choice");
                Theme.setMode("dusk");
                phase = 3;
            } else if (phase === 3) {
                Theme.setMode("dawn");
                phase = 4;
            } else if (phase === 4) {
                if (Wall.current !== path("paired-dawn")) return fail("custom pair did not follow mode");
                Wall.setWallpaper(path("neobrix-dawn"));
                phase = 5;
            } else if (phase === 5 && Wall.current === path("lifebinder-dawn")) {
                for (const variant of variants) {
                    if (Wall.available.includes(path("neobrix-" + variant + "-dawn")))
                        return fail("other palette listed: " + variant);
                    if (!Wall.available.includes(path("lifebinder-" + variant + "-dawn")))
                        return fail("missing new design: " + variant);
                }
                phase = 6;
            } else if (phase === 6) {
                Wall.setWallpaper(path("lifebinder-" + variants[variantIndex] + "-dawn"));
                Theme.setMode("dusk");
                phase = 7;
            } else if (phase === 7 && Wall.current === path("lifebinder-" + variants[variantIndex] + "-dusk")) {
                Theme.setFamily("neobrix");
                phase = 8;
            } else if (phase === 8 && Wall.current === path("neobrix-" + variants[variantIndex] + "-dusk")) {
                Theme.setFamily("lifebinder");
                Theme.setMode("dawn");
                phase = 9;
            } else if (phase === 9 && Wall.current === path("lifebinder-" + variants[variantIndex] + "-dawn")) {
                if (++variantIndex < variants.length) { phase = 6; return; }
                console.log("PALETTE_TEST_PASS wallpapers");
                Qt.quit();
            }
        }
    }
}''')
        result = subprocess.run(["qs", "-p", str(self.root / "shell.qml"), "--no-color"],
                                env=self.env, capture_output=True, text=True, timeout=12)
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("PALETTE_TEST_PASS wallpapers", result.stdout + result.stderr)
        self.assertNotIn("PALETTE_TEST_FAIL", result.stdout + result.stderr)

    def test_rapid_choices_finish_with_latest_palette_and_survive_restart(self):
        # FileView must also create the canonical directory on a fresh install.
        self.state.rmdir()
        self.run_shell("neobrix", "dawn", "#fcf6ee", rapid=True)
        self.assertEqual((self.root / "calls").read_text().splitlines(), [
            "start dawn neobrix", "end dawn neobrix",
            "start dusk lifebinder", "end dusk lifebinder",
        ])
        self.assertEqual((self.state / "theme-family").read_text().strip(), "lifebinder")
        self.assertEqual((self.root / "theme-mode").read_text().strip(), "dusk")
        self.run_shell("lifebinder", "dusk", "#1d1925")


if __name__ == "__main__":
    unittest.main()
