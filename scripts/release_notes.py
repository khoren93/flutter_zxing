#!/usr/bin/env python3
"""The notes of a GitHub release, from the CHANGELOG section of a version.

  python3 scripts/release_notes.py 4.1.0 [INTRO] > notes.md

INTRO, if given, is the first paragraph; without it, the section's own
first paragraph, if it has one. Then the install line, the links, the
section's bullets as "What's changed", under its `###` headings if it has
them (bullets that start with "Known issue" as "Known issues"), and the
comparison with the previous version. A bullet or a paragraph is one line:
GitHub shows a line break inside one as a break.
"""
import re
import sys


def section(changelog: str, version: str
            ) -> tuple[str, list[tuple[str, str]], str | None]:
    """The first paragraph of `## version`, its bullets with the `###`
    heading each is under (empty before any), unwrapped, and the version
    below it."""
    heads = list(re.finditer(r'^## +v?(\S+)', changelog, re.M))
    for i, head in enumerate(heads):
        if head.group(1) != version:
            continue
        end = heads[i + 1].start() if i + 1 < len(heads) else len(changelog)
        previous = heads[i + 1].group(1) if i + 1 < len(heads) else None
        intro: list[str] = []
        heading = ''
        bullets: list[tuple[str, str]] = []
        for line in changelog[head.end():end].splitlines():
            if line.startswith('### '):
                heading = line[4:].strip()
            elif line.startswith('* '):
                bullets.append((heading, line[2:].strip()))
            elif line.strip() and bullets and line.startswith(' '):
                bullets[-1] = (heading, bullets[-1][1] + ' ' + line.strip())
            elif line.strip() and not bullets and not heading:
                intro.append(line.strip())
        return ' '.join(intro), bullets, previous
    sys.exit(f'CHANGELOG.md has no "## {version}" section')


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    version = sys.argv[1]
    intro = sys.argv[2] if len(sys.argv) > 2 else ''
    with open('CHANGELOG.md', encoding='utf-8') as f:
        own_intro, bullets, previous = section(f.read(), version)
    intro = intro or own_intro
    changed = [(h, b) for h, b in bullets if not b.startswith('Known issue')]
    known = [re.sub(r'^Known issues?( on [^:]+)?: *', lambda m: (
        f'On{m.group(1)[3:]}, ' if m.group(1) else ''), b)
        for _, b in bullets if b.startswith('Known issue')]
    # The bullets, under the section's own headings where it has them.
    listed: list[str] = []
    for n, (h, b) in enumerate(changed):
        if h and (n == 0 or changed[n - 1][0] != h):
            listed += ['' if listed else None, f'### {h}', '']
        listed.append(f'* {b}')
    listed = [line for line in listed if line is not None]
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
        *listed,
    ]
    if known:
        out += ['', '## Known issues', '', *[f'* {b}' for b in known]]
    if previous:
        out += ['', f'**Full changes:** [v{previous}...v{version}]'
                f'({repo}/compare/v{previous}...v{version})']
    print('\n'.join(out))


if __name__ == '__main__':
    main()
