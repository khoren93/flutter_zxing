"""Runs the engine's zx_camera processor (fzx_camera.wasm) in headless
browsers: the example's integration_test/web_processor_test.dart, with
zx_camera's test cameras and the browsers' fake cameras.

    python3 tool/web_processor_test.py [integration_test/<file>.dart ...]

The WebAssembly engine is built first (tool/build_wasm.sh, which needs
Emscripten), and the corpus is the example's (make fixtures). Each test is built for the web, with dart2js and with dart2wasm,
served from localhost (a secure page, as cameras need) and run with the camera
allowed: in Chrome, whose frames come from a track processor, and in Firefox,
whose frames come from the video. The console of the page is the test's
output.

Chrome comes from $CHROME_PATH or the usual install locations, Firefox from
$FIREFOX_PATH or the same; BROWSERS=chrome or BROWSERS=firefox runs only one.
A browser that is not there is skipped, unless it is the only one asked for.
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

PACKAGE = pathlib.Path(__file__).resolve().parent.parent
EXAMPLE = PACKAGE / 'example'
# One page for all of them: each page is two builds.
TESTS = ['integration_test/web_processor_test.dart']
TIMEOUT = 300  # seconds per page
# A browser that starts but never runs the page (headless Firefox, now and
# then): the run is tried again once. Not a test that fails.
STARTS = 2
# VERBOSE=1 prints the whole console of the page.
VERBOSE = os.environ.get('VERBOSE') == '1'
# COMPILERS=dart2js or COMPILERS=dart2wasm builds only one.
COMPILERS = [c for c in os.environ.get('COMPILERS', '').split(',') if c]

# What the test binding prints as each test runs, and at the end.
LINE = re.compile(r'"(\d\d:\d\d [+\-~\d ]*:.*?)(?:\\n.*)?"(?:, source:|$)')
DONE = re.compile(r'All tests passed!|Some tests failed\.')

FIREFOX_PREFS = '''
user_pref("media.navigator.streams.fake", true);
user_pref("media.navigator.permission.disabled", true);
user_pref("devtools.console.stdout.content", true);
user_pref("browser.shell.checkDefaultBrowser", false);
user_pref("datareporting.policy.dataSubmissionEnabled", false);
'''


def find(variable, *candidates):
    for path in (os.environ.get(variable), *candidates):
        if path and os.path.exists(path):
            return path
    return None


BROWSERS = {
    'chrome': lambda: find(
        'CHROME_PATH',
        '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
        shutil.which('google-chrome'),
        shutil.which('google-chrome-stable'),
        shutil.which('chromium')),
    'firefox': lambda: find(
        'FIREFOX_PATH',
        '/Applications/Firefox.app/Contents/MacOS/firefox',
        shutil.which('firefox')),
}


def command(browser, path, profile, page):
    if browser == 'chrome':
        return [path, '--headless=new', '--no-first-run',
                '--use-fake-device-for-media-stream',
                '--use-fake-ui-for-media-stream',
                f'--user-data-dir={profile}', '--enable-logging=stderr',
                '--v=0', page]
    pathlib.Path(profile, 'user.js').write_text(FIREFOX_PREFS)
    return [path, '--headless', '--no-remote', '--profile', profile, page]


def is_console(browser, line):
    if browser == 'chrome':
        return 'CONSOLE' in line
    return line.startswith('console.')


class Quiet(http.server.SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def build(test, wasm):
    out = PACKAGE / 'build' / 'web_test' / (
        pathlib.Path(test).stem + ('_wasm' if wasm else '_js'))
    subprocess.run(
        ['flutter', 'build', 'web', '--profile', '-t', test, '-o', str(out)]
        + (['--wasm'] if wasm else ['--no-wasm-dry-run']),
        cwd=EXAMPLE, check=True, stdout=subprocess.DEVNULL)
    return out


def run(out, browser, path):
    """Whether the tests passed, and whether any began."""
    server = http.server.ThreadingHTTPServer(
        ('127.0.0.1', 0), functools.partial(Quiet, directory=str(out)))
    threading.Thread(target=server.serve_forever, daemon=True).start()
    profile = tempfile.mkdtemp(prefix=f'flutter_zxing_{browser}_')
    page = f'http://localhost:{server.server_address[1]}/'
    process = subprocess.Popen(
        command(browser, path, profile, page),
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        errors='replace')
    passed = False
    began = False
    timed_out = threading.Event()

    def kill():
        timed_out.set()
        process.kill()

    timer = threading.Timer(TIMEOUT, kill)
    timer.start()
    try:
        for line in process.stdout:
            if not is_console(browser, line):
                continue
            if VERBOSE:
                print(f'  | {line.rstrip()[:600]}')
            match = LINE.search(line)
            if match:
                began = True
                print(f'  {match.group(1)}')
            elif 'Expected' in line or 'Error' in line:
                print(f'  {line.strip()[:400]}')
            if DONE.search(line):
                passed = 'All tests passed!' in line
                break
    finally:
        timer.cancel()
        process.kill()
        process.wait()
        server.shutdown()
        shutil.rmtree(profile, ignore_errors=True)
    if timed_out.is_set():
        print(f'  timed out after {TIMEOUT} s')
    return passed, began


def main():
    asked = [b for b in os.environ.get('BROWSERS', '').split(',') if b]
    browsers = {}
    for name in asked or BROWSERS:
        path = BROWSERS[name]()
        if path:
            browsers[name] = path
        elif asked:
            sys.exit(f'No {name}: set {name.upper()}_PATH.')
        else:
            print(f'No {name}, skipped.')
    if not browsers:
        sys.exit('No browser.')
    subprocess.run([str(PACKAGE / 'tool' / 'build_wasm.sh')], check=True)
    failed = []
    for test in sys.argv[1:] or TESTS:
        for wasm in (False, True):
            if COMPILERS and ('dart2wasm' if wasm else 'dart2js') not in COMPILERS:
                continue
            out = build(test, wasm)
            for browser, path in browsers.items():
                name = (f'{test} ({"dart2wasm" if wasm else "dart2js"}, '
                        f'{browser})')
                print(name)
                for start in range(STARTS):
                    passed, began = run(out, browser, path)
                    if passed or began:
                        break
                    if start + 1 < STARTS:
                        print('  the page did not run: once more')
                if not passed:
                    failed.append(name)
    if failed:
        sys.exit('Failed:\n  ' + '\n  '.join(failed))
    print('All web tests passed.')


if __name__ == '__main__':
    main()
