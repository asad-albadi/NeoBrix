"""Regression coverage for the live ZapFast palette shared by both families."""
import itertools
import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest


REPO = Path(__file__).resolve().parents[1]
GENERATOR = REPO / "scripts/neobrix-generate-zapfast"


def contrast(first, second):
    def luminance(color):
        channels = [int(color[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        linear = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in channels]
        return sum(c * weight for c, weight in zip(linear, (0.2126, 0.7152, 0.0722)))

    dark, light = sorted((luminance(first), luminance(second)))
    return (light + 0.05) / (dark + 0.05)


class ZapFastThemeTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name)
        self.config = self.home / "config"
        self.native = self.config / "zapfast"
        self.flatpak = self.home / ".var/app/rocks.zapfast.ZapFast/config/zapfast"

    def generate(self, mode, family="neobrix"):
        env = os.environ | {"HOME": str(self.home), "XDG_CONFIG_HOME": str(self.config),
                            "NEOBRIX_PALETTE_FAMILY": family}
        subprocess.run([str(GENERATOR), mode], check=True, env=env)

    def test_unconfigured_install_is_left_alone(self):
        self.generate("dawn")
        self.assertFalse(self.config.exists())
        self.assertFalse(self.flatpak.exists())

    def test_updates_the_same_palette_and_preserves_local_settings(self):
        self.native.mkdir(parents=True)
        self.flatpak.mkdir(parents=True)
        settings = self.native / "settings.json"
        settings.write_text('{"theme":"system"}\n')
        themes = self.native / "themes"
        themes.mkdir()
        other = themes / "My theme.json"
        other.write_text('{"base":"dark"}\n')
        generated = themes / "NeoBrix.json"
        flatpak_theme = self.flatpak / "themes/NeoBrix.json"
        expected_accent = {
            ("neobrix", "dawn"): "#f6a97e", ("neobrix", "dusk"): "#f0a377",
            ("lifebinder", "dawn"): "#cde8b5", ("lifebinder", "dusk"): "#cde8b5",
        }
        for family, mode in itertools.product(("neobrix", "lifebinder"), ("dawn", "dusk")):
            with self.subTest(family=family, mode=mode):
                self.generate(mode, family)
                self.assertEqual(generated.read_bytes(), flatpak_theme.read_bytes())
                theme = json.loads(generated.read_text())
                self.assertEqual(theme["base"], "light" if mode == "dawn" else "dark")
                colors = theme["colors"]
                self.assertEqual(colors["accent"], expected_accent[family, mode])
                self.assertGreaterEqual(contrast(colors["on_accent"], colors["accent_hover"]), 4.5)
                for surface in ("panel", "surface", "surface_hover", "surface_active", "bubble_in", "bubble_out"):
                    for ink in ("text", "secondary", "dim", "link"):
                        self.assertGreaterEqual(contrast(colors[ink], colors[surface]), 4.5, (ink, surface))

        self.assertEqual(settings.read_text(), '{"theme":"system"}\n')
        self.assertEqual(other.read_text(), '{"base":"dark"}\n')
        self.assertEqual(sorted(p.name for p in themes.iterdir()), ["My theme.json", "NeoBrix.json"])
        stamp = generated.stat().st_mtime_ns
        self.generate("dusk", "lifebinder")
        self.assertEqual(generated.stat().st_mtime_ns, stamp)


if __name__ == "__main__":
    unittest.main()
