# ZXScanner privacy policy

Last updated: 18 December 2026

ZXScanner is a free, open-source barcode and QR code scanner and generator. It runs on iPhone, iPad, Android, macOS, Windows, Linux and in web browsers. Its source code is public at <https://github.com/khoren93/flutter_zxing/tree/main/zxscanner>, so anyone can check what this policy says.

In short:

- ZXScanner has no servers. The developer receives nothing you scan, make or keep.
- There are no accounts, no ads, no analytics, no crash reporting and no tracking.
- Your codes stay on your device. They leave it only when you turn on an online feature or sync, or when you export or share them yourself.
- Every online feature is off until you turn it on.

## What stays on your device

ZXScanner keeps these in its own database on your device (in a web browser, in the browser's storage for the site):

- **History:** the codes you scan and make, with their format, kind, title, the time, and what you add yourself: notes, folders, tags and favourites.
- **Pictures of the codes:** a scanned code keeps a picture of the code alone, so History shows exactly what was scanned: the dots of a QR or Data Matrix code as read, or the code cut out of the camera image, never what was around it. Settings › Privacy and lock › Pictures of the codes turns this off and deletes them.
- **My codes** and your saved code styles, including any logo picture you add to a style.
- **Check-in lists and check-ins**, when you use the Check-in mode.
- **Settings**, such as the theme, the language and which codes to read. Settings never leave the device, not even with sync.
- **Answers from online features** (see below): what a service said about a product, book or vehicle number. An answer is reused for 30 days before the number is asked again; Clear History deletes it.
- **A random device id**, made by the app the first time it needs one. It is used to tell your devices apart in check-ins and sync. It is not taken from your hardware and identifies nothing outside the app.

The camera image is used only to find codes, on the device. ZXScanner does not record or keep camera pictures, beyond the picture of a code itself described above, and it does not keep the photos, files, PDFs or screen areas you read codes from. A PDF password you type is used once and not kept.

### How long History keeps codes

By default History keeps codes until you delete them. In Settings › Privacy and lock › Keep codes you can choose 1 week, 1 month, 3 months or 1 year instead; older codes are then deleted when you change the setting and at each launch, except favourites and codes in My codes. While sync is on, History keeps codes until you delete them, and this setting is not used.

### The place of a scan

Settings › Privacy and lock › Save the place is off by default. ZXScanner asks for your location only when you turn it on, and only while the app is in use, never in the background. While it is on, each code you scan with the camera keeps the latitude and longitude of where you scanned it, from your system's location service (Core Location, Google Play services on Android, Windows, GeoClue on Linux, or the browser). The place stays in History on your device and leaves it only with History (sync, backups and exports you choose); the developer never receives it. Turning the setting off stops saving places; places already saved stay with their codes until you delete them.

### The History lock

You can lock History with Face ID, Touch ID, a fingerprint, Windows Hello or your device's passcode. The check is done by your device's system: ZXScanner only learns whether it succeeded and never sees your face, fingerprint or passcode. While History is locked, its codes are left out of widgets, Spotlight and the menu bar or tray.

### Widgets, shortcuts and search on the device

- **Widgets (iOS and Android):** the app gives the widgets the titles, kinds and pictures of the first of My codes and, on Android, of your latest History entries. Android widgets get no code contents, only titles and drawn codes. This data is kept in the app's own storage on the device for the widgets to read.
- **Spotlight (iOS):** the newest 1,000 entries of History are added to the device's own search index, with their title, kind, format, tags, folder and contents, except for Wi-Fi networks, one-time passwords, eSIMs, crypto addresses, driver's licences and binary data. Nothing is indexed while History is locked, and deleted codes leave the index.
- **Menu bar and tray (computers):** they show your last three codes, unless History is locked.

## What leaves your device, and when

### Online features (all off by default)

Each feature is listed in Settings › Online features. With a feature off, the result page shows a button that tells you what will be sent and asks before turning it on. ZXScanner sends only what is listed here, directly from your device to the service, over HTTPS. Like any internet connection, the service also sees your IP address. Requests carry the User-Agent `ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)`, which names the app, not you.

| Feature | Sent | To | When |
|---|---|---|---|
| Check with Safe Browsing | The full address of a link | Google Safe Browsing ([Google privacy policy](https://policies.google.com/privacy)) | When ZXScanner shows the result of a link, while the feature is on |
| See where short links lead | A request for the headers of the link's address, then of each address it redirects to (up to 8) | The site of the link and the sites it redirects to; their own privacy policies apply | When ZXScanner shows the result of a link, while the feature is on |
| Products | The product barcode number (EAN, UPC) | Open Food Facts ([privacy policy](https://world.openfoodfacts.org/privacy)), then, if it does not know the product, Open Beauty Facts ([privacy policy](https://world.openbeautyfacts.org/privacy)) | When ZXScanner shows the result of a product barcode, while the feature is on |
| Books | The ISBN | Open Library, run by the Internet Archive ([terms and privacy](https://archive.org/about/terms)), then, if it does not know the book, Google Books ([Google privacy policy](https://policies.google.com/privacy)) | When ZXScanner shows the result of an ISBN, while the feature is on |
| Vehicles | The vehicle identification number (VIN) | NHTSA vPIC, the US National Highway Traffic Safety Administration ([privacy policy](https://www.nhtsa.gov/about-nhtsa/privacy-policy)) | When ZXScanner shows the result of a VIN, while the feature is on |
| Font for PDFs | Nothing about you or your codes: a request for the font's description, then for the font file | khoren.dev, the site of ZXScanner's library, hosted on GitHub Pages ([GitHub privacy statement](https://docs.github.com/site-policy/privacy-policies/github-general-privacy-statement)) | Once, when you agree to download it while making a PDF with Cyrillic or Armenian letters, or tap Download in Settings › Online features; it is kept on the device until you delete it there |

The short-link check asks only for headers: it does not load the page, and it sends no cookies.

### Sync (off by default)

Sync keeps History on your devices through cloud storage of your own. It does not pass through any server of ZXScanner's.

- **Google Drive:** ZXScanner asks Google only for access to its own hidden app folder in your Drive (the `drive.appdata` permission). It cannot see your other files. Google tells the app the address of the account you sign in with, which is shown on the Sync page and kept on the device. On macOS, Windows and Linux the sign-in token is kept in the system's secure store (the Keychain, Windows data protection, the Secret Service keyring), never in the app's database or its exports. ZXScanner's use and transfer of information received from Google APIs adheres to the [Google API Services User Data Policy](https://developers.google.com/terms/api-services-user-data-policy), including the Limited Use requirements. [Google privacy policy](https://policies.google.com/privacy).
- **iCloud** (iPhone, iPad and Mac, where offered): the data goes to ZXScanner's own space in your iCloud. [Apple privacy policy](https://www.apple.com/legal/privacy/).

What is synced: your codes with their contents, notes, folders, tags, favourites, places and pictures (if any), My codes, code styles (with their logos) and check-ins. Each sync file is named with the device's random id and its kind of system (such as `ios` or `web`), so the Sync page can list your devices. The files are not encrypted by ZXScanner beyond what Google and Apple apply to your storage. Settings are not synced.

Turning sync off stops it. Signing out of Google also revokes ZXScanner's access to your Drive.

### What you send yourself

- **Export and share:** CSV, Excel, JSON, backups, PDFs and pictures of codes are made on the device. They go only where you choose: a folder, the share sheet, an e-mail or another app.
- **Links and actions:** opening a link, dialling a number, adding a contact or an event, joining a Wi-Fi network or opening a map hands the data to the browser, app or system screen you choose. Map links open Apple Maps, Google Maps or OpenStreetMap; a web search opens DuckDuckGo.
- **Scanning for another app (Android):** when another app asks ZXScanner to scan, the code is returned to that app. It is kept in History only if that app asks for it.
- **Copy:** a code is copied to the clipboard when you tap Copy, or after each scan if you turn on Copy each code.

### The web version

If you use ZXScanner in a web browser, your browser downloads the app's files from the website that serves it, which sees an ordinary web request, as with any website. After that the app runs in your browser and works offline; it sends nothing more unless you turn on an online feature or sync.

### Crash reports and analytics

ZXScanner contains no analytics, advertising or crash-reporting code and sends no usage data. The App Store and Google Play may share anonymous crash reports and usage statistics with developers if you allowed that in your device's settings; that is under Apple's and Google's policies and your control.

## Permissions

ZXScanner asks for a permission only when you use the feature that needs it. You can refuse or withdraw any of them in your system's settings; the rest of the app keeps working.

| Permission | Why |
|---|---|
| Camera | To read codes. Pictures are not kept or sent. Without it you can still read codes from photos, files and the clipboard. |
| Photos (iOS: read) | To read codes in the photos you pick. Where the system's photo picker is used, the app sees only the photos you pick. |
| Photos (iOS: add only) | To save a code you made to your photos, when you ask. |
| Contacts and Calendars (iOS) | To add a scanned contact or event, when you tap Add. |
| Face ID, fingerprint, Windows Hello | The History lock, when you turn it on. |
| Location (while in use) | Only for Save the place, when you turn it on: the place of each scan, kept in History. |
| Wi-Fi state (Android) | To join a Wi-Fi network from its code, when you tap Join. |
| Internet | The online features and sync, when you turn them on. |

On Android, the app removes the microphone permission the camera library declares; ZXScanner never records sound.

## Children

ZXScanner is not directed at children and collects no personal information from anyone, children included. It has no accounts, ads, chat or purchases.

## Deleting your data

- **One code or many:** delete them in History. They go from History, search, widgets and Spotlight at once.
- **Everything in History:** Settings › Privacy and lock › Clear History.

  A deleted code leaves behind a mark with no content, only its id and the time it was deleted, so that sync can carry the deletion to your other devices. Clear History and the end of the time History keeps codes empty the codes at once; a code deleted on its own keeps its content for a day, so that Undo can bring it back, and then loses it.
- **Answers from online features:** Clear History also deletes them.
- **Everything on a device:** uninstall the app. In a web browser, delete the site's data in the browser's settings.
- **Sync data in Google Drive:** on the Google Drive website, open Settings › Manage apps, find ZXScanner and choose Delete hidden app data. You can also remove ZXScanner's access to your account at <https://myaccount.google.com/permissions>.
- **Sync data in iCloud:** on an iPhone or iPad, open Settings › your name › iCloud › Manage Storage (or Manage Account Storage), choose ZXScanner and delete its data. On a Mac, open System Settings › your name › iCloud › Manage.
- **Data held by online services:** ZXScanner has no account with them and cannot delete what they log. See their policies, linked above.

## Changes

If a new version of ZXScanner sends anything not listed here, or changes how data is kept, this policy will be updated before that version is released, and the date at the top will change. Every change is visible in the history of this file in the public repository.

## Contact

ZXScanner is made by Khoren Markosyan, an independent developer, who is responsible for this policy and for the app.

Questions about this policy or about ZXScanner's privacy: open an issue at <https://github.com/khoren93/flutter_zxing/issues>. Please do not post codes or other personal data in an issue, since issues are public.
