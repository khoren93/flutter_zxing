# What the camera does

`ZxCamera` is a `ValueListenable<ZxCameraState>`: status, the device that is
open and what it can do, the size of the frames, zoom, torch, exposure, and why
the camera does not run if it does not.

```dart
ValueListenableBuilder(
  valueListenable: camera,
  builder: (context, state, _) => switch (state.status) {
    ZxCameraStatus.closed || ZxCameraStatus.opening => const SizedBox.shrink(),
    ZxCameraStatus.running => Text('${state.zoom}×'),
    ZxCameraStatus.paused => const Text('Paused'),
    ZxCameraStatus.interrupted => Text(switch (state.interruption) {
      ZxCameraInterruption.inUse => 'Another app uses the camera',
      ZxCameraInterruption.disconnected => 'Connect the camera again',
      _ => 'The camera will be back',
    }),
    ZxCameraStatus.failed => switch (state.error?.code) {
      ZxCameraErrorCode.permissionDenied => const TextButton(
        onPressed: ZxCamera.openSettings,
        child: Text('Allow the camera in the settings'),
      ),
      _ => TextButton(
        onPressed: () => camera.open().ignore(),
        child: const Text('Try again'),
      ),
    },
  },
);
```

## What the app asks for, and what the system allows

The status follows from two things: what the app asked for (`open`, `pause`,
`resume`, `close`) and what the system allows. Whatever the system does in
between, the camera comes back to what the app asked for last:

- after the background, a call, or another app that had the camera;
- after a camera on a cable was unplugged and is plugged in again;
- after `permissionDenied`, once the user allows the camera in the settings
  and returns to the app.

`pause` stops the camera for a while, and `resume` is usually quicker than
`open`; the preview keeps the last frame. `close` releases the camera, and
`dispose` closes it for good and cancels its tasks. A task on
the frames belongs to the `ZxCamera`, not to the opened camera: it keeps
running when the camera is closed and opened again or exchanged for another
one.

## Permission

`open` asks for the camera itself. To ask before, or to tell the user why,
`ZxCamera.checkPermission` and `ZxCamera.requestPermission` say `granted`,
`denied` (not yet: asking shows the system's dialog) or `blocked` (the system
does not ask again: only the settings change that), and
`ZxCamera.openSettings` opens the app's settings where the platform has them.

```dart
Future<void> start(ZxCamera camera) async {
  final permission = await ZxCamera.requestPermission();
  if (permission == ZxCameraPermission.blocked) {
    await ZxCamera.openSettings();
    return;
  }
  await camera.open();
}
```

Android, and Linux in a Flatpak, tell that the user blocked the camera only
after `requestPermission`, not on `checkPermission`.
