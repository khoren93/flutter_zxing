# Setting up

```yaml
dependencies:
  zx_camera: ^%VERSION%
```

The core of the package is C, compiled by a build hook when the app is built.
It needs Flutter 3.41 or newer, and nothing beyond what Flutter itself needs to
build for the platform, but libjpeg on Linux. No CMake, CocoaPods or Gradle
setup. On the web, the part of it that converts images comes built for
WebAssembly, in the package.

`flutter test` compiles the core for the computer the tests run on, so that
computer needs a C compiler too: Xcode or its command line tools on macOS
(`xcode-select --install`), clang or gcc on Linux, Visual Studio with "Desktop
development with C++" on Windows. Without one, the build says so.

## Android

Nothing. The plugin declares the camera permission. Android 7 (API 24) or
newer.

## iOS

Say why the app wants the camera, in `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>To scan the labels of parcels.</string>
```

## macOS

The same key in `macos/Runner/Info.plist`, and the camera in both
`macos/Runner/*.entitlements`:

```xml
<key>com.apple.security.device.camera</key>
<true/>
```

An iPhone nearby is a camera too (Continuity Camera) when `Info.plist` has

```xml
<key>NSCameraUseContinuityCameraDeviceType</key>
<true/>
```

Without it, macOS still gives the iPhone, as a camera of an older kind, and
logs a warning.

## Windows

Nothing. Where the privacy settings keep the camera from desktop apps, the
camera fails with `permissionDenied`, and `ZxCamera.openSettings` opens that
page.

## Linux

libjpeg to build the app, for cameras that send JPEG:

```sh
sudo apt install libjpeg-dev          # Debian and Ubuntu
sudo dnf install libjpeg-turbo-devel  # Fedora
```

The user needs to be allowed to open the camera's node in `/dev`: the desktop
of most distributions allows the one at the computer, otherwise the user has
to be in the group that owns it, often `video`. Without that,
`checkPermission` says `blocked`, the camera fails with `permissionDenied`,
and `ZxCamera.openSettings` fails with `unsupported`: Linux has no setting
for it.

### PipeWire and Flatpak

With the headers of PipeWire too (`libpipewire-0.3-dev` on Debian and Ubuntu,
`pipewire-devel` on Fedora), the app also reads the cameras that only
libcamera drives, and in a Flatpak the cameras the desktop gives it. The app
does not need PipeWire to run: it uses it where it is there.

A Flatpak app gets the camera from the desktop, which asks the user once, when
the app opens a camera or calls `requestPermission`. Until then
`ZxCamera.devices` lists one camera that stands for all of them, and
`checkPermission` says `denied`. The desktop keeps the answer: after a no,
`requestPermission` says `blocked`, and only the privacy settings of the
desktop allow the camera again.

## Web

Nothing, but a page that browsers give the camera to: one on HTTPS, or on
`localhost` while you develop. Where the user blocked the camera, the
browser's own settings for the site allow it again: `ZxCamera.openSettings`
cannot open them.
