"""Writes the service worker into a web build: tool/sw.js with the list of
the build's files and a version made of their contents.

    python3 tool/web_sw.py build/web

Run after `flutter build web` (make build-web does). A build served without
it has no worker: the page asks for sw.js and goes on without one.
"""
import hashlib
import json
import os
import sys

# Not needed in the browser: debug symbols, the workers.
SKIP = ('.symbols', '.map', 'sw.js', 'flutter_service_worker.js', '.last_build_id')

# The renderers of a WebAssembly build (`flutter build web --wasm`); a
# JavaScript build uses CanvasKit only.
WASM_RENDERERS = ('canvaskit/skwasm', 'canvaskit/wimp', 'canvaskit/webparagraph/')


def main(root):
    files = []
    digest = hashlib.sha256()
    for folder, _, names in os.walk(root):
        for name in sorted(names):
            path = os.path.join(folder, name)
            rel = os.path.relpath(path, root).replace(os.sep, '/')
            if rel.endswith(SKIP) or name.startswith('.'):
                continue
            files.append(rel)
    files.sort()
    if 'main.dart.wasm' not in files:
        files = [f for f in files if not f.startswith(WASM_RENDERERS)]
    for rel in files:
        with open(os.path.join(root, rel), 'rb') as f:
            digest.update(rel.encode() + b'\0' + hashlib.sha256(f.read()).digest())
    template = os.path.join(os.path.dirname(__file__), 'sw.js')
    with open(template) as f:
        worker = f.read()
    worker = (worker.replace('__VERSION__', digest.hexdigest()[:16])
              .replace('__FILES__', json.dumps(['./'] + files, indent=2)))
    with open(os.path.join(root, 'sw.js'), 'w') as f:
        f.write(worker)
    print(f'sw.js: {len(files)} files, version {digest.hexdigest()[:16]}')


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else 'build/web')
