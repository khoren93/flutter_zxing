#!/usr/bin/env python3
"""The notes of a GitHub release, from the CHANGELOG section of a version.

  python3 scripts/release_notes.py 4.1.0 [INTRO] > notes.md

INTRO, if given, is the first paragraph. Then the install line, the links,
the section's bullets as "What's changed" (bullets that start with "Known
issue" as "Known issues"), and the comparison with the previous version.
A bullet is one line: GitHub shows a line break inside one as a break.
"""
import re
import sys


def section(changelog: str, version: str) -> tuple[list[str], str | None]:
    """The bullets of `## version`, unwrapped, and the version below it."""
    heads = list(re.finditer(r'^## +v?(\S+)', changelog, re.M))
    for i, head in enumerate(heads):
        if head.group(1) != version:
            continue
        end = heads[i + 1].start() if i + 1 < len(heads) else len(changelog)
        previous = heads[i + 1].group(1) if i + 1 < len(heads) else None
        bullets: list[str] = []
        for line in changelog[head.end():end].splitlines():
            if line.startswith('* '):
                bullets.append(line[2:].strip())
            elif line.strip() and bullets and line.startswith(' '):
                bullets[-1] += ' ' + line.strip()
        return bullets, previous
    sys.exit(f'CHANGELOG.md has no "## {version}" section')


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    version = sys.argv[1]
    intro = sys.argv[2] if len(sys.argv) > 2 else ''
    with open('CHANGELOG.md', encoding='utf-8') as f:
        bullets, previous = section(f.read(), version)
    changed = [b for b in bullets if not b.startswith('Known issue')]
    known = [re.sub(r'^Known issues?( on [^:]+)?: *', lambda m: (
        f'On{m.group(1)[3:]}, ' if m.group(1) else ''), b)
        for b in bullets if b.startswith('Known issue')]
    repo = 'https://github.com/khoren93/flutter_zxing'
    out = []
    if intro:
        out += [intro, '']
    out += [
        '```bash',
        f'flutter pub add flutter_zxing:^{version}',
        '```',
        '',
        f'- 📦 [pub.dev](https://pub.dev/packages/flutter_zxing/versions/{version})',
        '- 🌐 [Web demo](https://khoren93.github.io/flutter_zxing/)',
        f'- 📝 [Changelog]({repo}/blob/v{version}/CHANGELOG.md)',
        '',
        "## What's changed",
        '',
        *[f'* {b}' for b in changed],
    ]
    if known:
        out += ['', '## Known issues', '', *[f'* {b}' for b in known]]
    if previous:
        out += ['', f'**Full changes:** [v{previous}...v{version}]'
                f'({repo}/compare/v{previous}...v{version})']
    print('\n'.join(out))


if __name__ == '__main__':
    main()
