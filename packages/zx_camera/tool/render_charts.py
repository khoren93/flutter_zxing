#!/usr/bin/env python3
"""Draws the charts and buttons of the README, not committed.

The numbers are those of website/more/measurements.md: change both together.
Each chart is an SVG on a dark card of its own, so that it reads the same on a
light page and on a dark one; it makes website/public/charts/.

    tool/render_charts.py
"""
import os

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(PACKAGE, 'website', 'public', 'charts')
os.makedirs(OUT, exist_ok=True)
BG = "#0b0e13"; CARD = "#161a21"; LINE = "#283039"
INK = "#eef1f5"; MUTED = "#a7b0bd"; ACC = "#7feaee"
ZX = "#2ba8ad"; CAM = "#c98d22"
FONT = "-apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif"
MONO = "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace"

def esc(s): return s.replace("&", "&amp;").replace("<", "&lt;")

def svg(w, h, body, title):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" '
            f'role="img" aria-label="{esc(title)}" font-family="{FONT}">\n<title>{esc(title)}</title>\n'
            f'<rect width="{w}" height="{h}" rx="16" fill="{BG}"/>\n{body}</svg>\n')

def bar(x, y, w, h, color):
    # Square at the baseline, rounded 4px at the data end.
    r = min(4, w / 2, h / 2)
    if w <= 0: return ""
    return (f'<path d="M{x},{y} H{x+w-r} Q{x+w},{y} {x+w},{y+r} V{y+h-r} Q{x+w},{y+h} {x+w-r},{y+h} H{x} Z" fill="{color}"/>')

def legend(x, y):
    return (f'<rect x="{x}" y="{y-10}" width="12" height="12" rx="3" fill="{ZX}"/>'
            f'<text x="{x+18}" y="{y}" font-size="14" fill="{INK}" font-family="{MONO}">zx_camera</text>'
            f'<rect x="{x+110}" y="{y-10}" width="12" height="12" rx="3" fill="{CAM}"/>'
            f'<text x="{x+128}" y="{y}" font-size="14" fill="{INK}" font-family="{MONO}">camera</text>')

# 1. Hero: four panels, each zx_camera against camera.
panels = [
    ("Delivering 1080p frames to Dart", "Pixel 4a · CPU, % of a core", 50, 228, "%", "4.6×", "less CPU"),
    ("Memory while frames flow", "Pixel 4a · memory added, MB", 9, 169, " MB", "19×", "less memory"),
    ("A document's outline, OpenCV", "iPhone 17 Pro Max · energy, mW", 47, 793, " mW", "17×", "less energy"),
    ("Faces with YuNet, OpenCV", "Pixel 4a · frames done a second", 21, 14, " fps", "1.5×", "more frames"),
]
W, H = 960, 496
pw, ph = 438, 168
body = [f'<text x="32" y="48" font-size="24" font-weight="600" fill="{INK}">Same phone, same work on every frame</text>',
        f'<text x="32" y="74" font-size="15" fill="{MUTED}">1080p at 30 frames a second, profile builds · zx_camera against camera 0.12.2</text>',
        legend(W - 32 - 190, 52)]
