#!/usr/bin/env python3
"""How zx_camera holds out on a device: `make stability DEVICE=<id>`.

Runs example/integration_test/stability_test.dart in a profile build, as close
to what a user has as a test gets, one scenario at a time. It does to the device
what a test asks for (leaves the app, answers the question about the camera),
and measures the app from outside where it can: the memory and the objects of
Android, the leaks of macOS. On Linux it tells only whether the test passes.

  python3 tool/stability.py DEVICE [SCENARIO...]

Scenarios, all that the device can do by default:
  cycles      100 cameras opened and closed: memory does not grow
  soak        10 minutes while tasks come and go: frames, memory
  leaves      10 times to the home screen or the system's camera, and back
  permission  the user closes the question, says no twice, then yes in the
              settings (Android)
  hidden      150 seconds with the app hidden: frames as before (macOS, Linux)
  exit        the app is closed with a preview on: no crash after it (Android)

CYCLES, SOAK, HIDDEN (seconds) and LEAVES in the environment change the numbers.
DEVICE is an adb serial, the UDID of an iPhone or iPad, macos or linux. Keep the phone
unlocked, an iPhone on a cable, and do not touch it meanwhile. Logs go to
build/stability/.
"""
import datetime
import os
import queue
import re
import signal
import subprocess
import sys
import threading
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EXAMPLE = os.path.join(ROOT, 'example')
OUT = os.path.join(ROOT, 'build', 'stability')
ANDROID_APP = 'com.markosyan.zx_camera_example'
IOS_APP = 'com.markosyan.zxCameraExample'
MAC_APP = 'zx_camera_example'
# As Linux names the process: its first 15 characters.
LINUX_APP = 'zx_camera_examp'
CAMERA = 'android.permission.CAMERA'
WINDOW = '/sdcard/zx_window.xml'

# Until a test says something for the first time: the build, then the start of
# the app. And between two lines of a test after that.
BUILD_TIMEOUT = 20 * 60
START_TIMEOUT = 4 * 60
QUIET_TIMEOUT = 8 * 60

# The most that Android may add between the first and the last measurement of
# a scenario: MB of the whole app, and of each kind of thing that a camera left
# open keeps (binders, threads).
MOST_PSS = 40
MOST_OBJECTS = 30
# And macOS, in MB of its heap.
MOST_HEAP = 10
# Seconds in which what a closed app left behind would crash it.
EXIT_WAIT = 10

SCENARIOS = {
    'cycles': lambda: 'CYCLES=%s' % os.environ.get('CYCLES', '100'),
    'soak': lambda: 'SOAK=%s' % os.environ.get('SOAK', '600'),
    'leaves': lambda: 'LEAVES=%s' % os.environ.get('LEAVES', '10'),
    'permission': lambda: 'PERMISSION=true',
    'hidden': lambda: 'HIDDEN=%s' % os.environ.get('HIDDEN', '150'),
    'exit': lambda: 'EXIT=true',
}
OF_KIND = {
    'android': ['cycles', 'soak', 'leaves', 'permission', 'exit'],
    'ios': ['cycles', 'soak', 'leaves'],
    'macos': ['cycles', 'soak', 'hidden'],
    'linux': ['cycles', 'soak', 'hidden'],
}


def sh(*command, timeout=60):
    done = subprocess.run(command, capture_output=True, text=True, timeout=timeout)
    return done.stdout + done.stderr


def adb(device, *command):
    return sh('adb', '-s', device, *command)


class Device:
    """What a scenario needs of a device; nothing, unless it says otherwise."""

    def prepare(self, scenario):
        """Before the app is built."""

    def installed(self, scenario):
        """After the app is installed, before it starts."""

    def finish(self, scenario):
        """After the test."""

    def memory(self, label):
        """What the app holds now, measured from outside."""
        return {}

    def judge(self, first, last):
        """What is wrong between the first and the last measurement."""
        return []


