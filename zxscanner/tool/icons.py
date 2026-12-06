#!/usr/bin/env python3
"""Draws the ZXScanner app icon for every platform.

The mark is the `ZxsMark` component of the design canvas: scanner brackets
in white around a mint Z on the camera ground, on a 100-unit grid, with an
optical cut (thicker strokes) for 32 px and below.

    python3 tool/icons.py      # from zxscanner/, needs Google Chrome and Pillow

1. Writes SVG masters and renders them at 1024 px with headless Chrome into
   build/icons/ (not in git).
2. Runs flutter_launcher_icons for iOS, Android and macOS (see
   flutter_launcher_icons.yaml).
3. Writes the web and Windows icons itself: the generator gives the maskable
   web icon the same picture as the regular one and puts a single size into
   the Windows .ico.
"""

import json
import math
import pathlib
import shutil
import subprocess
import sys
import tempfile

from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / 'build' / 'icons'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
MASTER = 1024

GROUND = '#1a1e25'
MINT = '#2ee6b5'


def superellipse(cx, cy, r, n=720):
    """Apple-like continuous corners, exponent 5, as in ZxsMark."""
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        c, s = math.cos(t), math.sin(t)
        x = cx + r * math.copysign(abs(c) ** 0.4, c)
        y = cy + r * math.copysign(abs(s) ** 0.4, s)
        pts.append('%.3f %.3f' % (x, y))
    return 'M' + 'L'.join(pts) + 'Z'


def rounded(x, y, w, h, r):
    return (f'M{x + r} {y}H{x + w - r}A{r} {r} 0 0 1 {x + w} {y + r}V{y + h - r}'
            f'A{r} {r} 0 0 1 {x + w - r} {y + h}H{x + r}A{r} {r} 0 0 1 {x} {y + h - r}'
            f'V{y + r}A{r} {r} 0 0 1 {x + r} {y}Z')


PLATES = {
    'squircle': (superellipse(50, 50, 50), 1.0),
    'full': ('M0 0H100V100H0Z', 1.0),
    'rounded': (rounded(0, 0, 100, 100, 20), 1.0),
    'macos': (superellipse(50, 50, 40.23), 0.8047),
    'windows': (rounded(4, 4, 92, 92, 16), 0.92),
    'none': ('', 1.0),
}

GLYPH = {
    False: ('M24 40V32a8 8 0 0 1 8-8h8M60 24h8a8 8 0 0 1 8 8v8M76 60v8a8 8 0 0 1-8 8h-8'
            'M40 76h-8a8 8 0 0 1-8-8v-8', 6, 'M37 37H63L37 63H63', 7.5),
    True: ('M21 41V31a10 10 0 0 1 10-10h10M59 21h10a10 10 0 0 1 10 10v10M79 59v10'
           'a10 10 0 0 1-10 10H59M41 79H31a10 10 0 0 1-10-10V59', 9, 'M36 36H64L36 64H64', 10.5),
}


def mark(shape='squircle', bg=GROUND, brackets='#ffffff', z=MINT, z_opacity=1.0,
         optical=False, scale=None, shadow=False):
    """One SVG of the mark on the 100-unit grid."""
    plate, plate_scale = PLATES[shape]
    s = plate_scale if scale is None else scale
    br, br_w, zd, z_w = GLYPH[optical]
    defs = filt = ''
    if shadow:
        defs = ('<defs><filter id="s" x="-20%" y="-20%" width="140%" height="140%">'
                '<feDropShadow dx="0" dy="1.2" stdDeviation="0.6" flood-color="#000" '
                'flood-opacity="0.30"/></filter></defs>')
        filt = ' filter="url(#s)"'
    ground = f'<path d="{plate}" fill="{bg}"{filt}/>' if plate else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100">{defs}{ground}'
            f'<g transform="translate(50 50) scale({s}) translate(-50 -50)" fill="none" '
            f'stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="{br}" stroke="{brackets}" stroke-width="{br_w}"/>'
            f'<path d="{zd}" stroke="{z}" stroke-opacity="{z_opacity}" stroke-width="{z_w}"/>'
            f'</g></svg>')


