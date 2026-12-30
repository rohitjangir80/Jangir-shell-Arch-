"""Window timing must preserve the selected style and workspace direction."""
import runpy
import unittest
from pathlib import Path

configurator = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'scripts/hyprland/hyprconfigurator.py'))


class WindowTiming(unittest.TestCase):
    def test_all_presets(self):
        for name, preset in configurator['ANIM_PRESETS'].items():
            for duration in (0, 10, 350, 1500):
                with self.subTest(name=name, duration=duration):
                    result = configurator['window_motion'](preset, [duration, .22, 1.36, .36, 1])
                    self.assertEqual(result.count('bezier = "desktop_custom"'), 5)
                    self.assertEqual(result.count('enabled = false'), 0 if duration else 5)
                    for line in preset.splitlines():
                        if 'workspace' in line.lower() or 'layer' in line.lower():
                            self.assertIn(line, result)
                            self.assertNotIn('slidevert', line)

    def test_invalid_inputs(self):
        for motion in ((1501, 0, 0, 1, 1), (300, -1, 0, 1, 1), (300, 0, 2, 1, 1)):
            with self.assertRaises(ValueError):
                configurator['window_motion']('', motion)
