"""Choose a complementary foreground for the part covered by Vesper."""
import colorsys
import sys
from urllib.parse import unquote, urlparse

from PIL import Image, ImageOps


def luminance(rgb):
    def linear(c):
        return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return sum(k * linear(c / 255) for k, c in zip((0.2126, 0.7152, 0.0722), rgb))


def choose(image, screen_w, screen_h, x, y, width, height):
    # The desktop image uses PreserveAspectCrop, centered on the screen.
    small = ImageOps.fit(image, (320, max(1, round(320 * screen_h / screen_w))))
    sx, sy = small.width / screen_w, small.height / screen_h
    left = max(0, min(small.width - 1, int(x * sx)))
    top = max(0, min(small.height - 1, int(y * sy)))
    right = min(small.width, max(left + 1, round((x + width) * sx)))
    bottom = min(small.height, max(top + 1, round((y + height) * sy)))
    crop = small.crop((left, top, right, bottom)).resize((16, 8)).convert('RGB')
    pixels = crop.get_flattened_data() if hasattr(crop, "get_flattened_data") else crop.getdata()
    levels = sorted(luminance(pixel) for pixel in pixels)
    palette = small.convert('RGB').quantize(8).convert('RGB').getcolors()
    def tone(item):
        count, rgb = item
        hue, light, sat = colorsys.rgb_to_hls(*(v / 255 for v in rgb))
        return count ** 0.5 * sat * (1 - abs(2 * light - 1))
    _, rgb = max(palette, key=tone)
    hue, _, sat = colorsys.rgb_to_hls(*(v / 255 for v in rgb))
    # Preserve the opposite hue while choosing lightness for local contrast.
    hue = (hue + 0.5) % 1.0
    sat = min(0.92, max(0.68, sat)) if sat > 0.03 else 0.0

    def score(color):
        lum = luminance(color)
        ratios = sorted((max(lum, v) + 0.05) / (min(lum, v) + 0.05) for v in levels)
        return ratios[25] * 0.6 + ratios[64] * 0.4
    def rgb_at(level):
        return tuple(round(c * 255) for c in colorsys.hls_to_rgb(hue, level, sat))

    candidates = [rgb_at(i / 100) for i in range(8, 93)]
    # Prefer a saturated complement over a nearly white/black foreground.
    candidate = max(candidates, key=lambda c: (min(5.0, score(c)), max(c) - min(c), score(c)))
    return '#%02x%02x%02x' % candidate


if __name__ == '__main__':
    path = sys.argv[1]
    if path.startswith('file:'):
        path = unquote(urlparse(path).path)
    with Image.open(path) as source:
        source.draft('RGB', (640, 360))
        print(choose(ImageOps.exif_transpose(source), *map(float, sys.argv[2:])))
