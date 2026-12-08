#!/usr/bin/env python3
"""Renders the screenshots of the site and the README, not committed.

Each website/shots/<name>.html is a screen of the example app, 390 by 844, as
its design draws it, with measured numbers; this makes it
website/public/shots/<name>.png, at twice the size, with headless Chrome.

    tool/render_shots.py

CHROME names the browser where it is not found.
"""
import os
import shutil
import subprocess
import sys

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(PACKAGE, 'website', 'shots')
OUT = os.path.join(PACKAGE, 'website', 'public', 'shots')
CANDIDATES = [
    '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    'google-chrome',
    'google-chrome-stable',
    'chromium',
    'chromium-browser',
]


def chrome():
    for name in [os.environ.get('CHROME')] + CANDIDATES:
        if name and (os.path.isfile(name) or shutil.which(name)):
            return name
    sys.exit('No Chrome: set CHROME to the browser.')


def main():
    browser = chrome()
    os.makedirs(OUT, exist_ok=True)
    for file in sorted(os.listdir(SHOTS)):
        if not file.endswith('.html'):
            continue
        out = os.path.join(OUT, file[:-len('.html')] + '.png')
        subprocess.run(
            [browser, '--headless=new', '--hide-scrollbars', '--no-sandbox',
             '--force-device-scale-factor=2', '--window-size=390,844',
             # Time for the fonts to come.
             '--virtual-time-budget=5000',
             '--screenshot=' + out, 'file://' + os.path.join(SHOTS, file)],
            check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        print(os.path.relpath(out, PACKAGE))


if __name__ == '__main__':
    main()
