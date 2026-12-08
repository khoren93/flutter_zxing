# Results on the screen

Frames come as the sensor delivers them: usually landscape, never mirrored. A
`ZxFrameGeometry` goes with every frame and everything made of one (cropped,
scaled, turned upright) and can be sent between isolates with the results. The
preview's layout turns a place in a frame into a place on the screen:

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => StreamBuilder(
    stream: task.results,
    builder: (context, snapshot) => Stack(
      children: [
        for (final found in snapshot.data ?? const <Detection>[])
          Positioned.fromRect(
            rect: layout.frameRectToView(found.geometry, found.box),
            child: const Marker(),
          ),
      ],
    ),
  ),
);
```

And back: `layout.viewRectToPicture(window)` is the part of the picture behind
a window on the screen, to crop frames to. Outside of the widgets, where a
stream of images or a processor needs it, `onLayout` of the preview tells the
layout whenever it changes.
