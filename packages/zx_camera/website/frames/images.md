# Images as copies

For when simple is enough: a stream of images that are yours to keep.

```dart
camera
    .images(format: ZxPixelFormat.rgba, width: 320, upright: true, maxRate: 5)
    .listen((image) => debugPrint('${image.width}×${image.height}'));
// image.bytes are yours to keep
```

Converted, cropped and scaled in native code before anything is copied to Dart.
A full HD color image is 8 MB: ask for what you need. No image is made while
the subscription is paused, so `await for` with a body that waits gets the
newest frame each time it comes back.