class Android(Device):
    def __init__(self, device, stamp):
        self.device = device
        self.stamp = stamp

    def shell(self, *command):
        return adb(self.device, 'shell', *command)

    def prepare(self, scenario):
        self.shell('am', 'force-stop', ANDROID_APP)
        if scenario == 'permission':
            # As after the first installation: not allowed, and never asked,
            # with none of what the app remembers of the answers.
            # Now, while the app does not run: taking the camera away ends it.
            self.shell('pm', 'clear', ANDROID_APP)
            self.shell('pm', 'revoke', ANDROID_APP, CAMERA)
            self.shell('pm', 'clear-permission-flags', ANDROID_APP, CAMERA, 'user-set', 'user-fixed')
        else:
            self.shell('pm', 'grant', ANDROID_APP, CAMERA)

    def installed(self, scenario):
        # An app that was not there before has no answer of the user yet.
        if scenario != 'permission':
            self.shell('pm', 'grant', ANDROID_APP, CAMERA)

    def finish(self, scenario):
        self.shell('pm', 'grant', ANDROID_APP, CAMERA)

    def back(self):
        self.shell('am', 'start', '-n', ANDROID_APP + '/.MainActivity', '-a', 'android.intent.action.MAIN',
                   '-c', 'android.intent.category.LAUNCHER')

    def leave(self, where):
        if where == 'camera':
            self.shell('am', 'start', '-a', 'android.media.action.STILL_IMAGE_CAMERA')
            time.sleep(4)
        else:
            self.shell('input', 'keyevent', 'KEYCODE_HOME')
            time.sleep(3)
        self.back()

    def answer(self, what):
        """Taps the button of the system's question, or closes it without an answer."""
        name = 'deny' if what == 'dismiss' else what
        end = time.time() + 30
        while time.time() < end:
            # Not the screen of the last time, if this one cannot be read.
            self.shell('rm', '-f', WINDOW)
            self.shell('uiautomator', 'dump', WINDOW)
            window = self.shell('cat', WINDOW)
            button = re.search(
                r'resource-id="[^"]*permission_%s[^"]*"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"' % name, window)
            if button and what == 'dismiss':
                self.shell('input', 'keyevent', 'KEYCODE_BACK')
                return 'closed'
            if button:
                left, top, right, bottom = map(int, button.groups())
                self.shell('input', 'tap', str((left + right) // 2), str((top + bottom) // 2))
                return 'tapped'
            time.sleep(0.5)
        return 'no question on the screen'

    def exit(self):
        """What the app crashed with once its activity was gone, if it did."""
        self.shell('logcat', '-b', 'crash', '-c')
        time.sleep(EXIT_WAIT)
        crash = self.shell('logcat', '-b', 'crash', '-d')
        if ANDROID_APP not in crash:
            return None
        causes = [line.split(': ', 1)[-1].strip() for line in crash.splitlines()
                  if 'Exception' in line and 'FATAL EXCEPTION' not in line]
        return causes[0] if causes else 'crashed'

    def settings(self):
        time.sleep(3)
        top = [line.strip() for line in self.shell('dumpsys', 'activity', 'activities').splitlines()
               if 'ResumedActivity' in line]
        self.shell('pm', 'grant', ANDROID_APP, CAMERA)
        time.sleep(1)
        self.back()
        return 'on top: ' + (top[0] if top else 'unknown')

    def memory(self, label):
        text = self.shell('dumpsys', 'meminfo', ANDROID_APP)
        with open(os.path.join(OUT, '%s-%s-meminfo-%s.txt' % (self.device, self.stamp, label)), 'w') as f:
            f.write(text)
        values = {}
        for name in ('TOTAL PSS', 'Java Heap', 'Native Heap', 'Graphics'):
            found = re.search(name + r':\s+(\d+)', text)
            if found:
                values[name + ' MB'] = round(int(found.group(1)) / 1024, 1)
        for name in ('Activities', 'Views', 'AppContexts', 'Local Binders', 'Proxy Binders', 'Death Recipients'):
            found = re.search(name + r':\s+(\d+)', text)
            if found:
                values[name] = int(found.group(1))
        pid = self.shell('pidof', ANDROID_APP).strip()
        found = re.search(r'Threads:\s+(\d+)', self.shell('cat', '/proc/%s/status' % pid))
        if found:
            values['Threads'] = int(found.group(1))
        return values

    def judge(self, first, last):
        misses = []
        if last.get('TOTAL PSS MB', 0) - first.get('TOTAL PSS MB', 0) > MOST_PSS:
            misses.append('the app grew by more than %d MB' % MOST_PSS)
        for name in ('Local Binders', 'Proxy Binders', 'Death Recipients', 'Threads'):
            if last.get(name, 0) - first.get(name, 0) > MOST_OBJECTS:
                misses.append('%s grew by more than %d' % (name, MOST_OBJECTS))
        if last.get('Activities', 1) > max(1, first.get('Activities', 1)):
            misses.append('an activity was left')
        return misses


class Ios(Device):
    def __init__(self, device):
        self.device = device

    def launch(self, app):
        return sh('xcrun', 'devicectl', 'device', 'process', 'launch', '--device', self.device, app)

    def leave(self, where):
        self.launch('com.apple.camera' if where == 'camera' else 'com.apple.Preferences')
        time.sleep(4)
        out = self.launch(IOS_APP)
        return None if 'Launched application' in out else out.strip().splitlines()[-1:]


class Mac(Device):
    def __init__(self, stamp):
        self.stamp = stamp

    def prepare(self, scenario):
        # One that a run left behind would hide the window of this one.
        sh('pkill', '-x', MAC_APP)

    def memory(self, label):
        pid = sh('pgrep', '-n', '-x', MAC_APP).split()
        if not pid:
            return {}
        report = sh('leaks', pid[-1], timeout=300)
        path = os.path.join(OUT, 'macos-%s-leaks-%s.txt' % (self.stamp, label))
        with open(path, 'w') as f:
            f.write(report)
        values = {'report': os.path.relpath(path, ROOT)}
        found = re.search(r'(\d+) leaks? for (\d+) total leaked bytes', report)
        if found:
            values['leaks'] = int(found.group(1))
            values['leaked bytes'] = int(found.group(2))
        # What is still reachable, and so no leak for the tool, grows here.
        found = re.search(r'(\d+) nodes malloced for (\d+) KB', report)
        if found:
            values['heap blocks'] = int(found.group(1))
            values['heap MB'] = round(int(found.group(2)) / 1024, 1)
        found = re.search(r'Physical footprint:\s+([\d.]+)M', report)
        if found:
            values['footprint MB'] = float(found.group(1))
        # Those of the plugin, by the names of its classes. What the core
        # leaks has no name here: its tests run under a sanitizer for that.
        values['ours'] = len(re.findall(r'zx_camera\.', report))
        return values

    def judge(self, first, last):
        misses = []
        if last.get('ours', 0) > 0:
            misses.append('leaks with zx_camera in them, see %s' % last.get('report'))
        if last.get('leaked bytes', 0) - first.get('leaked bytes', 0) > 1024 * 1024:
            misses.append('more than 1 MB leaked meanwhile, see %s' % last.get('report'))
        if last.get('heap MB', 0) - first.get('heap MB', 0) > MOST_HEAP:
            misses.append('the heap grew by more than %d MB, see %s' % (MOST_HEAP, last.get('report')))
        return misses


class Linux(Device):
    def prepare(self, scenario):
        # One that a run left behind would keep the camera.
        sh('pkill', '-x', LINUX_APP)


def pump(stream, lines):
    for line in stream:
        lines.put(line)
    lines.put(None)


def stop(test):
    """Ends `flutter run` and all it started: with q, the app as well."""
    for tell in (lambda: test.stdin.write('q\n'), test.stdin.close):
        try:
            tell()
        except OSError:
            # It has ended by itself.
            pass
    try:
        test.wait(timeout=30)
    except subprocess.TimeoutExpired:
        pass
    try:
        os.killpg(test.pid, signal.SIGKILL)
    except OSError:
        pass


def run(device, platform, scenario, log_path):
    """Runs a scenario once. Returns (passed, results, misses), or None if the
    test never began."""
    platform.prepare(scenario)
    # Without the profiler of the Dart VM: its buffer of samples fills for many
    # minutes, 2 MB a minute, which looks like a leak.
    test = subprocess.Popen(
        ['flutter', 'run', '--profile', '--no-enable-dart-profiling', '-d', device,
         '-t', 'integration_test/stability_test.dart', '--dart-define=' + SCENARIOS[scenario]()],
        cwd=EXAMPLE, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        bufsize=1, start_new_session=True)
    lines = queue.Queue()
    threading.Thread(target=pump, args=(test.stdout, lines), daemon=True).start()
    results, measured, began, passed, patience = [], [], False, False, BUILD_TIMEOUT
    with open(log_path, 'w') as log:
        while True:
            try:
                line = lines.get(timeout=QUIET_TIMEOUT if began else patience)
            except queue.Empty:
                if not began:
                    stop(test)
                    return None
                results.append('nothing for %d minutes: stopped' % (QUIET_TIMEOUT // 60))
                break
            if line is None:
                break
            log.write(line)
            log.flush()
            if 'Installing ' in line or 'Xcode build done' in line or 'Built build/' in line:
                patience = START_TIMEOUT
            if 'Installing ' in line:
                platform.installed(scenario)
            if 'All tests passed' in line or 'Some tests failed' in line:
                passed = 'All tests passed' in line
                break
            if 'ZXRESULT ' in line:
                began = True
                results.append(line.split('ZXRESULT ', 1)[1].strip())
                print('  ' + results[-1], flush=True)
            elif 'ZXSTABILITY ' in line:
                began = True
                verb, _, argument = line.split('ZXSTABILITY ', 1)[1].strip().partition(' ')
                if verb == 'exit':
                    # The test does not go on: the app is gone.
                    crash = platform.exit()
                    results.append('exit: ' + (crash or 'no crash in %d s' % EXIT_WAIT))
                    print('  ' + results[-1], flush=True)
                    passed = not crash
                    break
                elif verb == 'memory':
                    values = platform.memory(argument)
                    if values:
                        measured.append(values)
                        print('  %s: %s' % (argument, ', '.join('%s %s' % pair for pair in values.items())),
                              flush=True)
                else:
                    said = getattr(platform, verb)(argument) if argument else getattr(platform, verb)()
                    if said:
                        log.write('%s %s: %s\n' % (verb, argument, said))
                        if verb != 'leave':
                            print('  %s %s: %s' % (verb, argument, said), flush=True)
    stop(test)
    platform.finish(scenario)
    misses = platform.judge(measured[0], measured[-1]) if len(measured) > 1 else []
    return passed, results, misses


def main():
    if len(sys.argv) < 2 or sys.argv[1].startswith('-'):
        sys.exit(__doc__)
    device = sys.argv[1]
    stamp = datetime.datetime.now().strftime('%Y%m%d-%H%M%S')
    if device == 'macos':
        kind, platform = 'macos', Mac(stamp)
    elif device == 'linux':
        kind, platform = 'linux', Linux()
    elif device in sh('adb', 'devices'):
        kind, platform = 'android', Android(device, stamp)
    else:
        kind, platform = 'ios', Ios(device)
    scenarios = sys.argv[2:] or OF_KIND[kind]
    for scenario in scenarios:
        if scenario not in OF_KIND[kind]:
            sys.exit('%s: not a scenario of %s (%s)' % (scenario, kind, ', '.join(OF_KIND[kind])))
    os.makedirs(OUT, exist_ok=True)
    failed = []
    for scenario in scenarios:
        print('%s …' % scenario, flush=True)
        log_path = os.path.join(OUT, '%s-%s-%s.log' % (device, stamp, scenario))
        outcome = run(device, platform, scenario, log_path)
        if outcome is None:
            print('  the test did not begin: once more', flush=True)
            outcome = run(device, platform, scenario, log_path)
        if outcome is None:
            outcome = (False, [], ['the test did not begin'])
        passed, _, misses = outcome
        for miss in misses:
            print('  ' + miss)
        if passed and not misses:
            print('  passed')
        else:
            print('  FAILED, see %s' % os.path.relpath(log_path, ROOT))
            failed.append(scenario)
    print('\n%s: %s' % (device, 'failed: ' + ', '.join(failed) if failed else 'all passed'))
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main()
