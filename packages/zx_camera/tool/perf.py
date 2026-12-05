#!/usr/bin/env python3
"""zx_camera against the camera plugin on a phone: `make perf DEVICE=<id>`.

Runs the example in a profile build with diagnostics at start
(--dart-define=ZX_DIAGNOSTICS=true), reads the report it writes to the log,
saves it to build/perf/, and does it PASSES times (3 by default). Then prints
the median of the passes for every test.

  python3 tool/perf.py DEVICE [PASSES]

DEFINES adds dart-defines, such as DEFINES="ZX_TESTS=none,edges" for some
tests only. The output of flutter run goes next to each report, as .log.

Keep the phone on a cable, still, on a stand, at a steady light. Allow the
camera once in the app before the first run.
"""
import base64
import datetime
import json
import os
import statistics
import subprocess
import sys
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXAMPLE = os.path.join(ROOT, 'example')
OUT = os.path.join(ROOT, 'build', 'perf')
APP_ID = 'com.markosyan.zx_camera_example'
PASS_TIMEOUT = 25 * 60


def one_pass(device, log_path):
    """Runs diagnostics once and returns its report; the output of flutter run
    goes to [log_path]."""
    # Android keeps the permission over a reinstall: give it, if the app is
    # there already.
    subprocess.run(['adb', '-s', device, 'shell', 'pm', 'grant', APP_ID, 'android.permission.CAMERA'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    defines = ['--dart-define=' + d for d in os.environ.get('DEFINES', '').split()]
    run = subprocess.Popen(
        ['flutter', 'run', '--profile', '-d', device, '--dart-define=ZX_DIAGNOSTICS=true'] + defines,
        cwd=EXAMPLE, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, bufsize=1)
    chunks = []
    started = time.time()
    log = open(log_path, 'w')
    try:
        for line in run.stdout:
            log.write(line)
            if 'ZXREPORT ' in line:
                part = line.split('ZXREPORT ', 1)[1].strip()
                if part == 'END':
                    break
                chunks.append(part)
            elif 'Error' in line or 'error:' in line or 'Exception' in line:
                print('  ' + line.rstrip())
            if time.time() - started > PASS_TIMEOUT:
                raise TimeoutError('no report in %d minutes' % (PASS_TIMEOUT // 60))
        else:
            raise RuntimeError('flutter run ended without a report, see ' + os.path.relpath(log_path, ROOT))
    finally:
        log.close()
        try:
            run.stdin.write('q\n')
            run.stdin.flush()
            run.wait(timeout=30)
        except Exception:
            run.kill()
    return json.loads(base64.b64decode(''.join(chunks)).decode())


def median(reports, work, side, key):
    values = []
    for report in reports:
        for run in report['runs']:
            if run['work'] == work and run['side'] == side and key in run:
                values.append(run[key])
    return statistics.median(values) if values else None


def frame_cost(report, work, side):
    """CPU ms a frame beyond the preview, as the example's Results count it."""
    runs = {(r['work'], r['side']): r for r in report['runs'] if 'cpuPercent' in r}
    run, preview = runs.get((work, side)), runs.get(('none', side))
    if not run or not preview or run['framesPerSecond'] <= 0:
        return None
    return max(0.0, (run['cpuPercent'] - preview['cpuPercent']) / 100 / run['framesPerSecond'] * 1000)


def show(reports):
    works = []
    for run in reports[0]['runs']:
        if run['work'] not in works:
            works.append(run['work'])
    first = reports[0]
    print('\n%s · %s · %s · %d passes, medians\n' % (first['device'], first['system'], first['build'], len(reports)))
    energy = any('energyMw' in run for report in reports for run in report['runs'])
    print('%-11s %17s %17s %15s %19s' % ('test', 'CPU %', 'frames/s', '+memory MB', 'ms a frame')
          + (' %17s' % 'energy mW' if energy else ''))
    print('%-11s %17s %17s %15s %19s' % ('', 'zx · camera', 'zx · camera', 'zx · camera', 'zx · camera')
          + (' %17s' % 'zx · camera' if energy else ''))

    def pair(a, b, digits=0):
        f = lambda v: '—' if v is None else ('%.*f' % (digits, v))
        return '%s · %s' % (f(a), f(b))

    for work in works:
        costs = {side: [c for c in (frame_cost(r, work, side) for r in reports) if c is not None]
                 for side in ('zx', 'plugin')}
        cost = {side: statistics.median(v) if v else None for side, v in costs.items()}
        print('%-11s %17s %17s %15s %19s' % (
            work,
            pair(median(reports, work, 'zx', 'cpuPercent'), median(reports, work, 'plugin', 'cpuPercent')),
            pair(median(reports, work, 'zx', 'framesPerSecond'), median(reports, work, 'plugin', 'framesPerSecond')),
            pair(median(reports, work, 'zx', 'memoryAddedMb'), median(reports, work, 'plugin', 'memoryAddedMb')),
            pair(cost['zx'], cost['plugin'], 2))
            + (' %17s' % pair(median(reports, work, 'zx', 'energyMw'), median(reports, work, 'plugin', 'energyMw'))
               if energy else ''))
    print('\n+memory: what the run adds to the memory the app had before its camera opened')
    if energy:
        print('energy: the app as the system estimates it, which counts the kind of core and the clock')
    errors = [(r['work'], r['side'], r['error']) for rep in reports for r in rep['runs'] if 'error' in r]
    for work, side, error in errors:
        print('failed: %s on %s: %s' % (work, side, error))


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    device = sys.argv[1]
    passes = int(sys.argv[2]) if len(sys.argv) > 2 else 3
    os.makedirs(OUT, exist_ok=True)
    reports = []
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    for n in range(passes):
        print('pass %d of %d …' % (n + 1, passes), flush=True)
        path = os.path.join(OUT, '%s-%s-%d.json' % (device, stamp, n + 1))
        report = one_pass(device, path[:-len('.json')] + '.log')
        with open(path, 'w') as f:
            json.dump(report, f, indent=1)
        print('  saved %s' % os.path.relpath(path, ROOT))
        reports.append(report)
    show(reports)


if __name__ == '__main__':
    main()
