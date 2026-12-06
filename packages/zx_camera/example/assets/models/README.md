The networks of the real tasks of the comparison. From the root of the
repository, `make camera-models` downloads them here, checking their SHA-256:

| File | Task | From | License |
|---|---|---|---|
| `face_detection_yunet_2023mar.onnx` | Faces | [OpenCV Zoo, YuNet](https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet) | MIT |
| `object_detection_nanodet_2022nov.onnx` | Objects | [OpenCV Zoo, NanoDet-Plus](https://github.com/opencv/opencv_zoo/tree/main/models/object_detection_nanodet) | Apache 2.0 |
| `detect.prototxt`, `detect.caffemodel`, `sr.prototxt`, `sr.caffemodel` | QR codes | [WeChatCV](https://github.com/WeChatCV/opencv_3rdparty/tree/wechat_qrcode) | Apache 2.0 |

Build the app again after downloading them.
