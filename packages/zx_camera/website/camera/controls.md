# Controls

```dart
await camera.setZoom(2);
await camera.setTorch(true);
await camera.setExposureOffset(-1); // EV
await camera.focusAt(const Offset(0.5, 0.5)); // of the picture
await camera.focusAt(const Offset(0.5, 0.5), lock: true); // held there
await camera.resetFocus();
```

`state.device` tells what the camera can do: `minZoom` and `maxZoom`, the
`lensZooms` for zoom buttons (0.5, 1 and 4, for example), `hasTorch`,
`canFocus`, `canLockFocus`, `minExposureOffset` and `maxExposureOffset`. Show only the
controls that work: on a computer most cameras have no torch and no zoom.

```dart
ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => Row(
    children: [
      if (state.device?.hasTorch ?? false)
        IconButton(
          onPressed: () => camera.setTorch(!state.torch),
          icon: const Icon(Icons.flashlight_on),
        ),
      if (state.device?.canFocus ?? false)
        TextButton(
          onPressed: () => camera.resetFocus(),
          child: const Text('Auto focus'),
        ),
    ],
  ),
);
```

What was set is in the state: `state.zoom`, `state.torch`,
`state.exposureOffset`. A setting may be given while the camera is paused or
interrupted: it completes at once then, and takes effect when the camera goes
on. Settings last until the camera is closed or is another device. The system
may change one on its own: it turns the torch off when the device gets hot.

A control the device cannot do at all throws a `ZxCameraException` with
`unsupported`, and one on a closed camera with `notOpen`.

## Tap to focus

Tap to focus takes one line, because the preview knows where the picture is:

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => GestureDetector(
    onTapDown: (tap) => camera.focusAt(layout.toPicture(tap.localPosition)),
  ),
);
```

`focusAt` takes a place in the picture, in fractions of it: (0, 0) is its top
left corner as the user sees it. It focuses and exposes for that place, as far
as the device can, until `resetFocus`, or until the scene changes or a few
seconds have passed, as the platform does it.

## Lock focus and exposure

With `lock: true`, focus and exposure are found for the place and then held
there, whatever the scene does, until `resetFocus` or the next `focusAt`: for a
long press, or for codes that are always at the same distance. A long press
fits it:

```dart
ZxCameraPreview(
  camera,
  overlayBuilder: (context, layout) => GestureDetector(
    onTapDown: (tap) => camera.focusAt(layout.toPicture(tap.localPosition)),
    onLongPressStart: (press) => camera.focusAt(
      layout.toPicture(press.localPosition),
      lock: true,
    ),
  ),
);
```

`state.focusLocked` tells whether it is held, for a sign on the screen. The
lock is given again after an interruption and the background, and ends when
the camera is closed or is another device. On iPhones, where the camera goes
over to another lens on its own, they are found and locked again with that
lens. `device.canLockFocus` tells whether
the device can: Android and iPhones, Macs with a camera that focuses on a
point, and Chrome, which holds focus and, where the camera can, exposure.
