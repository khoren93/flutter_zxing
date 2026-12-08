# Measurements

## Pixel work

The example app measures both plugins on the same phone, one after the other,
doing the same work on every frame at 1080p and 30 frames a second. `zx_camera` ·
`camera` 0.12.2, profile builds, medians of 3 passes:

### Pixel 4a, Android 13

| On every frame | CPU, % of a core | Frames done a second | Memory added, MB |
|---|---|---|---|
| Nothing: preview only | 41 · 44 | — | 17 · 3 |
| Frames delivered, no work | 54 · 219 | 30 · 30 | 10 · 167 |
| Mean brightness | 56 · 225 | 30 · 29 | 10 · 147 |
| Sobel edges | 75 · 203 | 30 · 27 | 10 · 114 |
| Box blur | 70 · 210 | 30 · 28 | 10 · 145 |
| Conversion to RGBA | 111 · 181 | 30 · 20 | 16 · 101 |
| OpenCV Canny | 127 · 216 | 30 · 22 | 21 · 143 |

### iPhone 17 Pro Max, iOS 27

| On every frame | CPU, % of a core | Energy of the app, mW | Frames done a second |
|---|---|---|---|
| Nothing: preview only | 39 · 40 | 24 · 25 | — |
| Frames delivered, no work | 40 · 92 | 26 · 110 | 30 · 30 |
| Mean brightness | 41 · 90 | 28 · 106 | 30 · 30 |
| Sobel edges | 47 · 99 | 46 · 128 | 30 · 30 |
| Box blur | 43 · 94 | 34 · 125 | 30 · 30 |
| Conversion to RGBA | 65 · 68 | 85 · 465 | 30 · 30 |
| OpenCV Canny | 66 · 98 | 64 · 241 | 30 · 30 |

## Real tasks

The same with real tasks: the example's own code in OpenCV through `dartcv4`,
not part of the package. Medians of 2 passes, each test begun on a cool phone.

### Pixel 4a, Android 13

| On every frame | CPU, % of a core | Frames done a second | Memory added, MB |
|---|---|---|---|
| Faces, YuNet | 228 · 221 | 21 · 14 | 30 · 112 |
| QR codes, WeChat QR | 211 · 210 | 23 · 15 | 0 · 106 |
| A document's outline | 64 · 228 | 30 · 29 | 10 · 144 |
| Objects, NanoDet-Plus | 202 · 189 | 5 · 6 | 9 · 56 |
| Motion | 64 · 222 | 30 · 30 | 12 · 169 |
| Tracked points | 76 · 229 | 30 · 29 | 2 · 115 |
| ArUco markers | 131 · 218 | 30 · 25 | 13 · 115 |
| Sharpness | 57 · 221 | 30 · 29 | 7 · 138 |
| A color | 59 · 222 | 30 · 30 | 9 · 131 |

### iPhone 17 Pro Max, iOS 27

| On every frame | CPU, % of a core | Energy of the app, mW | Frames done a second |
|---|---|---|---|
| Faces, YuNet | 95 · 89 | 357 · 1697 | 30 · 30 |
| QR codes, WeChat QR | 95 · 76 | 174 · 1276 | 30 · 30 |
| A document's outline | 51 · 99 | 47 · 793 | 30 · 30 |
| Objects, NanoDet-Plus | 142 · 180 | 3046 · 2534 | 30 · 30 |
| Motion | 45 · 98 | 40 · 149 | 30 · 30 |
| Tracked points | 52 · 100 | 48 · 184 | 30 · 30 |
| ArUco markers | 68 · 95 | 79 · 284 | 30 · 30 |
| Sharpness | 44 · 96 | 34 · 165 | 30 · 30 |
| A color | 42 · 95 | 32 · 129 | 30 · 30 |

Where a frame's work takes longer than a frame, as faces, codes and objects do
on the Pixel, the processor is busy on both sides, and the frames column tells
how many frames the work got through.

## How it was measured

- The work is the same C function on both sides, and OpenCV through `dartcv4`.
  With `zx_camera` it runs in a native processor on the frame where it is
  (OpenCV: in a Dart processor in a background isolate). With `camera` the frame
  arrives in the main isolate as Dart bytes, is copied to native memory, which
  the function needs, and the function is called there. The example times that
  copy: 0.6 to 1.2 ms a frame on the Pixel.
- CPU is the processor time of the whole app over 25 seconds, after 5 seconds of
  warm-up, in percent of one core. Energy is what iOS itself counts for the app;
  Android has no such counter. Memory is how much the app holds during a run
  over what it held before the camera was opened. Diagnostics now let the
  phone cool down for up to 3 minutes before each test, as in the real tasks:
  a hot phone lowers its clocks, and its numbers.
- On the iPhone the system runs a lightly loaded thread on its efficiency cores,
  where the same work takes more processor time and far less energy: read the
  energy column there, not the CPU column.
- The numbers are those of these two phones on one day. Measure your own:
  the example app has the same runs behind a button, and `make perf
  DEVICE=<id>` in the repository runs them on a connected device and prints
  the table.

## Size

Size is not in the tables. It was measured apart, on three apps made with
`flutter create --empty` and built for release: an empty one, one with
`zx_camera` and one with `camera`. The arm64 APK grows by 0.73 MB with
`zx_camera` and by 1.04 MB with `camera`; the zipped `Runner.app` of iOS by
0.22 MB and 0.18 MB.
