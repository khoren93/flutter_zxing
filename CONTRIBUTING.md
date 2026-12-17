# Contributing to flutter_zxing

Thank you for helping. Bug reports, ideas, documentation fixes and pull
requests are all welcome.

## Reporting a bug

[Open an issue](https://github.com/khoren93/flutter_zxing/issues/new/choose)
with the bug template. What helps most:

- the flutter_zxing version, `flutter --version`, the platform and device;
- a short piece of code that shows the problem;
- for a code that does not read: **the image itself**, or a photo of it.
  Most reading problems can only be reproduced with the picture.

For a question about using the package, open a
[discussion](https://github.com/khoren93/flutter_zxing/discussions) instead.

## Getting the code

zxing-cpp is a git submodule, so clone recursively:

```bash
git clone --recursive https://github.com/khoren93/flutter_zxing.git
cd flutter_zxing
flutter pub get
(cd example && flutter pub get)
```

If you already cloned without `--recursive`: `git submodule update --init --recursive`.

The repository records the exact zxing-cpp commit (not `.gitmodules`, which
only names the URL). `git pull` and `git checkout` move that record but leave
the submodule where it was, so run once:

```bash
git config submodule.recurse true
```

The build hook stops with a message when the submodule is at another commit
than the recorded one (`git submodule update` fixes it). To update zxing-cpp,
check out the new commit in `third_party/zxing-cpp` and `git add` it before
building.

The package's build hook (`hook/build.dart`) compiles zxing-cpp for Android,
iOS, macOS, Linux and Windows: nothing else to install. The first build takes
a minute or two; later builds are cached.

The web engine is WebAssembly built with a pinned Emscripten and is not
committed: `make wasm` builds it into `assets/web/` (it installs Emscripten
into `~/.cache/flutter_zxing/emsdk` the first time).

## The repository

| Path | What |
|---|---|
| `lib/src/` | The Dart package, in layers (below): `barcode/`, `engine/`, `reading/`, `writing/` (core), `content/`, `rendering/`, `scanning/`; `legacy/` is the deprecated 3.x API |
| `native/` | `fzx`, the small C API over zxing-cpp used by every platform |
| `hook/` | The build hook that compiles the native engine |
| `assets/web/` | The Web Worker; the built WebAssembly lands here |
| `third_party/` | zxing-cpp (submodule) and stb |
| `example/` | The demo app (`lib/main.dart`) and developer screens |
| `tool/` | Engine tools: WebAssembly build, source list, test corpus, browser tests |
| `benchmark/` | Scan benchmarks and their raw data |
| `doc/` | Pointers to the guides, which are on the documentation site now |
| `website/` | The documentation site (VitePress), published with the demo to GitHub Pages |

### Layers

flutter_zxing is zxing-cpp for Flutter first. The core works without
anything else, and every other feature is a layer on top of it.
Dependencies only go down; `test/architecture_test.dart` checks the imports.

| Layer | Folders in `lib/src/` | What belongs there | May import |
|---|---|---|---|
| core | `barcode/`, `engine/`, `reading/`, `writing/`, `errors.dart` | what zxing-cpp does: reading, writing, the module matrix, plain SVG/PNG/raster | the core; Flutter only for `dart:ui` types (`foundation`, `painting`), no widgets |
| content | `content/` | payloads parsed and built by their standards (Wi-Fi, vCard, GS1…) | core |
| rendering | `rendering/` | `BarcodeView`, `BarcodeStyle`, styled export | core |
| scanner | `scanning/` | camera, controller, templates, UI | core, content, rendering |
| legacy | `legacy/` | the 3.x API over the core | core |

Where a new feature goes:

- **Core:** only what zxing-cpp has, close to its own API. No interpreting of
  payloads, no UI.
- **A layer in the package:** based on a standard, or useful to many apps.
- **The example:** only code that shows the API. Logic that users of the
  package would need belongs in the package.

Each layer has its entry point (`lib/core.dart`, `content.dart`,
`rendering.dart`, `scanner.dart`), which exports the entry points of the
layers it builds on; `lib/flutter_zxing.dart` exports everything.

## Running the demo

`make` lists every task. The most used:

```bash
make run-ios            # first connected iPhone or iPad
make run-android        # first connected Android device
make run-web            # Chrome; builds the WebAssembly engine if missing
make run-desktop        # this computer
make run-ios APP=showcase           # the scanner templates
make diag                           # engine settings, numbers, the benchmark
```

The camera is much smoother in release builds, the default of `make run-*`
(`MODE=debug` for a debug build).

## Tests

```bash
flutter test --exclude-tags native    # unit and widget tests, no engine
make fixtures                         # the test corpus, once (needs dwebp: brew install webp)
flutter test --tags native            # the real engine on this computer
```

CI checks the package: lint (the example's format and analyzer too) and
every test on Linux, and by hand ("Run workflow") the engine on macOS,
Windows and the lowest supported Flutter. The example app is built and tested
here, before a pull request that changes it and before a release:

```bash
make example-test              # its analyzer and widget tests
make integration DEVICE=macos  # its integration tests on a device
make web-test                  # the engine in headless Chrome (needs ffmpeg)
```

The integration tests run inside the example app:
`integration_test/app_test.dart` runs every part (`corpus.dart`, `ffi.dart`,
...) in one launch of the app: each launch is a build, an install and a start
of its own, and a desktop app cannot be started twice in one `flutter test`
run. One part alone:

```bash
cd example
flutter test integration_test/app_test.dart -d macos --plain-name ffi
```

## The documentation site

`website/` is the site at <https://khoren.dev/flutter_zxing/>, with
the demo at `/demo/`. It needs Node.js 18 or newer.

```bash
make site          # serve it at http://localhost:5173/flutter_zxing/
make site-check    # every Dart sample on it compiles against the package
make site-build    # build it, which fails on a link to a missing page
```

A sample may be a fragment: a few statements, a widget, the members of a
State. A block that is not meant to compile, such as 3.x code shown for
comparison, gets `<!-- snippet: skip -->` on the line above. The template
screenshots are rendered from the package (`make site-shots`), not
committed. To try the live demo in `make site`, run the demo with `make
run-web` and point the site at it: `VITE_DEMO_URL=http://localhost:<port>/`.

## Translations

The scanner's texts are ARB files in `lib/l10n/`: `scanner_en.arb` is the
template, with a description of every text for translators. To add a
language, copy it to `scanner_<language>.arb`, translate every text (a test
fails on a missing one) and run `make l10n`, which regenerates
`lib/src/scanning/l10n/`. That code is committed, so apps need no setup; CI
fails when it does not match the ARB files.

## Pull requests

- One change per pull request, with a test where it can have one.
- `dart format .` and `flutter analyze` must be clean; CI checks both.
- Public API needs dartdoc. Do not change the public API without opening an
  issue first: after a release it can only change in a new major version.
- Add a line to `CHANGELOG.md` under the unreleased version for anything a
  user of the package would notice.
- Do not commit generated files: the WebAssembly engine, the test corpus,
  screenshots or test images. They are built from the sources. The
  scanner's texts (`make l10n`) are the exception.

## Updating zxing-cpp

```bash
cd third_party/zxing-cpp && git fetch --tags && git checkout <tag>
git submodule update --init && cd -   # zxing-cpp's own zint submodule
make sources      # regenerate the source lists in hook/build.dart and the GS1 table
make fixtures     # regenerate the corpus
UPDATE_CORPUS=1 flutter test test/engine/corpus_test.dart   # record what it reads now
flutter test      # then the whole suite
```

Look through the change of `example/assets/fixtures/corpus_expected.json`
before committing it: every difference is a code the new zxing-cpp reads
differently. Update the version in `zxingCppVersion`
(`lib/src/engine/barcode_engine.dart`, the engine tests compare it) and in
`website/formats.md`.

## Releasing

For maintainers. A release is published by pushing its tag:

1. Set `version:` in `pubspec.yaml`, turn `## Unreleased` in
   `CHANGELOG.md` into `## <version>`, run `flutter pub get` in `example/`
   and `dart pub get` in `tool/`, and commit on `main`.
2. Check locally (`make example-test`, `make web-test`, `make site-check`,
   `make publish-dry`), push, and run the CI by hand ("Run workflow") for
   the engine on macOS, Windows and the lowest Flutter. Measure the phones
   (`make perf DEVICE=<id>`, within the budgets) when the engine, the
   reading options or the camera path changed since the last measurement;
   a release without such changes keeps those numbers.
3. Tag and push the tag:
   `git tag -a v<version> -m "v<version>" && git push origin v<version>`.

`.github/workflows/publish.yml` then builds the WebAssembly engine,
publishes to pub.dev and makes the GitHub release from the CHANGELOG section
(`scripts/release_notes.py`). Without the workflow, `make publish` publishes
from this computer, and the tag follows.

The site, the web demo and ZXScanner on the web are published by
`.github/workflows/pages.yml` when a release is tagged (`v…`, `zx_camera-v…`,
`zxscanner-v…`), not on every push. Each part is built from the newest tag
of its own project, so a tag changes only its project's part. A fix of the
documentation between releases goes out with "Run workflow", with `main`
given for that part.

## License

By contributing, you agree that your contributions are licensed under the
[MIT License](LICENSE) of this project.
