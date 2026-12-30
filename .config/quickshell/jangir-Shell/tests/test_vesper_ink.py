import colorsys
import runpy
import unittest
from pathlib import Path

from PIL import Image, ImageColor

ink = runpy.run_path(str(Path(__file__).resolve().parents[1] / 'scripts/images/vesper_ink.py'))


class VesperInkTest(unittest.TestCase):
    def test_complementary_hues(self):
        for color in ('red', 'blue', 'green', '#333399', '#ffc000', '#ee6699'):
            with self.subTest(color=color):
                image = Image.new('RGB', (320, 160), color)
                result = ink['choose'](image, 320, 160, 20, 40, 120, 80)
                hue = colorsys.rgb_to_hsv(*ImageColor.getrgb(color))[0]
                opposite = colorsys.rgb_to_hsv(*ImageColor.getrgb(result))[0]
                self.assertAlmostEqual(abs(hue - opposite), 0.5, delta=0.01)

    def test_clock_position_changes_foreground_lightness(self):
        image = Image.new('RGB', (320, 160), '#151229')
        image.paste('#f3ebff', (160, 0, 320, 160))
        for left, background in ((10, '#151229'), (180, '#f3ebff')):
            result = ink['choose'](image, 320, 160, left, 10, 120, 80)
            levels = [ink['luminance'](ImageColor.getrgb(c)) for c in (background, result)]
            self.assertGreater((max(levels) + 0.05) / (min(levels) + 0.05), 4.5)


if __name__ == '__main__':
    unittest.main()
