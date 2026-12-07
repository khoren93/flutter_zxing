"""Runs the example's web tests in headless Chrome, whose fake camera shows a
moving test picture.

    python3 tool/web_test.py [integration_test/<file>.dart ...]

Each test is built for the web, served from localhost (a secure page, as
cameras need) and run with the camera allowed. The console of the page is the
test's output. Chrome comes from $CHROME_PATH or the usual install locations.
"""

import functools
import http.server
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import threading
import time

PACKAGE = pathlib.Path(__file__).resolve().parent.parent
EXAMPLE = PACKAGE / 'example'
TESTS = ['integration_test/web_camera_test.dart']
TIMEOUT = 120  # seconds per test

# What the test binding prints as each test runs, and at the end.
LINE = re.compile(r'"(\d\d:\d\d [+\-~\d ]*:.*)"(?:, source:|$)')
DONE = re.compile(r'All tests passed!|Some tests failed\.')


def chrome():
    candidates = [
        os.environ.get('CHROME_PATH'),
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        shutil.which('google-chrome'),
        shutil.which('google-chrome-stable'),
        shutil.which('chromium'),
    ]
    for path in candidates:
        if path and os.path.exists(path):
            return path
    sys.exit('No Chrome: set CHROME_PATH.')


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def run(test, browser):
    out = PACKAGE / 'build' / 'web_test' / pathlib.Path(test).stem
    subprocess.run(
        ['flutter', 'build', 'web', '--profile', '-t', test, '-o', str(out)],
        cwd=EXAMPLE, check=True, stdout=subprocess.DEVNULL)
    server = http.server.ThreadingHTTPServer(
        ('127.0.0.1', 0), functools.partial(Quiet, directory=str(out)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    profile = tempfile.mkdtemp(prefix='zx_camera_chrome_')
    page = f'http://localhost:{server.server_address[1]}/'
    process = subprocess.Popen(
        [browser, '--headless=new', '--no-first-run',
         '--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream',
         f'--user-data-dir={profile}', '--enable-logging=stderr', '--v=0',
         page],
        stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True,
        errors='replace')
    passed = False
    deadline = time.monotonic() + TIMEOUT
    timer = threading.Timer(TIMEOUT, process.kill)
    timer.start()
    try:
        for line in process.stderr:
            if 'CONSOLE' not in line:
                continue
            match = LINE.search(line)
            text = match.group(1) if match else line.split('] ', 1)[-1].strip()
            print(f'  {text}')
            if DONE.search(line):
                passed = 'All tests passed!' in line
                break
    finally:
        timer.cancel()
        process.kill()
        process.wait()
        server.shutdown()
        shutil.rmtree(profile, ignore_errors=True)
    if time.monotonic() > deadline:
        print(f'  timed out after {TIMEOUT} s')
    return passed


def main():
    browser = chrome()
    failed = []
    for test in sys.argv[1:] or TESTS:
        print(test)
        if not run(test, browser):
            failed.append(test)
    if failed:
        sys.exit(f'Failed: {", ".join(failed)}')
    print('All web tests passed.')


if __name__ == '__main__':
    main()
