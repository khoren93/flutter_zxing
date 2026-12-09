#!/usr/bin/env python3
"""What pub would publish, and what it says about it.

The rules of the repository hide packages/ from pub, so that the package in its
root is published without them. This one is therefore checked, and published,
from a copy of its files outside of the repository: those git knows and those
it would take, as they are now.

    tool/package.py

Builds the WebAssembly of the web first (tool/build_wasm.sh: emcc on PATH or
the emsdk in $EMSDK), which git does not keep and the package has to carry.

Prints where the copy is: `dart pub publish` there publishes it.

    tool/package.py --publish

publishes it without asking, after the same checks: what the workflow of a
`zx_camera-v<version>` tag runs (.github/workflows/zx_camera_publish.yml).
"""
import os
import shutil
import subprocess
import sys
import tempfile

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# Built, not committed, and published.
BUILT = ['assets/web/zxc.wasm']


def main():
    publish = sys.argv[1:] == ['--publish']
    if sys.argv[1:] and not publish:
        sys.exit(__doc__)
    if subprocess.run(['tool/build_wasm.sh'], cwd=PACKAGE).returncode != 0:
        return 1
    listed = subprocess.run(
        ['git', 'ls-files', '-co', '--exclude-standard', '-z', '--', '.'],
        cwd=PACKAGE, check=True, capture_output=True).stdout
    copy = tempfile.mkdtemp(prefix='zx_camera-')
    for name in listed.decode().split('\0') + BUILT:
        source = os.path.join(PACKAGE, name)
        # A file that was deleted and not committed yet is still listed.
        if not name or not os.path.isfile(source):
            continue
        target = os.path.join(copy, name)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        shutil.copy2(source, target)
    print(f'The copy: {copy}', flush=True)
    return subprocess.run(
        ['dart', 'pub', 'publish', '--force' if publish else '--dry-run'],
        cwd=copy).returncode


if __name__ == '__main__':
    sys.exit(main())