# Every master, all rendered at 1024 px.
MASTERS = {
    # iOS: a full square without alpha; the system rounds it.
    'ios': mark('full'),
    # iOS 18+ dark: the glyph on transparent, the system draws the dark ground.
    'ios-dark': mark('none', brackets='#e6eaef'),
    # iOS 18+ tinted: grayscale, the Z a step softer than the brackets.
    'ios-tinted': mark('full', bg='#000000', z='#ffffff', z_opacity=0.68),
    # macOS 10.15-15 shape with its shadow; macOS 26 puts it in glass.
    'macos': mark('macos', shadow=True),
    # Android 7 legacy icon.
    'android': mark('rounded'),
    # Android 8+ adaptive foreground and Android 13+ themed icon: 100 units on 72 of 108 dp.
    'android-fg': mark('none', scale=0.6667),
    'android-mono': mark('none', z='#ffffff', scale=0.6667),
    # Web.
    'web': mark('squircle'),
    'web-optical': mark('squircle', optical=True),
    'web-full': mark('full'),
    # Windows.
    'windows': mark('windows'),
    'windows-optical': mark('windows', optical=True),
}


def render(name, svg):
    """Renders one SVG at 1024 px with a transparent background."""
    with tempfile.TemporaryDirectory() as tmp:
        page = pathlib.Path(tmp) / 'icon.html'
        page.write_text('<!doctype html><style>html,body{margin:0;background:transparent}'
                        'svg{display:block;width:1024px;height:1024px}</style>' + svg)
        png = pathlib.Path(tmp) / 'icon.png'
        subprocess.run([CHROME, '--headless=new', '--hide-scrollbars', '--force-device-scale-factor=1',
                        '--default-background-color=00000000', '--window-size=%d,%d' % (MASTER, MASTER),
                        '--screenshot=' + str(png), page.as_uri()],
                       check=True, capture_output=True)
        img = Image.open(png).convert('RGBA')
        if img.size != (MASTER, MASTER):
            sys.exit(f'{name}: Chrome rendered {img.size}, expected {MASTER} px')
        img.save(OUT / f'{name}.png')


def sized(name, px):
    return Image.open(OUT / f'{name}.png').resize((px, px), Image.LANCZOS)


def web():
    w = ROOT / 'web'
    icons = w / 'icons'
    sized('web', 192).save(icons / 'Icon-192.png')
    sized('web', 512).save(icons / 'Icon-512.png')
    sized('web-full', 192).convert('RGB').save(icons / 'Icon-maskable-192.png')
    sized('web-full', 512).convert('RGB').save(icons / 'Icon-maskable-512.png')
    sized('web-full', 180).convert('RGB').save(icons / 'apple-touch-icon.png')
    (icons / 'icon-monochrome.svg').write_text(mark('none', z='#ffffff') + '\n')
    # favicon.ico: the optical cut at 16 and 32, the regular mark at 48.
    sized('web', 48).save(w / 'favicon.ico', sizes=[(48, 48), (32, 32), (16, 16)],
                          append_images=[sized('web-optical', 32), sized('web-optical', 16)])
    (w / 'favicon.png').unlink(missing_ok=True)


def windows():
    big = [sized('windows', px) for px in (256, 64, 48, 40)]
    small = [sized('windows-optical', px) for px in (32, 24, 20, 16)]
    frames = big + small
    frames[0].save(ROOT / 'windows' / 'runner' / 'resources' / 'app_icon.ico',
                   sizes=[f.size for f in frames], append_images=frames[1:])


def prune_icon_sets():
    """Removes PNGs no Contents.json entry names.

    The generator rewrites Contents.json without the @1x iPad sizes that
    `flutter create` ships, and leaves those files behind unassigned.
    """
    for folder in (ROOT / 'ios' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset',
                   ROOT / 'macos' / 'Runner' / 'Assets.xcassets' / 'AppIcon.appiconset'):
        named = {i.get('filename') for i in json.loads((folder / 'Contents.json').read_text())['images']}
        for png in folder.glob('*.png'):
            if png.name not in named:
                png.unlink()


def main():
    if shutil.which('dart') is None:
        sys.exit('dart is not on PATH')
    OUT.mkdir(parents=True, exist_ok=True)
    for name, svg in MASTERS.items():
        render(name, svg)
    subprocess.run(['dart', 'run', 'flutter_launcher_icons'], cwd=ROOT, check=True)
    prune_icon_sets()
    web()
    windows()
    print('Icons written.')


if __name__ == '__main__':
    main()
