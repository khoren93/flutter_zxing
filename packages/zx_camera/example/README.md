# zx_camera_example

A camera app with `zx_camera`: the preview and its controls, processors on the
frames, the cameras of the device, and an arena that does the same work on
every frame with `zx_camera` and with the `camera` plugin, side by side.

## The work on every frame

The Camera tab picks it, from the row of buttons or from the list behind its
first button:

- Real tasks, with OpenCV in Dart: faces (YuNet), QR codes (WeChat QR), a
  document, objects (NanoDet-Plus, 80 kinds), motion, tracked points, ArUco
  markers, sharpness and a color. What each finds is drawn over the preview.
- Pixel work in C: mean brightness, Sobel edges, box blur, conversion to RGBA,
  and Canny in OpenCV.

On `zx_camera` the work runs in a processor in a background isolate, on the
frame where it is. On `camera` the frame arrives in the main isolate and is
copied first. The code of the work is the same on both.

## Networks

Faces, codes and objects need networks, which are not kept in git. From the
repository's root:

```sh
make camera-models
```

It downloads them to `assets/models/` and checks them; their sources and
licenses are in [`assets/models/README.md`](assets/models/README.md).

## Diagnostics

The Results tab runs the tests, real tasks, pixel work or both, on both
plugins, and keeps the report. `make perf DEVICE=<id>` in `packages/zx_camera`
runs them in a profile build; `SET=real` or `SET=all` picks the tests.