for i, (t, sub, zx, cam, unit, mult, word) in enumerate(panels):
    px = 32 + (i % 2) * (pw + 20); py = 100 + (i // 2) * (ph + 18)
    body.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{ph}" rx="12" fill="{CARD}" stroke="{LINE}"/>')
    body.append(f'<text x="{px+20}" y="{py+32}" font-size="16" font-weight="600" fill="{INK}">{esc(t)}</text>')
    body.append(f'<text x="{px+20}" y="{py+54}" font-size="13" fill="{MUTED}">{esc(sub)}</text>')
    body.append(f'<text x="{px+pw-20}" y="{py+46}" font-size="36" font-weight="700" fill="{ACC}" text-anchor="end">{mult}</text>')
    body.append(f'<text x="{px+pw-20}" y="{py+66}" font-size="13" fill="{ACC}" text-anchor="end">{word}</text>')
    top = max(zx, cam); bx = px + 108; bw = pw - 108 - 90
    for j, (name, v, c) in enumerate([("zx_camera", zx, ZX), ("camera", cam, CAM)]):
        by = py + 88 + j * 36
        font = MONO
        body.append(f'<text x="{px+20}" y="{by+17}" font-size="14" fill="{INK}" font-family="{font}">{name}</text>')
        w = max(3, bw * v / top)
        body.append(bar(bx, by, w, 24, c))
        body.append(f'<text x="{bx+w+8}" y="{by+17}" font-size="14" font-weight="600" fill="{INK}">{v}{unit}</text>')
    body.append(f'<line x1="{bx}" y1="{py+82}" x2="{bx}" y2="{py+154}" stroke="{LINE}" stroke-width="1"/>')
body.append(f'<text x="32" y="{H-18}" font-size="12" fill="{MUTED}">The OpenCV tasks are the example app\'s code through dartcv4, the same on both plugins, not part of zx_camera.</text>')
open(f"{OUT}/at-a-glance.svg", "w").write(svg(W, H, "\n".join(body) + "\n",
    "zx_camera against camera: 4.6 times less CPU and 19 times less memory delivering frames on a Pixel 4a, 17 times less energy for a document outline on an iPhone 17 Pro Max, 1.5 times more frames for face detection on a Pixel 4a"))

# 2. Every pixel task, two devices side by side.
rows = ["Preview only", "Frames, no work", "Mean brightness", "Sobel edges", "Box blur", "Conversion to RGBA", "OpenCV Canny"]
pixel = [(41, 45), (50, 228), (52, 224), (62, 218), (60, 219), (94, 185), (121, 218)]
iphone = [(24, 25), (26, 110), (28, 106), (46, 128), (34, 125), (85, 465), (64, 241)]
W, H = 960, 560
body = [f'<text x="32" y="48" font-size="24" font-weight="600" fill="{INK}">What every frame costs</text>',
        f'<text x="32" y="74" font-size="15" fill="{MUTED}">The same C function on both plugins, 1080p at 30 frames a second · shorter is better</text>',
        legend(W - 32 - 190, 52)]
pw = 438
for k, (t, unit, data) in enumerate([("Pixel 4a · CPU, % of a core", "%", pixel), ("iPhone 17 Pro Max · energy of the app, mW", "", iphone)]):
    px = 32 + k * (pw + 20); py = 100
    body.append(f'<rect x="{px}" y="{py}" width="{pw}" height="{H-py-44}" rx="12" fill="{CARD}" stroke="{LINE}"/>')
    body.append(f'<text x="{px+20}" y="{py+32}" font-size="16" font-weight="600" fill="{INK}">{esc(t)}</text>')
    top = max(max(a, b) for a, b in data); bx = px + 150; bw = pw - 150 - 60
    for i, (name, (zx, cam)) in enumerate(zip(rows, data)):
        gy = py + 54 + i * 52
        body.append(f'<text x="{px+20}" y="{gy+21}" font-size="13" fill="{INK}">{esc(name)}</text>')
        for j, (v, c) in enumerate([(zx, ZX), (cam, CAM)]):
            by = gy + j * 18
            w = max(3, bw * v / top)
            body.append(bar(bx, by, w, 16, c))
            body.append(f'<text x="{bx+w+6}" y="{by+12.5}" font-size="12" fill="{INK if j == 0 else MUTED}">{v}{unit}</text>')
    body.append(f'<line x1="{bx}" y1="{py+48}" x2="{bx}" y2="{py+54+7*52-10}" stroke="{LINE}"/>')
body.append(f'<text x="32" y="{H-16}" font-size="12" fill="{MUTED}">Medians of 3 passes. With camera each frame first reaches the UI isolate as Dart bytes; with zx_camera the work runs on the camera\'s own buffer.</text>')
open(f"{OUT}/every-frame.svg", "w").write(svg(W, H, "\n".join(body) + "\n",
    "CPU on a Pixel 4a and energy on an iPhone 17 Pro Max for seven kinds of work on every frame, zx_camera against camera"))

# 3. A button to the documentation.
bw_, bh_ = 300, 56
btn = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{bw_}" height="{bh_}" viewBox="0 0 {bw_} {bh_}" role="img" aria-label="Read the documentation" font-family="{FONT}">'
       f'<title>Read the documentation</title><rect x="1" y="1" width="{bw_-2}" height="{bh_-2}" rx="27" fill="#5ce1e6"/>'
       f'<text x="{bw_/2}" y="35" font-size="19" font-weight="600" fill="#04282a" text-anchor="middle">Read the documentation →</text></svg>\n')
open(f"{OUT}/docs-button.svg", "w").write(btn)
btn2 = btn.replace('fill="#5ce1e6"', f'fill="{CARD}" stroke="#5ce1e6" stroke-width="2"').replace('fill="#04282a"', 'fill="#7feaee"') \
          .replace("Read the documentation →", "See all the measurements →").replace('aria-label="Read the documentation"', 'aria-label="See all the measurements"') \
          .replace("<title>Read the documentation</title>", "<title>See all the measurements</title>")
open(f"{OUT}/measurements-button.svg", "w").write(btn2)
