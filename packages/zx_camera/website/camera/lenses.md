# Lenses and cameras

## All the lenses of an iPhone, as in its Camera app

On an iPhone with several back lenses, `zx_camera` opens them as one camera,
the virtual device of AVFoundation (`builtInTripleCamera`, or
`builtInDualWideCamera` and `builtInDualCamera` where there are fewer lenses),
as the Camera app does. Zoom goes from the ultra-wide at 0.5× to the
telephoto, and the system changes the lens by itself, by the zoom, the
distance and the light, with no stop in the picture: something too close for
the main lens to focus on moves the picture to the ultra-wide.

`state.device.lensZooms` tells where the lenses change, for buttons such as
0.5×, 1× and 4×:

```dart
ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => Row(
    children: [
      for (final zoom in state.device?.lensZooms ?? const <double>[])
        TextButton(
          onPressed: () => camera.setZoom(zoom),
          child: Text('$zoom×'),
        ),
    ],
  ),
);
```

Zoom is the zoom the user knows from the Camera app: 1 is the main lens's
whole view, and `minZoom` is less than 1 with an ultra-wide lens.

::: tip The camera plugin
The `camera` plugin lists each lens as a camera of its own: its zoom stays
within one lens, and another lens is another camera, opened anew, with a stop
in the picture.
:::

On Android the lenses are one camera where the device tells so. Where a
platform does not tell where its lenses change, `lensZooms` is just 1.

## The cameras of the device

`ZxCamera.devices()` lists the cameras, `ZxCamera.deviceChanges` tells when one
is connected or disconnected, and `ZxCameraSelector.device(id)` opens a
particular one.

```dart
Future<void> useLast(ZxCamera camera) async {
  final cameras = await ZxCamera.devices();
  for (final device in cameras) {
    debugPrint('${device.name}: ${device.facing}, ${device.modes.length} modes');
  }
  await camera.configure(
    ZxCameraConfig(selector: ZxCameraSelector.device(cameras.last.id)),
  );
}
```

A device has its `facing` (`back`, `front` or `external`), its `modes` (sizes
and frame rates), and what it can do. A camera on a cable that is unplugged is
`interrupted` with `disconnected`, and goes on by itself when it is plugged in
again.
