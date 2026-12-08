# What to know

- A processor that holds frames for long takes them from the others: the camera
  has a few buffers. `camera.stats.lost` counts the frames lost that way.
- Android, and Linux in a Flatpak, tell that the user blocked the camera only
  after `ZxCamera.requestPermission`, not on `checkPermission`.
- On a computer the camera keeps running while the app's windows are hidden or
  behind others.
- Linux: the plugin reads cameras through V4L2, which webcams of USB have,
  in frames of YUV, RGB or MJPEG. Cameras that give none of them, such as the
  infrared ones of face login, are not listed. Cameras that only libcamera
  drives, such as those on the camera port of a Raspberry Pi and in some
  laptops, come through PipeWire, where its plugin for libcamera is installed,
  and the app was built with the headers of PipeWire.
- iPad: in Split View and Slide Over the camera runs where iPadOS allows it,
  and is `interrupted` with `multitasking` where it does not.
- Browsers give the frames in their own formats: YUV (`nv12` or `i420`) in
  Chrome, and RGBA or BGRA in some. Read `frame.format`, or `convert`.
- Firefox gives a page that is not cross-origin isolated a clock of about a
  millisecond: the times of `task.stats` are that coarse there.
