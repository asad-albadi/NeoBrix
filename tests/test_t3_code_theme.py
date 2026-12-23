import json
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[1] / 'scripts/neobrix-generate-t3-code'

class T3ThemeTest(unittest.TestCase):
    def test_palettes_preserve_other_themes_and_preferences(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root/'themes').mkdir()
            other = root/'themes/other.json'
            other.write_text('{"name":"Other"}')
            env = os.environ | {'NEOBRIX_T3_USERDATA':directory, 'NEOBRIX_PALETTE_FAMILY':'neobrix'}
            for mode, appearance, background in [('dawn','light','#fcf6ee'),('dusk','dark','#2e241c')]:
                subprocess.run(['bash',str(SCRIPT),mode],env=env,check=True)
                theme = json.loads((root/'themes/neobrix.json').read_text())
                self.assertEqual(theme['appearance'],appearance)
                self.assertEqual(theme['colors']['canvas'],background)
                self.assertEqual(theme['canvas'],background)
                self.assertEqual(theme['accent'],theme['colors']['accent'])
                self.assertEqual(set(theme['variants']),{'light','dark'})
                self.assertEqual(other.read_text(),'{"name":"Other"}')
            result = subprocess.run(['bash',str(SCRIPT),'invalid'],env=env,capture_output=True)
            self.assertEqual(result.returncode,2)
