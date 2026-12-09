#!/usr/bin/env python3
"""zx_camera against the camera plugin on a phone: `make perf DEVICE=<id>`.

Runs the example in a profile build with diagnostics at start
(--dart-define=ZX_DIAGNOSTICS=true), reads the report it writes to the log,
saves it to build/perf/, and does it PASSES times (2 by default). Then prints
the median of the passes for every test.

  python3 tool/perf.py DEVICE [PASSES]

SET picks the tests: pixel (the default, the work the budgets hold), real
(the real tasks: faces, codes, a document and others; run `make models`
first) or all. DEFINES adds dart-defines, such as DEFINES="ZX_TESTS=none,edges"
for some tests only. The output of flutter run goes next to each report, as .log.

The medians of zx_camera are held against its budget for the device, in
tool/perf_budgets.py: it fails if one is missed. With saved reports instead of
a device:

  python3 tool/perf.py --check REPORT...    prints them and checks the budget
  python3 tool/perf.py --budget REPORT...   prints a budget for them

QUICK=1 is the check between full runs: one pass, zx_camera alone (the camera
plugin is only for comparison), each test measured 10 s instead of 25. The
budget is held the same way; a number near it wants a full run.

Keep the phone on a cable, still, on a stand, at a steady light. Allow the
camera once in the app before the first run.
"""
import base64
import datetime
import json
import math
import os
import statistics
import subprocess
import sys
import time

from perf_budgets import BUDGETS

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXAMPLE = os.path.join(ROOT, 'example')
OUT = os.path.join(ROOT, 'build', 'perf')
APP_ID = 'com.markosyan.zx_camera_example'
# Cooling before each run can take up to 3 minutes.
PASS_TIMEOUT = 120 * 60
QUICK = os.environ.get('QUICK', '') not in ('', '0')


def one_pass(device, log_path):
    """Runs diagnostics once and returns its report; the output of flutter run
    goes to [log_path]."""
    # Android keeps the permission over a reinstall: give it, if the app is
    # there already.
    subprocess.run(['adb', '-s', device, 'shell', 'pm', 'grant', APP_ID, 'android.permission.CAMERA'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    defines = ['--dart-define=ZX_SET=' + os.environ.get('SET', 'pixel')]
    if QUICK:
        defines += ['--dart-define=ZX_MEASURE=10', '--dart-define=ZX_SIDES=zx']
    defines += ['--dart-define=' + d for d in os.environ.get('DEFINES', '').split()]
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


def works_of(reports):
    works = []
    for run in reports[0]['runs']:
        if run['work'] not in works:
            works.append(run['work'])
    return works


def show(reports):
    works = works_of(reports)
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
    hot = ['%s on %s (%d)' % (r['work'], r['side'], r['heatBefore'])
           for rep in reports for r in rep['runs'] if r.get('heatBefore', 0) > 1]
    if hot:
        print('began hot after 3 minutes of cooling, heat 2 moderate to 4 critical: ' + ', '.join(hot))
    errors = [(r['work'], r['side'], r['error']) for rep in reports for r in rep['runs'] if 'error' in r]
    for work, side, error in errors:
        print('failed: %s on %s: %s' % (work, side, error))


# Of every device: the least frames a second of a test with frames, of 30, and
# the most slow frames of the UI a second.
LEAST_FRAME_RATE = 27
MOST_SLOW_FRAMES = 2


def budget_of(reports):
    """A budget over the medians of zx_camera: 20 % more CPU and energy, and 20 %
    more memory but at least 5 MB."""
    budget = {}
    for work in works_of(reports):
        limits = {}
        cpu = median(reports, work, 'zx', 'cpuPercent')
        if cpu is None:
            continue
        limits['cpuPercent'] = math.ceil(cpu * 1.2)
        memory = median(reports, work, 'zx', 'memoryAddedMb')
        if memory is not None:
            limits['memoryAddedMb'] = math.ceil(max(memory * 1.2, memory + 5))
        energy = median(reports, work, 'zx', 'energyMw')
        if energy is not None:
            limits['energyMw'] = math.ceil(energy * 1.2)
        budget[work] = limits
    return budget


def check(reports):
    """Prints how the medians of zx_camera keep the budget of the device, and
    returns whether they do."""
    device = reports[0]['device']
    budget = BUDGETS.get(device)
    if budget is None:
        print('\nno budget for %s: see tool/perf_budgets.py' % device)
        return True
    misses = ['%s failed: %s' % (r['work'], r['error'])
              for report in reports for r in report['runs'] if r['side'] == 'zx' and 'error' in r]
    for work, limits in budget.items():
        limits = dict(limits, slowUiFramesPerSecond=MOST_SLOW_FRAMES)
        if work != 'none':
            limits['framesPerSecond'] = LEAST_FRAME_RATE
        for key, limit in limits.items():
            value = median(reports, work, 'zx', key)
            if value is None:
                continue
            least = key == 'framesPerSecond'
            if value < limit if least else value > limit:
                misses.append('%s %s %.1f, budget %s %s' % (work, key, value, 'at least' if least else 'at most', limit))
    if misses:
        print('\nbudget of %s missed:\n  %s' % (device, '\n  '.join(misses)))
    else:
        print('\nbudget of %s kept' % device)
    return not misses


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    if sys.argv[1] in ('--check', '--budget'):
        reports = []
        for path in sys.argv[2:]:
            with open(path) as f:
                reports.append(json.load(f))
        if not reports:
            sys.exit(__doc__)
        if sys.argv[1] == '--budget':
            print(json.dumps({reports[0]['device']: budget_of(reports)}, indent=4))
            return
        show(reports)
        sys.exit(0 if check(reports) else 1)
    device = sys.argv[1]
    passes = int(sys.argv[2]) if len(sys.argv) > 2 else (1 if QUICK else 2)
    os.makedirs(OUT, exist_ok=True)
    reports = []
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    for n in range(passes):
        print('pass %d of %d …' % (n + 1, passes), flush=True)
        path = os.path.join(OUT, '%s-%s-%d%s.json' % (device, stamp, n + 1, '-quick' if QUICK else ''))
        report = one_pass(device, path[:-len('.json')] + '.log')
        with open(path, 'w') as f:
            json.dump(report, f, indent=1)
        print('  saved %s' % os.path.relpath(path, ROOT))
        reports.append(report)
    show(reports)
    if not check(reports):
        sys.exit(1)


if __name__ == '__main__':
    main()
