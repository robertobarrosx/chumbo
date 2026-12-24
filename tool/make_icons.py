"""Launcher, splash and web icons out of tool/icon/{icon,icon_bg,icon_fg}.png.

Run from the project root: python tool/make_icons.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

SRC, RES, WEB = Path('tool/icon'), Path('android/app/src/main/res'), Path('web')
DPI = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
full = Image.open(SRC / 'icon.png').convert('RGB')
bg = Image.open(SRC / 'icon_bg.png').convert('RGB')
fg = Image.open(SRC / 'icon_fg.png').convert('RGBA')


def sized(im, n):
    return im.resize((n, n), Image.LANCZOS)


def rounded(im, n, r):
    big = Image.new('L', (n * 4, n * 4), 0)
    ImageDraw.Draw(big).rounded_rectangle((0, 0, n * 4 - 1, n * 4 - 1), int(r * n * 4), fill=255)
    out = sized(im, n).convert('RGBA')
    out.putalpha(big.resize((n, n), Image.LANCZOS))
    return out


def mono():
    """The brass as a flat stencil, for the themed icons of Android 13."""
    a = fg.getchannel('A').point(lambda v: 255 if v > 250 else 0)
    n = fg.size[0]
    x0, y0, x1, y1 = a.getbbox()
    cx, cy, r = (x0 + x1) / 2, (y0 + y1) / 2, min(x1 - x0, y1 - y0) / 2
    m = Image.new('L', (n, n), 0)
    d = ImageDraw.Draw(m)

    def disc(k, v):
        d.ellipse((cx - r * k, cy - r * k, cx + r * k, cy + r * k), fill=v)

    for k, v in [(1, 255), (.88, 0), (.79, 255), (.40, 0), (.29, 255), (.13, 0)]:
        disc(k, v)
    out = Image.new('RGBA', (n, n), (255, 255, 255, 0))
    out.putalpha(m.filter(ImageFilter.GaussianBlur(.6)))
    return out


stencil = mono()
for name, k in DPI.items():
    d = RES / f'mipmap-{name}'
    d.mkdir(parents=True, exist_ok=True)
    rounded(full, int(48 * k), .22).save(d / 'ic_launcher.png', optimize=True)
    n = int(108 * k)
    sized(bg, n).save(d / 'ic_launcher_background.webp', quality=88, method=6)
    sized(fg, n).save(d / 'ic_launcher_foreground.webp', quality=90, method=6)
    sized(stencil, n).save(d / 'ic_launcher_monochrome.webp', lossless=True)

# Android 12 masks the splash icon to a circle of two thirds of its box.
x0, y0, x1, y1 = fg.getbbox()
r = max(x1 - x0, y1 - y0) / 2 / .60
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
splash = Image.new('RGBA', (int(2 * r), int(2 * r)), (0, 0, 0, 0))
splash.alpha_composite(fg, (int(r - cx), int(r - cy)))
(RES / 'drawable-nodpi').mkdir(exist_ok=True)
sized(splash, 768).save(RES / 'drawable-nodpi' / 'splash_icon.webp', quality=92, method=6)

(RES / 'mipmap-anydpi-v26').mkdir(exist_ok=True)
(RES / 'mipmap-anydpi-v26' / 'ic_launcher.xml').write_text("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
""", encoding='utf-8')

for n in (192, 512):
    rounded(full, n, .2).save(WEB / 'icons' / f'Icon-{n}.png', optimize=True)
    base = sized(bg, n).convert('RGBA')
    base.alpha_composite(sized(fg, n))
    base.convert('RGB').save(WEB / 'icons' / f'Icon-maskable-{n}.png', optimize=True)
rounded(full, 64, .2).save(WEB / 'favicon.png', optimize=True)
