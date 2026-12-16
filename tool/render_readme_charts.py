#!/usr/bin/env python3
"""Draws the charts and buttons of the READMEs of flutter_zxing and
ZXScanner, not committed.

The numbers are those of website/more/accuracy-and-speed.md,
website/more/from-mobile-scanner.md and zxscanner/store/en/description.txt:
change them together. Each chart is an
SVG on a dark card of its own, so that it reads the same on a light page and
on a dark one; it makes website/public/charts/.

    tool/render_readme_charts.py
"""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'website', 'public', 'charts')

BG = '#0b0e13'
CARD = '#161a21'
LINE = '#283039'
INK = '#eef1f5'
MUTED = '#a7b0bd'
ACCENT = '#4ff0c4'  # big numbers: the site's lock ink on dark
NEW = '#22b58c'  # flutter_zxing as it is now
OLD = '#6b7584'  # what it is compared with: context, so gray
FONT = "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif"
MONO = 'ui-monospace, SFMono-Regular, Menlo, Consolas, monospace'
W = 960


def esc(s):
    return s.replace('&', '&amp;').replace('<', '&lt;').replace('"', '&quot;')


def svg(w, h, body, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" '
            f'viewBox="0 0 {w} {h}" role="img" aria-label="{esc(title)}" '
            f'font-family="{FONT}">\n<title>{esc(title)}</title>\n'
            f'<rect width="{w}" height="{h}" rx="16" fill="{BG}"/>\n'
            + '\n'.join(body) + '\n</svg>\n')


def bar(x, y, w, h, color):
    """Square at the baseline, rounded 4 px at the data end."""
    r = min(4, w / 2, h / 2)
    return (f'<path d="M{x},{y} H{x + w - r} Q{x + w},{y} {x + w},{y + r} '
            f'V{y + h - r} Q{x + w},{y + h} {x + w - r},{y + h} H{x} Z" '
            f'fill="{color}"/>')


def legend(right, y, names):
    out, x = [], right
    for name, color in reversed(names):
        x -= len(name) * 8.6 + 18
        out.append(f'<rect x="{x}" y="{y - 10}" width="12" height="12" rx="3" fill="{color}"/>'
                   f'<text x="{x + 18}" y="{y}" font-size="14" fill="{INK}" '
                   f'font-family="{MONO}">{esc(name)}</text>')
        x -= 16
    return ''.join(out)


def header(title, sub, names):
    return [f'<text x="32" y="48" font-size="24" font-weight="600" fill="{INK}">{esc(title)}</text>',
            f'<text x="32" y="74" font-size="15" fill="{MUTED}">{esc(sub)}</text>',
            legend(W - 32, 52, names)]


def panel(px, py, pw, ph, title, sub, big, word, rows, top=None):
    """A card with two bars, (name, value, label, color) each, and a big ratio."""
    out = [f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="12" fill="{CARD}" stroke="{LINE}"/>',
           f'<text x="{px + 20}" y="{py + 32}" font-size="16" font-weight="600" fill="{INK}">{esc(title)}</text>',
           f'<text x="{px + 20}" y="{py + 54}" font-size="13" fill="{MUTED}">{esc(sub)}</text>',
           f'<text x="{px + pw - 20}" y="{py + 46}" font-size="36" font-weight="700" fill="{ACCENT}" text-anchor="end">{esc(big)}</text>',
           f'<text x="{px + pw - 20}" y="{py + 66}" font-size="13" fill="{ACCENT}" text-anchor="end">{esc(word)}</text>']
    top = top or max(v for _, v, _, _ in rows)
    name_w = max(len(n) for n, _, _, _ in rows) * 8.6 + 32
    bx = px + name_w
    bw = pw - name_w - 150
    for j, (name, v, label, color) in enumerate(rows):
        by = py + 88 + j * 36
        out.append(f'<text x="{px + 20}" y="{by + 17}" font-size="14" fill="{INK}" font-family="{MONO}">{esc(name)}</text>')
        w = max(3, bw * v / top) if v else 0
        if w:
            out.append(bar(bx, by, w, 24, color))
        out.append(f'<text x="{bx + w + 8}" y="{by + 17}" font-size="14" font-weight="600" fill="{INK}">{esc(label)}</text>')
    out.append(f'<line x1="{bx}" y1="{py + 82}" x2="{bx}" y2="{py + 154}" stroke="{LINE}"/>')
    return out


