# ZXScanner

A free barcode and QR code scanner and generator for iOS, iPadOS, Android, macOS, Windows, Linux and the web. No ads, no account, no tracking, offline by default. Built on [flutter_zxing](https://pub.dev/packages/flutter_zxing) from pub.dev.

Version 2.0 is being rebuilt from scratch.

## Privacy

ZXScanner has no servers, accounts, ads, analytics or crash reporting. History stays on the device; it leaves only through sync to the user's own Google Drive or iCloud, or an export the user makes. The online features (Safe Browsing, short links, product, book and vehicle facts) are off until turned on, and each sends only the link or number it looks up. A font for Cyrillic and Armenian in PDFs is downloaded from the library's site only when the user agrees. The full policy, with every service and permission, is in [PRIVACY_POLICY.md](PRIVACY_POLICY.md); the About page links to it. A change that sends anything new must update the policy first.

The store listings (name, subtitle, descriptions, keywords, release notes) are in `store/<language>/`; `tool/check_store_texts.py` checks their length limits and runs in `make check`.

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
  - Settings live in the `settings` table of the same database, one JSON value a key. They stay on the device (not synced) and are read once before the first frame, so the theme, the language and onboarding are right from the start. Each setting is a `StoredNotifier` (`lib/data/settings.dart`).
  - The schema of every released version is kept in `drift_schemas/`, and the migration tests open each one. After a schema change: raise `schemaVersion`, run `make migrations`, and write the step.
- **Languages:** English, Russian and Armenian, from `lib/l10n/app_*.arb` (gen-l10n, `app_en.arb` is the template and describes every message). The language follows the system, or the one picked in Settings, and changes at once. The scanner's own texts come from the library's `ScannerLocalizations` and are not repeated here; for a language the library lacks it speaks English. A test checks that every language has every message with the same placeholders.
- **Analysis:** the library's lint rules, plus strict casts, inference and raw types, `unawaited_futures` and `riverpod_lint`.

The app has no CI: run the checks here before a commit. From this folder (or `make zxscanner-<target>` from the root of the repository):

```sh
make check         # the store texts, the locked packages, format, generated code up to date, analysis, tests
make screens       # renders the screens into build/screens/ to compare with the canvas
make generate      # after changing lib/l10n/*.arb or the database tables
make migrations    # after raising schemaVersion
make web-db        # downloads sqlite3.wasm and drift_worker.js into web/ (run-web and build-web do it)
make web-check     # checks the database in Chrome, Firefox and Safari
make run DEVICE=<id>
make build-<android|ios|macos|web|windows|linux>
make icons         # redraws the app icon on every platform
make msix          # the Windows package, on Windows
make flatpak       # the Flatpak, on Linux
make snap          # the Snap, on Linux
```

The web database files are not kept in git: `make web-db` downloads the versions that `pubspec.lock` names.

On the web the app is a PWA. `make build-web` serves CanvasKit from the build instead of Google's CDN and writes `build/web/sw.js` from `tool/sw.js` with the list of the build's files (`tool/web_sw.py`). The worker caches them on the first visit, so the app starts without a network. It also receives pictures, PDFs and text shared to the installed app: the manifest's `share_target` posts them to the worker, which keeps them until `/scan/shared` reads them like any import. `make web-pwa-check` checks both in headless Chrome.

The line icons of the interface are SVG path data in `lib/ui/icons.dart`, drawn by the library's `ScannerIcon`. To add one, copy its path data there; `ScannerIconData` reads `M`, `L`, `H`, `V`, `A`, `C`, `Q` and `Z`, so write `S` and `T` as `C` and `Q`, and circles and rectangles as paths.

## Actions through the system

What a result does goes through `SystemActions` (`lib/platform/system_actions.dart`) and the channel `zxscanner/system` to the app's own code in each runner: Kotlin in `android/app`, Swift in `ios/Runner/AppDelegate.swift` and `macos/Runner/MainFlutterWindow.swift`, C++ in `windows/runner/system_channel.cpp`. No plugin is added for it.

- **Links** open in the app they belong to, else in a browser tab inside the app on phones (Safari View Controller, Custom Tabs) and in the browser elsewhere. Phone, SMS, e-mail, maps, wallets, `upi://` and `otpauth://` open their apps; where none takes the link, what it holds is copied instead.
- **Contacts and events** open in the system's new-contact and new-event screens on phones, for a last look before saving. Computers get a `.vcf` or `.ics` file opened with its default app; browsers download it.
- **Wi-Fi** is joined on Android (the system's "Save network" dialog from Android 11, a suggestion on Android 10, added at once before), Windows (WLAN API), Linux (NetworkManager's `nmcli`) and iOS once the Apple team has the Hotspot Configuration capability: set `ZXS_HOTSPOT_CONFIGURATION = YES` in `ios/Flutter/Hotspot.xcconfig` (see [Apple capabilities](#apple-capabilities)). macOS and browsers show the password to copy.
- **eSIM** opens Apple's eSIM setup on iPhones with iOS 17.4 or later; Android opens its eSIM settings with the code copied. Elsewhere the code is shown to copy.
- **Made codes:** the photo library on phones (Android 9 and older through the share sheet), the system's print dialog on phones and Macs, the PDF opened in its default app on Windows and Linux and in a new tab in browsers. The screen is at full brightness on phones while My codes is open.

## Links from outside

Every way into the app from outside opens a link of one scheme, `zxscanner://`: widgets, Shortcuts and Spotlight on iOS, launcher shortcuts and the Quick Settings tile on Android, other apps and the browser. `lib/app/entry_links.dart` maps each link to a route; a link it does not know, or with an id that cannot be one, opens Scan.

| Link | Opens |
|---|---|
| `zxscanner://scan` | Scan |
| `zxscanner://scan/photo`, `/files`, `/paste`, `/area` | Scan, then the photo picker, the file picker, the clipboard or a screen area |
| `zxscanner://scan/webcam` | the webcam |
| `zxscanner://shared` | reads the pictures and PDFs shared to the app, if any |
| `zxscanner://history?q=<words>` | History, searching for the words (`q` is optional) |
| `zxscanner://history/folders` | the folders of History |
| `zxscanner://create`, `zxscanner://mine` | Create, with My codes |
| `zxscanner://create/kinds` | every kind of code |
| `zxscanner://create/<kind>?service=<service>` | the form of a kind, such as `wifi` or `wifi-dpp` (`service` for a link) |
| `zxscanner://mine/<id>` | one of My codes, full screen |
| `zxscanner://result/<id>`, `zxscanner://result/<id>/details` | a code of History, or its details |
| `zxscanner://batch/<folderId>` | a saved batch |
| `zxscanner://settings`, `zxscanner://settings/<formats\|online\|privacy\|about>` | Settings, or one of its pages |

A page from a link opens over its section, so Back leads there. Before onboarding is done, a link opens onboarding.

How each system hands the link over:

- **Android, iOS:** the scheme is registered in `AndroidManifest.xml` and `Info.plist`, and Flutter's deep linking passes the link to the router.
- **macOS:** the scheme is in `Info.plist`; `AppDelegate.swift` keeps the link until the app asks for it over `zxscanner/entry`.
- **Windows, Linux:** the system starts the app with the link as its argument, and `main` reads it. The app runs once: a later launch hands its command line to the running app and exits, and the window comes to the front. On Linux the runner is a unique `GApplication` (`linux/runner/my_application.cc`), so the later launch reaches the first one over D-Bus; on Windows a named mutex finds the first one and `WM_COPYDATA` carries the command line to its window (`windows/runner/single_instance.cpp`). Both send it to Dart over `zxscanner/entry` (`LaterLaunches`, `lib/platform/entry_links.dart`), which opens its link or its files. Another copy of the program on Windows, such as a debug build beside the installed app, runs on its own; on Linux every copy shares the app id. The packages register the scheme (see [Packages](#packages)); a build that is not installed registers it by hand:
  - Windows, in the registry: `HKEY_CURRENT_USER\Software\Classes\zxscanner` with the value `URL Protocol` set to an empty string, and `shell\open\command` set to `"<path>\zxscanner.exe" "%1"`.
  - Linux, with the `.desktop` file of `linux/packaging/` in `~/.local/share/applications/` (its `Exec` set to the path of the bundle's `zxscanner`), then `xdg-mime default com.markosyan.zxscanner.desktop x-scheme-handler/zxscanner`.
- **Web:** the address is the route (`#/history`). The installed app also owns `web+zxscanner://` links through the manifest's `protocol_handlers`, which open `#/open?link=<link>`; `#/open/<link without the scheme>`, such as `#/open/history?q=tea`, works too.

### Pictures and PDFs from other apps

Pictures and PDFs shared to the app, or opened with it, are read on `/scan/shared` like any import. The runner keeps them until that page asks over `zxscanner/system` (`takeShared`, `lib/platform/shared_files.dart`), and opens `zxscanner://shared` to get there.

- **Android:** `MainActivity` takes `ACTION_SEND` and `ACTION_SEND_MULTIPLE` of `image/*` and `application/pdf`, and `ACTION_VIEW` of those types ("Open with"). `SharedFiles.kt` copies each file into the cache when the page asks; the copy is deleted once read.
- **iOS:** the share extension (`ios/ShareExtension`) copies the files into a folder of an App Group and opens `zxscanner://shared`; the app moves them out of it. The group needs the App Groups capability on the App IDs `com.markosyan.zxscanner` and `com.markosyan.zxscanner.ShareExtension` in the Apple team that signs them, with the group `group.com.markosyan.zxscanner`. Then set `ZXS_APP_GROUP = YES` in `ios/Flutter/AppGroup.xcconfig`. Until then the extension is in the share sheet but hands nothing over.
- **macOS:** "Open With" and a drop on the Dock icon reach `AppDelegate.swift`, which keeps the files (they are the user's own and stay). The share extension (`macos/ShareExtension`) does the same as on iOS with the group `<team>.com.markosyan.zxscanner`: set `ZXS_APP_GROUP = YES` in `macos/Runner/Configs/AppGroup.xcconfig` once the app is signed by a team (`DEVELOPMENT_TEAM`). Until then it opens its copies with the app, as "Open With" does.
- **Windows, Linux:** "Open with" starts the app with the files as arguments, and `main` reads them; while the app runs, a later launch hands them over as it does links. File associations come with the packages: pictures (PNG, JPEG, WebP, GIF, BMP) and PDF.

### Shortcuts, widgets and Spotlight (iOS)

Every one of them opens a link of the table above.

- **App Shortcuts** (`ios/Runner/EntryIntents.swift`, `ScanIntent.swift`, `AppShortcuts.swift`): Scan a code, Scan from photos, Read the clipboard, Open History (with words to search for), Create a code (of a kind, or every kind) and Open My codes. They show in Spotlight, Siri and the Shortcuts app without setup, and the Action button offers them. Each intent opens the app and then its link (`EntryOpener.swift`). Their texts in Russian and Armenian are in `ios/Runner/<language>.lproj/Localizable.strings` and `AppShortcuts.strings` (Siri's phrases).
- **Widgets and the control** are the extension `ios/Widgets` (iOS 17 or later; the app itself still runs from iOS 15). Scan: small, medium (with photos, the clipboard, History and Create) and the three Lock Screen sizes. My code: the first of My codes, drawn to be scanned, and its name on the Lock Screen, where codes are never shown. My codes: two of them side by side. The Scan control (iOS 18) goes into Control Center, onto the Lock Screen in place of the torch, or onto the Action button.
- **What the widgets show** comes from the app: `SystemSurfacesHost` (`lib/app/system_surfaces_host.dart`) and its `WidgetFeed` (`lib/app/widget_feed.dart`) give the first four of My codes to `zxscanner/widgets` (`IosHomeWidgets` in `lib/platform/home_widgets.dart`), the first two drawn as PNG by the app's own engine and style, so every format looks as in the app. The runner (`WidgetsChannel.swift`) puts `shelf.json` and the pictures into the App Group folder `Widgets`, which the extension reads (`WidgetShelf.swift`). This needs the App Group: the App Groups capability on `com.markosyan.zxscanner.Widgets` too, and `ZXS_APP_GROUP = YES` (see above). Until then My code and My codes show a way into My codes instead. My codes are not History, so they stay while History has its lock on, as on Android.
- **Spotlight** finds the newest 1,000 entries of History (`lib/app/search_index.dart`, `SpotlightChannel.swift`): their title, kind and format, and what they hold except for Wi‑Fi, one-time passwords, eSIMs, crypto, driver's licenses and binary data. Tags and the folder find them too. A result opens `zxscanner://result/<id>`. History is indexed only while its lock is off; turning the lock on takes everything out, and deleted codes leave the index, also when sync deletes them. There is no switch of its own: the lock is how History is kept private.

### Scanning for another app (Android)

Other apps can use ZXScanner as their scanner, the way they use ZXing's Barcode Scanner: `startActivityForResult` with the action `com.google.zxing.client.android.SCAN`. The first code goes back in `SCAN_RESULT`, with `SCAN_RESULT_FORMAT` (ZXing's names, such as `QR_CODE` or `EAN_13`), `SCAN_RESULT_BYTES` (the payload's bytes), `SCAN_RESULT_ORIENTATION` and `SCAN_RESULT_ERROR_CORRECTION_LEVEL` where the code has them. Back or Close returns `RESULT_CANCELED`. The scanner reads `SCAN_FORMATS` or `SCAN_MODE` (else the kinds chosen in Settings) and shows `PROMPT_MESSAGE`. The code is not kept in History unless the app passes `SAVE_HISTORY` as true. `ScanForCallerActivity.kt` opens the app on `/caller/scan` and talks to it over `zxscanner/caller`.

### Home-screen widgets (Android)

Five widgets, each opening a link of the table above: **Scan bar** (4 × 1: the camera, a photo, the clipboard), **Scan** (2 × 2), **My code** (2 × 2: one of My codes large enough to scan from the screen; long-press › Reconfigure picks which), **My codes** (4 × 2: a list, a tap shows the code full screen) and **Recent** (4 × 3: the last four entries of History with a Scan button).

They are plain `RemoteViews` in `android/app/src/main/kotlin/.../widgets/`, coloured by the wallpaper on Android 12 and later (`values-v31/widget_colors.xml`). Widgets cannot open the database, so while the app runs `SystemSurfacesHost` and its `WidgetFeed` send them a snapshot over `zxscanner/system` (`updateWidgets`, `AndroidHomeWidgets` in `lib/platform/home_widgets.dart`) whenever My codes, History, the lock or the language change: titles, kinds, formats and each code drawn as a PNG in its own style; never payloads. While History has its lock on, the snapshot holds no History, and Recent shows a lock that opens History. My codes are not History and stay. Codes are drawn dark on white in any theme, so they scan.

## The place of a scan

Save the place (Settings › Privacy and lock) is off by default. `SystemLocation` (`lib/platform/location.dart`) reads the place through geolocator: Core Location on iOS and macOS, the fused provider of Google Play services on Android, the browser, Windows location and GeoClue on Linux. The permission is asked only when the user turns the setting on, and only While In Use; a refusal leaves it off and offers the system's settings. A scan never asks: the code goes into History at once and its place follows (a last known position from the last minute, else a fresh one within 3 seconds, else a last known one up to 10 minutes old), or none. A batch gets one place for all its codes. When the permission was withdrawn, the next scan turns the setting off and says so. The result page shows the place and opens it in the system's maps.

- **iOS, macOS:** `NSLocationWhenInUseUsageDescription` (and `NSLocationUsageDescription` on macOS) in `Info.plist`, and the sandbox entitlement `com.apple.security.personal-information.location` in every macOS entitlements file. The Makefile exports `BYPASS_PERMISSION_LOCATION_ALWAYS=1`, which leaves geolocator's request for Always out of its Swift package, so App Store Connect sees no use of Always location; builds and archives made outside `make` need it in their environment too.
- **Android:** `ACCESS_FINE_LOCATION` with `ACCESS_COARSE_LOCATION`: a place should tell the shop or the building, and the system lets the user give the approximate location instead.
- **Windows:** the MSIX capability `location`.
- **Linux:** the Flatpak may talk to GeoClue (`--system-talk-name=org.freedesktop.GeoClue2`). Where GeoClue is missing, the setting says the device cannot tell where it is.

## Menu bar and tray

On computers the app has an item in the menu bar (macOS) or the tray (Windows, Linux): scan an area of the screen, read the clipboard, open the webcam, copy one of the last three codes. The system-wide keys are ⌥⌘S and ⌥⌘V on macOS, Ctrl+Alt+S and Ctrl+Alt+V on Windows and Linux. A notification tells what a scan found; a click opens the code. `DesktopMenu` (`lib/platform/desktop_menu.dart`) talks to the runners over the channel `zxscanner/desktop`: `macos/Runner/MainFlutterWindow.swift`, `windows/runner/desktop_menu.cpp`, `linux/runner/desktop_menu.cc`.

On Linux the tray icon needs AppIndicator when the app is built (`libayatana-appindicator3-dev`, or the older `libappindicator3-dev`); without it the app builds and runs with no tray icon. The keys work only in an X11 session: Wayland lets no app take keys over other apps, and the menu says so. Notifications go over D-Bus to the desktop's notification service.

## Google sign-in on computers

On macOS, Windows and Linux, sync signs in to Google in the browser (loopback redirect with PKCE, `lib/platform/sync/loopback_auth.dart`). Its refresh token is kept in the system's secret store through `flutter_secure_storage` (`SecretStore`, `lib/platform/secret_store.dart`): the login keychain on macOS (the file-based one, which needs no keychain entitlement), data protection (DPAPI) on Windows, the Secret Service (GNOME Keyring, KWallet) on Linux. It is never in the database, so it is in no export or backup of it; a version that kept it in the settings table moves it at launch (`GoogleTokenVault`). When the store cannot be used, such as a Linux session without a keyring, Settings › Sync says so and asks to sign in again. Building on Linux needs `libsecret-1-dev`; the Flatpak talks to `org.freedesktop.secrets`, and the Snap uses the `password-manager-service` plug, which is not connected automatically (`snap connect zxscanner:password-manager-service`).

## Sync through iCloud (iOS, macOS)

History syncs through the user's iCloud on iPhone, iPad and Mac, beside Google Drive. The engine (`lib/data/sync/`) is the same for both places; `ICloudSyncStore` (`lib/platform/sync/icloud_store.dart`) talks over `zxscanner/icloud_sync` to `ios/Runner/ICloudSync.swift`, one file built into the iOS and the macOS app. Its files are in the `Documents` folder of the app's iCloud container, hidden from iCloud Drive (Info.plist has no `NSUbiquitousContainers`). It lists them with `NSMetadataQuery`, starts downloading those not on the device yet, reads and writes them through `NSFileCoordinator` off the main thread, and takes "signed in" from the iCloud account (`ubiquityIdentityToken`) and the container being reachable.

The container is `iCloud.com.markosyan.zxscanner`. It is off until the Apple team has it, and Settings › Sync then says "Not set up in this build". To turn it on:

1. In the Apple Developer account of the team that signs the app, create the iCloud container `iCloud.com.markosyan.zxscanner`, and on the App ID `com.markosyan.zxscanner` turn on iCloud with iCloud Documents (CloudKit is not used) and assign that container to it. Xcode's automatic signing then makes profiles with it.
2. iOS: set `ZXS_ICLOUD = YES` in `ios/Flutter/ICloud.xcconfig`.
3. macOS: the app must be signed by the same team: set `DEVELOPMENT_TEAM` of the Runner target and an Apple Development signing identity (a build signed to run locally cannot carry iCloud entitlements). Then set `ZXS_ICLOUD = YES` in `macos/Runner/Configs/ICloud.xcconfig`.

The switch signs the app with `com.apple.developer.icloud-container-identifiers`, `com.apple.developer.icloud-services` (CloudDocuments) and `com.apple.developer.ubiquity-container-identifiers`, and puts the container into Info.plist (`ZXSICloudContainer`), where the Dart side reads it at launch.

## Apple capabilities

Capabilities the Apple team must first turn on are build switches, off by default, so the app builds and signs without them. Each switch picks the entitlements file and tells the app through Info.plist:

| Switch | File | Needs | Off |
|---|---|---|---|
| `ZXS_HOTSPOT_CONFIGURATION` (iOS) | `ios/Flutter/Hotspot.xcconfig` | Hotspot Configuration | Wi-Fi codes show the password to copy |
| `ZXS_APP_GROUP` | `ios/Flutter/AppGroup.xcconfig`, `macos/Runner/Configs/AppGroup.xcconfig` | App Groups | see [Pictures and PDFs from other apps](#pictures-and-pdfs-from-other-apps) |
| `ZXS_ICLOUD` | `ios/Flutter/ICloud.xcconfig`, `macos/Runner/Configs/ICloud.xcconfig` | iCloud Documents and the container | iCloud sync is not set up |

On iOS, `ios/Flutter/Entitlements.xcconfig` picks the Runner's file by the three switches: none with all off, else `ios/Runner/Runner<Hotspot><AppGroup><ICloud>.entitlements` with the parts of the switches that are on, except that Hotspot alone is `Runner.entitlements`:

| Hotspot | App Group | iCloud | Entitlements |
|---|---|---|---|
| no | no | no | none |
| yes | no | no | `Runner.entitlements` |
| no | yes | no | `RunnerAppGroup.entitlements` |
| yes | yes | no | `RunnerHotspotAppGroup.entitlements` |
| no | no | yes | `RunnerICloud.entitlements` |
| yes | no | yes | `RunnerHotspotICloud.entitlements` |
| no | yes | yes | `RunnerAppGroupICloud.entitlements` |
| yes | yes | yes | `RunnerHotspotAppGroupICloud.entitlements` |

On macOS the Runner's file is `macos/Runner/<DebugProfile|Release><AppGroup><ICloud>.entitlements`, so each configuration has four: `DebugProfile`, `DebugProfileAppGroup`, `DebugProfileICloud`, `DebugProfileAppGroupICloud`, and the same four of `Release`. The extensions carry only the App Group (`ShareExtension.xcconfig`, `Widgets.xcconfig`). The files of a configuration differ only by the switches' entitlements, so a change to the rest goes into each of them.

The privacy manifests are `ios/Runner/PrivacyInfo.xcprivacy`, `ios/ShareExtension/PrivacyInfo.xcprivacy` and `macos/Runner/PrivacyInfo.xcprivacy`: no tracking, no data collected, and file timestamps read with reason `C617.1` (the creation dates in the App Group's shared folder, `SharedInbox.swift`, and the change dates of the sync files in the app's iCloud container). The widget extension uses no API that needs a reason. Flutter and each plugin bring their own manifests. Code that starts using another such API (user defaults, file timestamps, system boot time, disk space, active keyboards) adds it with its reason to the manifest of each target it is built into.

## App icon

The icon is drawn by `tool/icons.py` from the mark of the design canvas, so every platform gets the same shape. To redraw it after a change, run `make icons` from this folder (needs Google Chrome and Pillow). It writes, and git keeps:

- the asset catalogs of iOS and macOS, Android's launcher icons, the web icons and the Windows `.ico`;
- `ios/Runner/AppIcon.icon` and `macos/Runner/AppIcon.icon` for Icon Composer (Xcode 26 or later): the ground as the fill, the brackets and the Z as layers that iOS 26 and macOS 26 render in glass, with their dark and tinted looks. Xcode makes every size from it, also for older systems; the `AppIcon.appiconset` catalogs stay for older Xcode, which ignores the `.icon`;
- `windows/packaging/msix_logo.png`, from which the msix package makes the tiles and icons of the MSIX;
- `linux/packaging/icons/hicolor/`: PNGs from 16 to 512 px, a scalable SVG and a symbolic one (filled outlines, as GTK recolours fills).

## Packages

Each package builds the app for its system, so it is made there.

- **Windows (MSIX):** `make msix` on Windows runs `dart run msix:create` with `msix_config` of `pubspec.yaml`: the Start menu tiles, the `zxscanner://` scheme, "Open with" for pictures and PDFs, and the capabilities `internetClient`, `webcam` and `location`. Without a certificate it signs with a test one, which it offers to install. `make msix ARGS=--store` makes the package for the Microsoft Store, which signs it; `identity_name`, `publisher` and `publisher_display_name` must then be those Partner Center gives the app.
- **Linux:** `linux/packaging/` holds the desktop file (the scheme, the pictures and PDFs, and actions for a screen area, the clipboard, the webcam and History), the AppStream data, the Flatpak manifest and `snapcraft.yaml`. `make flatpak` and `make snap` on Linux (`tool/linux_packages.sh`) build the release bundle and package it:
  - **Flatpak:** needs `flatpak-builder` and the Flathub remote; it fetches Flathub's `shared-modules` for AppIndicator once, and writes `build/flatpak/zxscanner.flatpak`. The camera comes through the desktop's camera portal, so the bundle has to be built with the headers of PipeWire (`libpipewire-0.3-dev`). The sandbox has no `nmcli` and no screenshot tools: there Wi-Fi codes show their password to copy, and a screen area cannot be scanned.
  - **Snap:** needs `snapcraft`; build it on Ubuntu 24.04, the base of the snap. Its version comes from the newest release of the AppStream data. It writes `build/snap/zxscanner_<version>_<arch>.snap`.
