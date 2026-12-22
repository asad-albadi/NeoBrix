"""MailCraft preferences are patched only when its process has stopped."""
import json
import os
from pathlib import Path
from runpy import run_path
import tempfile
import unittest
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parents[1] / "scripts/neobrix-generate-mailcraft"


class MailCraftThemeTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        self.pending = base / "state" / "mailcraft-accent"
        self.prefs = base / "mailcraft" / "ui.json"
        self.prefs.parent.mkdir()
        self.prefs.write_text('{"theme":"system","accent":"blue","view":{"sort":"from"}}\n')
        self.accent = run_path(str(SCRIPT))["apply_accent"]

    def test_closed_app_preserves_other_settings(self):
        with patch.dict(self.accent.__globals__, {"running_mailcraft": lambda: []}):
            self.assertEqual(self.accent(self.pending, [self.prefs], "#F6A97E"), [])
            self.assertEqual(json.loads(self.prefs.read_text()), {
                "theme": "system", "accent": "custom", "customAccent": "#F6A97E",
                "view": {"sort": "from"},
            })
            modified = self.prefs.stat().st_mtime_ns
            self.accent(self.pending, [self.prefs], "#F6A97E")
            self.assertEqual(self.prefs.stat().st_mtime_ns, modified)
        self.assertEqual(self.prefs.stat().st_mode & 0o777, 0o600)

    def test_open_app_uses_latest_requested_accent_after_exit(self):
        original = self.prefs.read_bytes()
        with patch.dict(self.accent.__globals__, {"running_mailcraft": lambda: [51]}):
            self.assertEqual(self.accent(self.pending, [self.prefs], "#F6A97E"), [51])
            self.assertEqual(self.accent(self.pending, [self.prefs], "#CDE8B5"), [51])
        self.assertEqual(self.prefs.read_bytes(), original)
        self.assertEqual(self.pending.read_text().strip(), "#CDE8B5")
        with patch.dict(self.accent.__globals__, {"running_mailcraft": lambda: []}):
            self.assertEqual(self.accent(self.pending, [self.prefs]), [])
        self.assertEqual(json.loads(self.prefs.read_text())["customAccent"], "#CDE8B5")
        self.assertFalse(self.pending.exists())

    def test_malformed_and_missing_preferences_are_preserved(self):
        self.prefs.write_text("partial JSON")
        missing = self.prefs.parent / "missing.json"
        with patch.dict(self.accent.__globals__, {"running_mailcraft": lambda: []}):
            self.accent(self.pending, [self.prefs, missing], "#CDE8B5")
        self.assertEqual(self.prefs.read_text(), "partial JSON")
        self.assertFalse(missing.exists())

    def test_live_match_cancels_a_previous_queued_change(self):
        self.prefs.write_text('{"theme":"system","accent":"custom","customAccent":"#CDE8B5"}\n')
        with patch.dict(self.accent.__globals__, {"running_mailcraft": lambda: [51]}):
            self.accent(self.pending, [self.prefs], "#F6A97E")
            self.assertEqual(self.accent(self.pending, [self.prefs], "#CDE8B5"), [])
        self.assertFalse(self.pending.exists())


if __name__ == "__main__":
    unittest.main()
