#!/usr/bin/env python3
"""The notes of a GitHub release of zx_camera, from its CHANGELOG section.

    tool/release_notes.py 0.1.0 > notes.md

The install line, the links, then the section as it is written, and the
comparison with the previous version.
"""
import os
import re
import sys

PACKAGE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
REPO = 'https://github.com/khoren93/flutter_zxing'


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    version = sys.argv[1]
    with open(os.path.join(PACKAGE, 'CHANGELOG.md'), encoding='utf-8') as f:
        changelog = f.read()
    heads = list(re.finditer(r'^## +v?(\S+)', changelog, re.M))
    for i, head in enumerate(heads):
        if head.group(1) == version:
            break
    else:
        sys.exit(f'CHANGELOG.md has no "## {version}" section')
    end = heads[i + 1].start() if i + 1 < len(heads) else len(changelog)
    previous = heads[i + 1].group(1) if i + 1 < len(heads) else None
    # One bullet is one line: GitHub shows a break inside one as a break.
    body = re.sub(r'\n(?=[ \t]+\S)[ \t]+', ' ', changelog[head.end():end])
    tag = f'zx_camera-v{version}'
    out = [
        '```bash',
        f'flutter pub add zx_camera:^{version}',
        '```',
        '',
        f'- 📦 [pub.dev](https://pub.dev/packages/zx_camera/versions/{version})',
        '- 📖 [Documentation](https://khoren.dev/flutter_zxing/zx_camera/)',
        f'- 📝 [Changelog]({REPO}/blob/{tag}/packages/zx_camera/CHANGELOG.md)',
        '',
        body.strip(),
    ]
    if previous:
        out += ['', f'**Full changes:** [zx_camera-v{previous}...{tag}]'
                f'({REPO}/compare/zx_camera-v{previous}...{tag})']
    print('\n'.join(out))


if __name__ == '__main__':
    main()