def grid(title, sub, names, panels, foot, columns=2):
    pw = (W - 64 - 20 * (columns - 1)) // columns
    ph = 168
    rows = (len(panels) + columns - 1) // columns
    h = 100 + rows * (ph + 18) + 26
    body = header(title, sub, names)
    for i, p in enumerate(panels):
        body += panel(32 + (i % columns) * (pw + 20), 100 + (i // columns) * (ph + 18), pw, ph, *p)
    body.append(f'<text x="32" y="{h - 18}" font-size="12" fill="{MUTED}">{esc(foot)}</text>')
    return h, body


def button(name, text, width, primary):
    h = 56
    fill = f'fill="#2ee6b5"' if primary else f'fill="{CARD}" stroke="#2ee6b5" stroke-width="2"'
    ink = '#03261d' if primary else ACCENT
    with open(os.path.join(OUT, name), 'w') as f:
        f.write(f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{h}" '
                f'viewBox="0 0 {width} {h}" role="img" aria-label="{esc(text)}" font-family="{FONT}">'
                f'<title>{esc(text)}</title>'
                f'<rect x="1" y="1" width="{width - 2}" height="{h - 2}" rx="27" {fill}/>'
                f'<text x="{width / 2}" y="35" font-size="19" font-weight="600" fill="{ink}" '
                f'text-anchor="middle">{esc(text)}</text></svg>\n')


def tiles(name, title, items):
    """A row of big numbers, each with what it counts."""
    h = 196
    n = len(items)
    tw = (W - 64 - 16 * (n - 1)) / n
    body = [f'<text x="32" y="48" font-size="24" font-weight="600" fill="{INK}">{esc(title)}</text>']
    for i, (big, line1, line2) in enumerate(items):
        x = 32 + i * (tw + 16)
        body += [f'<rect x="{x}" y="72" width="{tw}" height="{h - 72 - 28}" rx="12" fill="{CARD}" stroke="{LINE}"/>',
                 f'<text x="{x + 20}" y="122" font-size="40" font-weight="700" fill="{ACCENT}">{esc(big)}</text>',
                 f'<text x="{x + 20}" y="148" font-size="14" fill="{INK}">{esc(line1)}</text>',
                 f'<text x="{x + 20}" y="166" font-size="13" fill="{MUTED}">{esc(line2)}</text>']
    write(name, h, body, title + ': ' + '; '.join(f'{b} {l1} {l2}' for b, l1, l2 in items))


def write(name, h, body, title):
    with open(os.path.join(OUT, name), 'w') as f:
        f.write(svg(W, h, body, title))


def main():
    os.makedirs(OUT, exist_ok=True)
    v5, v4 = '5.0', '4.2'
    h, body = grid(
        'The scanner, 5.0 against 4.2',
        'Release builds, the same scanner screen, phone on a stand',
        [(v5, NEW), (v4, OLD)],
        [
            ('Frames read', 'Pixel 4a · frames a second', '2×', 'more frames',
             [(v5, 30, '30', NEW), (v4, 15, '15', OLD)]),
            ('Searching for a code', 'Pixel 4a · CPU, % of a core', '2.2×', 'less CPU',
             [(v5, 51, '51 %', NEW), (v4, 113, '113 %', OLD)]),
            ('Searching for a code', 'iPhone 17 Pro Max · power of the app, mW', '2.5×', 'less power',
             [(v5, 31, '31 mW', NEW), (v4, 76, '76 mW', OLD)]),
            ('Reading a frame with a code', 'Pixel 4a · time, p95', '3.5×', 'faster',
             [(v5, 2.0, '2.0 ms', NEW), (v4, 7.0, '7.0 ms', OLD)]),
        ],
        'The worse of two 20-second runs; make perf in the repository repeats them.')
    write('scanner.svg', h, body,
          'The scanner of 5.0 against 4.2: every frame read on a Pixel 4a, 2.2 times less CPU, '
          '2.5 times less power on an iPhone 17 Pro Max, a frame with a code read 3.5 times faster')

    v4, v3 = '4.0', '3.1.1'
    h, body = grid(
        'Images and photos, 4.0 against 3.1.1',
        'The same images read with the new engine, off the UI thread',
        [(v4, NEW), (v3, OLD)],
        [
            ('32 test images', 'MacBook · time an image', '8×', 'faster',
             [(v4, 0.6, '0.6 ms', NEW), (v3, 4.8, '4.8 ms', OLD)]),
            ('32 test images', 'Pixel 4a · time an image', '10×', 'faster',
             [(v4, 1.6, '1.6 ms', NEW), (v3, 15.8, '15.8 ms', OLD)]),
            ('A 12 MP photo, small QR code', 'MacBook · UI frozen while reading', 'found', 'in 103 ms',
             [(v4, 0, '0 ms, found', NEW), (v3, 374, '374 ms, not found', OLD)]),
            ('A 12 MP photo, small QR code', 'Pixel 4a · UI frozen while reading', 'found', 'in 219 ms',
             [(v4, 0, '0 ms, found', NEW), (v3, 1000, '1.0 s, not found', OLD)]),
        ],
        'In Chrome, in WebAssembly, the same photo is found in 204 ms; 3.1.1 did not run on the web.')
    write('images.svg', h, body,
          'Images with 4.0 against 3.1.1: 8 to 10 times faster, and a 12 megapixel photo found '
          'without freezing the UI where 3.1.1 froze it and found nothing')

    fz, ms = 'flutter_zxing', 'mobile_scanner'
    h, body = grid(
        'What it covers, against mobile_scanner 7',
        'Both are good choices: mobile_scanner reads damaged and far codes better',
        [(fz, NEW), (ms, OLD)],
        [
            ('Formats it reads', 'on Android', '32', 'formats',
             [(fz, 32, '32', NEW), (ms, 13, '13, ML Kit', OLD)]),
            ('Platforms', 'Android, iOS, macOS, web, Linux, Windows', '6', 'platforms',
             [(fz, 6, '6', NEW), (ms, 4, '4: no Linux, Windows', OLD)]),
            ('Formats it creates', 'widget, PNG, SVG, PDF, label sheets', '30', 'formats',
             [(fz, 30, '30', NEW), (ms, 0, 'none', OLD)]),
            ('Ready-made scanner screens', 'with a result sheet, in your colors', '16', 'templates',
             [(fz, 16, '16', NEW), (ms, 0, 'none: your own UI', OLD)]),
        ],
        'No Google Play services and no network, ever. The whole comparison, both sides: '
        'khoren.dev/flutter_zxing/more/from-mobile-scanner')
    write('compared.svg', h, body,
          'flutter_zxing against mobile_scanner 7: 32 formats read against 13 with ML Kit on Android, '
          '6 platforms against 4, 30 formats created against none, 16 scanner templates against none')

    tiles('zxscanner-numbers.svg', 'ZXScanner in numbers', [
        ('17', 'kinds of codes', 'camera, photos, PDFs'),
        ('20+', 'kinds to create', 'styled, to print'),
        ('7', 'platforms', 'phones, desktop, web'),
        ('3', 'languages', 'en · ru · hy'),
        ('0', 'ads or trackers', 'no account, offline'),
    ])

    button('demo-button.svg', '▶  Try the live demo', 280, True)
    button('zxscanner-web-button.svg', 'Open in the browser →', 280, False)
    button('docs-button.svg', 'Read the documentation →', 300, False)


if __name__ == '__main__':
    main()
