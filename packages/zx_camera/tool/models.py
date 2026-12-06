#!/usr/bin/env python3
"""Downloads the networks of the example's real tasks into
example/assets/models/, checking their SHA-256. Files already there and
sound are kept.

    tool/models.py
"""
import hashlib
import os
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'example', 'assets', 'models')
ZOO = 'https://media.githubusercontent.com/media/opencv/opencv_zoo/main/models'
WECHAT = 'https://raw.githubusercontent.com/WeChatCV/opencv_3rdparty/wechat_qrcode'
MODELS = [
    (f'{ZOO}/face_detection_yunet/face_detection_yunet_2023mar.onnx',
     '8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4'),
    (f'{ZOO}/object_detection_nanodet/object_detection_nanodet_2022nov.onnx',
     '4b82da9944b88577175ee23a459dce2e26e6e4be573def65b1055dc2d9720186'),
    (f'{WECHAT}/detect.prototxt',
     'e8acfc395caf443a47f15686a9b9207b36cb8f7e6ceb8fbaf6466665e68a9466'),
    (f'{WECHAT}/detect.caffemodel',
     'cc49b8c9babaf45f3037610fe499df38c8819ebda29e90ca9f2e33270f6ef809'),
    (f'{WECHAT}/sr.prototxt',
     '8ae41acba97e8b4a8e741ee350481e49b8e01d787193f470a4c95ee1c02d5b61'),
    (f'{WECHAT}/sr.caffemodel',
     'e5d36889d8e6ef2f1c1f515f807cec03979320ac81792cd8fb927c31fd658ae3'),
]


def sha256(data):
    return hashlib.sha256(data).hexdigest()


def main():
    os.makedirs(OUT, exist_ok=True)
    failed = False
    for url, digest in MODELS:
        name = url.rsplit('/', 1)[1]
        path = os.path.join(OUT, name)
        if os.path.isfile(path):
            with open(path, 'rb') as f:
                if sha256(f.read()) == digest:
                    print(f'  {name}: there')
                    continue
        with urllib.request.urlopen(url, timeout=60) as response:
            data = response.read()
        if sha256(data) != digest:
            print(f'  {name}: the download is not the file expected', file=sys.stderr)
            failed = True
            continue
        with open(path, 'wb') as f:
            f.write(data)
        print(f'  {name}: {len(data) // 1024} KB')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
