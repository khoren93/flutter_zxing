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
- **Analysis:** the library's lint rules, plus strict casts, inference and raw types, `unawaited_futures` and `riverpod_lint`.

```sh
flutter analyze
flutter test
flutter test test_screens --update-goldens   # renders the screens into build/screens/ to compare with the canvas
```

The icons in `lib/ui/icons.dart` are generated from the canvas by `progress/zxscanner/canvas/gen_dart_icons.py` (a local folder, not in git).

## App icon

The icon is drawn by `tool/icons.py` from the mark of the design canvas, so every platform gets the same shape. To redraw it after a change, run from this folder (needs Google Chrome and Pillow):

```sh
python3 tool/icons.py
```
