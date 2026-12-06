# ZXScanner

A free barcode and QR code scanner and generator for iOS, iPadOS, Android, macOS, Windows, Linux and the web. No ads, no account, no tracking, offline by default. Built on [flutter_zxing](https://pub.dev/packages/flutter_zxing) from pub.dev.

Version 2.0 is being rebuilt from scratch.

## Architecture

- **State:** Riverpod 3, providers written by hand (no code generation), checked by `riverpod_lint`.
- **Routes:** go_router. Scan, History and Create are branches of one shell, and each keeps its own stack. The result page (`/result/:id`) and Settings sit above the shell, so they open the same way from anywhere.
- **Layout:** tabs on a phone. From 840 px wide there is a side bar with Settings at its bottom, and a list sits next to its page. One design on every system: only behaviour comes from the platform (gestures, menus, shortcuts).
- **Folders:**
  - `lib/app/` holds the shell, routes and layout.
  - `lib/ui/` holds the design system: tokens and theme from the design canvas, controls (`Tappable` is the base of each: tap, keyboard, focus ring, semantics), the app's one dropdown, the dark glass used over the camera, and the icons.
  - `lib/features/<scan|history|create|result|settings>/` holds one folder per part of the app.
  - `lib/data/` holds the database and repositories.
  - `lib/platform/` holds everything that talks to the system. Each service is an interface with a provider, and tests override it with a fake from `test/support/`.
- **Design system:**
  - Light, dark and both Increase Contrast themes. The theme follows the system, and Settings can override it.
  - Fonts are bundled, not downloaded: Sora, Instrument Sans and JetBrains Mono, all under OFL. The first two cover Latin script only, so languages in other scripts use the system font for every style.
  - Glass is the library's (`ScannerTheme`): one grouped blur per frame, and only where the camera or scrolling content moves behind it. Debug builds have a page with every component (Settings → Components).
- **Database:** drift over SQLite, on the web through `sqlite3.wasm` in a worker (OPFS or IndexedDB, whichever the browser has).
  - Rows are ready for sync: a UUID, `createdAt`, `updatedAt` and a deletion mark. Deleting only marks the row, so lists and search hide it and a later sync can carry the deletion.
  - Search is SQLite FTS5 with the trigram tokenizer: any part of 3 characters or more, in any script, ignoring case and accents, over the title, payload, note and tags. Shorter words are matched without the index.
  - The schema of every released version is kept in `drift_schemas/`, and the migration tests open each one. After a schema change: raise `schemaVersion`, run `dart run drift_dev make-migrations`, and write the step.
- **Languages:** English, Russian and Armenian, from `lib/l10n/app_*.arb` (gen-l10n, `app_en.arb` is the template and describes every message). The language follows the system, or the one picked in Settings, and changes at once. The scanner's own texts come from the library's `ScannerLocalizations` and are not repeated here; for a language the library lacks it speaks English. A test checks that every language has every message with the same placeholders.
- **Analysis:** the library's lint rules, plus strict casts, inference and raw types, `unawaited_futures` and `riverpod_lint`.

```sh
flutter analyze
flutter test
flutter test test_screens --update-goldens   # renders the screens into build/screens/ to compare with the canvas
dart run build_runner build                  # after changing the database tables
tool/web_db_assets.sh                        # before running on the web: downloads sqlite3.wasm and drift_worker.js into web/
tool/web_db_check.sh                         # checks the database in Chrome, Firefox and Safari
```

The web database files are not kept in git: `tool/web_db_assets.sh` downloads the versions that `pubspec.lock` names.

The icons in `lib/ui/icons.dart` are generated from the canvas by `progress/zxscanner/canvas/gen_dart_icons.py` (a local folder, not in git).

## App icon

The icon is drawn by `tool/icons.py` from the mark of the design canvas, so every platform gets the same shape. To redraw it after a change, run from this folder (needs Google Chrome and Pillow):

```sh
python3 tool/icons.py
```
