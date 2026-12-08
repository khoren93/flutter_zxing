<script setup lang="ts">
// The home page, as designed in Claude Design ("zx_camera example", Docs).
import { ref } from 'vue'
import { withBase } from 'vitepress'
import previewSample from '../samples/home_preview.snippet?raw'
import dartSample from '../samples/home_dart.snippet?raw'
import opencvSample from '../samples/home_opencv.snippet?raw'
import nativeSample from '../samples/home_native.c?raw'

const version: string = __PACKAGE_VERSION__
const install = `flutter pub add zx_camera:^${version}`

const copied = ref(false)
async function copyInstall() {
  try {
    await navigator.clipboard.writeText(install)
    copied.value = true
    setTimeout(() => (copied.value = false), 1600)
  } catch {
    // No clipboard (an insecure page): the command stays selectable.
  }
}

const features = [
  {
    title: 'Frames without copies',
    text: 'Native code on a thread of its own, Dart in background isolates: the frame stays where the camera wrote it.',
    api: 'addNativeProcessor · addProcessor',
    link: '/frames/dart',
  },
  {
    title: 'OpenCV on the camera’s buffer',
    text: 'A Mat over a plane of the frame, without a byte copied, in a background isolate.',
    api: 'plane.pointer · cv.Mat.fromBuffer',
    link: '/frames/opencv',
  },
  {
    title: 'Every lens as one camera',
    text: 'On iPhones the virtual builtInTripleCamera: the system picks the lens by zoom, distance and light.',
    api: 'state.device.lensZooms',
    link: '/camera/lenses',
  },
  {
    title: 'Processors at their own pace',
    text: 'Several at once, each at its own rate: a slow one skips frames and slows down nothing else.',
    api: 'ZxFrameProcessor · maxRate',
    link: '/frames/dart',
  },
  {
    title: 'A camera that follows the app',
    text: 'Back on its own after the background, a call, another app, a cable or the settings.',
    api: 'ZxCameraState',
    link: '/camera/state',
  },
  {
    title: 'Six platforms, and tests',
    text: 'The same C on the web in WebAssembly. Cameras for tests run the real core, with no device.',
    api: 'addWasmProcessor · ZxFakeCameras',
    link: '/frames/wasm',
  },
]

// The Dart ones are checked by tool/check_site_snippets.dart like the code in
// the pages.
const samples = [
  { id: 'preview', label: 'A preview', code: previewSample },
  { id: 'dart', label: 'A Dart processor', code: dartSample },
  { id: 'opencv', label: 'OpenCV', code: opencvSample },
  { id: 'native', label: 'In C', code: nativeSample },
]
const tab = ref('dart')

// Rendered from website/shots/ at build time (tool/render_shots.py).
const shots = [
  { file: 'camera-zx', title: 'Edges on zx_camera', alt: 'The example app: edges found on every frame with zx_camera, and what it costs' },
  { file: 'camera-plugin', title: 'Edges on camera', alt: 'The same work on the camera plugin, and what it costs' },
  { file: 'diagnostics', title: 'Diagnostics', alt: 'Diagnostics: the same tests on both plugins, one after the other' },
  { file: 'results', title: 'Results', alt: 'The results: zx_camera against the camera plugin' },
  { file: 'time', title: 'Where time goes', alt: 'Where the time of a frame goes on each plugin' },
]

const stats = [
  { n: '4.1×', text: 'less CPU to get the frames to Dart', where: 'Pixel 4a' },
  { n: '17×', text: 'less memory for them', where: 'Pixel 4a' },
  { n: '4.8×', text: 'less energy finding faces with OpenCV', where: 'iPhone 17 Pro Max' },
  { n: '17×', text: 'less energy outlining a document', where: 'iPhone 17 Pro Max' },
]
</script>

<template>
  <div class="home">
    <section class="hero">
      <div class="lead">
        <p class="eyebrow">A camera for Flutter · Android, iOS, macOS, Linux, Windows, web</p>
        <h1>Frames, not copies.</h1>
        <p class="text">
          The camera for apps that work on its frames: OpenCV, machine learning, computer vision.
          Every frame reaches your code where the camera wrote it, on a thread of its own, and the
          preview stays smooth.
        </p>
        <div class="actions">
          <a class="button primary" :href="withBase('/guide/quick-start')">Get started</a>
          <a class="button" :href="withBase('/more/measurements')">See the measurements</a>
        </div>
        <div class="install">
          <span class="prompt" aria-hidden="true">$</span>
          <code>{{ install }}</code>
          <button type="button" @click="copyInstall">{{ copied ? 'Copied' : 'Copy' }}</button>
        </div>
      </div>
      <div class="phone">
        <img :src="withBase('/shots/camera-zx.png')" :alt="shots[0].alt" />
      </div>
    </section>

    <section class="features">
      <a v-for="f in features" :key="f.title" class="feature" :href="withBase(f.link)">
        <span class="title">{{ f.title }}</span>
        <span class="text">{{ f.text }}</span>
        <code>{{ f.api }}</code>
      </a>
    </section>

    <section class="quick">
      <div class="inner">
        <div class="lead">
          <p class="eyebrow">Quick start</p>
          <h2>Work on every frame, off the UI thread</h2>
          <p class="text">
            No CMake, CocoaPods or Gradle setup: a build hook compiles the core. Nothing runs per
            frame in the isolate that draws the UI; it gets only the results.
          </p>
          <a :href="withBase('/guide/quick-start')">Read the quick start</a>
        </div>
        <div class="code">
          <div class="tabs" role="tablist" aria-label="Examples">
            <button
              v-for="s in samples"
              :key="s.id"
              type="button"
              role="tab"
              :aria-selected="tab === s.id"
              :class="{ on: tab === s.id }"
              @click="tab = s.id"
            >
              {{ s.label }}
            </button>
          </div>
          <pre><code>{{ samples.find((s) => s.id === tab)!.code.trimEnd() }}</code></pre>
        </div>
      </div>
    </section>

    <section class="shots">
      <div class="head">
        <div>
          <p class="eyebrow">The example app</p>
          <h2>Measure it on your own phone</h2>
        </div>
        <a :href="withBase('/more/measurements')">How it was measured</a>
      </div>
      <div class="gallery">
        <figure v-for="s in shots" :key="s.file">
          <img :src="withBase(`/shots/${s.file}.png`)" :alt="s.alt" loading="lazy" />
          <figcaption>{{ s.title }}</figcaption>
        </figure>
      </div>
    </section>

    <section class="stats">
      <div v-for="s in stats" :key="s.n + s.text" class="stat">
        <span class="n">{{ s.n }}</span>
        <span class="text">{{ s.text }}</span>
        <span class="where">{{ s.where }}</span>
      </div>
    </section>
    <p class="note">
      Against camera 0.12.2: the same work on every 1080p frame, 30 a second. The OpenCV work is the
      example app’s, the same code for both plugins; zx_camera gives the frames, and what is done
      with them is yours.
    </p>
  </div>
</template>

<style scoped>
.home {
  --gutter: 24px;
  color: var(--vp-c-text-1);
}

section {
  max-width: 1240px;
  margin: 0 auto;
  padding: 0 var(--gutter);
}

h1,
h2 {
  font-family: var(--zx-font-display);
  font-weight: 600;
  margin: 0;
}

.eyebrow {
  margin: 0;
  font-size: 12px;
  font-weight: 500;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--vp-c-text-2);
}

.hero {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 56px;
  padding-top: 72px;
  padding-bottom: 72px;
}

.hero .lead {
  flex: 1 1 480px;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 24px;
}

.hero h1 {
  font-size: clamp(44px, 7vw, 64px);
  line-height: 1.06;
  letter-spacing: -0.03em;
}

.hero .text {
  margin: 0;
  font-size: 19px;
  line-height: 30px;
  color: var(--vp-c-text-2);
  max-width: 560px;
}

.actions {
  display: flex;
  flex-wrap: wrap;
  gap: 12px;
}

.button {
  display: inline-flex;
  align-items: center;
  min-height: 48px;
  padding: 0 24px;
  border-radius: 999px;
  border: 1px solid var(--vp-c-divider);
  background: var(--vp-c-bg-elv);
  color: var(--vp-c-text-1);
  font-weight: 600;
  font-size: 16px;
  text-decoration: none;
}

.button.primary {
  background: var(--zx-accent);
  border-color: var(--zx-accent);
  color: var(--zx-on-accent);
}

.button.primary:hover {
  background: #4dd0d5;
}

.install {
  display: flex;
  align-items: center;
  gap: 12px;
  max-width: 520px;
  padding: 10px 10px 10px 18px;
  border-radius: 16px;
  background: var(--zx-code);
  color: #eef1f5;
  font-family: var(--vp-font-family-mono);
  font-size: 15px;
}

.install .prompt {
  color: #7feaee;
}

.install code {
  flex: 1;
  min-width: 0;
  overflow-x: auto;
  white-space: nowrap;
  background: none;
  color: inherit;
  padding: 0;
}

.install button {
  min-height: 36px;
  padding: 0 12px;
  border-radius: 10px;
  border: 1px solid var(--zx-code-line);
  background: #161a21;
  color: #eef1f5;
  font: 600 13px var(--vp-font-family-base);
  cursor: pointer;
}

.phone {
  flex: 0 1 320px;
  display: flex;
  justify-content: center;
  margin: 0 auto;
}

.phone img {
  width: min(100%, 300px);
  border-radius: 44px;
  border: 10px solid #0e1218;
  background: var(--zx-phone);
  box-shadow: 0 30px 80px rgba(14, 18, 24, 0.28);
}

.features {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
  gap: 16px;
  padding-bottom: 80px;
}

.feature {
  display: flex;
  flex-direction: column;
  gap: 10px;
  padding: 24px;
  border-radius: 16px;
  background: var(--vp-c-bg-elv);
  border: 1px solid var(--vp-c-divider);
  color: var(--vp-c-text-1);
  text-decoration: none;
  transition: border-color 0.14s;
}

.feature:hover {
  border-color: var(--zx-accent);
}

.feature .title {
  font-family: var(--zx-font-display);
  font-weight: 600;
  font-size: 19px;
}

.feature .text {
  font-size: 15px;
  line-height: 22px;
  color: var(--vp-c-text-2);
}

.feature code {
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
  color: var(--zx-accent-ink);
}

.quick {
  max-width: none;
  padding: 0;
  background: #0b0e13;
  color: #eef1f5;
}

.quick .inner {
  max-width: 1240px;
  margin: 0 auto;
  padding: 80px var(--gutter);
  display: flex;
  flex-wrap: wrap;
  gap: 48px;
  align-items: center;
}

.quick .lead {
  flex: 1 1 340px;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 16px;
}

.quick .eyebrow,
.quick .text {
  color: #a7b0bd;
}

.quick h2 {
  font-size: clamp(30px, 4vw, 40px);
  line-height: 1.1;
  letter-spacing: -0.02em;
}

.quick .text {
  margin: 0;
  font-size: 17px;
  line-height: 26px;
}

.quick .lead a {
  color: #7feaee;
  font-weight: 600;
}

.quick .code {
  flex: 1 1 520px;
  min-width: 0;
  border-radius: 24px;
  background: #161a21;
  border: 1px solid #283039;
  overflow: hidden;
}

.tabs {
  display: flex;
  flex-wrap: wrap;
  gap: 4px;
  padding: 10px;
  border-bottom: 1px solid #283039;
}

.tabs button {
  min-height: 36px;
  padding: 0 14px;
  border-radius: 999px;
  color: #a7b0bd;
  font-weight: 600;
  font-size: 14px;
  cursor: pointer;
}

.tabs button.on {
  background: var(--zx-accent);
  color: var(--zx-on-accent);
}

.quick pre {
  margin: 0;
  padding: 24px;
  overflow-x: auto;
  font-family: var(--vp-font-family-mono);
  font-size: 14px;
  line-height: 23px;
}

.shots {
  padding-top: 80px;
  padding-bottom: 56px;
  display: flex;
  flex-direction: column;
  gap: 32px;
}

.shots .head {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: flex-end;
  gap: 16px;
}

.shots .head > div {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.shots h2 {
  font-size: clamp(30px, 4vw, 40px);
  line-height: 1.1;
  letter-spacing: -0.02em;
}

.shots .head a {
  font-weight: 600;
}

.gallery {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
  gap: 24px;
}

.gallery figure {
  margin: 0;
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.gallery img {
  width: 100%;
  aspect-ratio: 390 / 844;
  border-radius: 28px;
  border: 6px solid #0e1218;
  background: var(--zx-phone);
}

.gallery figcaption {
  font-weight: 600;
  font-size: 14px;
}

.stats {
  display: grid;
  grid-template-columns: repeat(auto-fit, minmax(220px, 1fr));
  gap: 1px;
  padding: 0;
  margin-bottom: 16px;
  background: var(--vp-c-divider);
  border: 1px solid var(--vp-c-divider);
  border-radius: 24px;
  overflow: hidden;
  max-width: calc(1240px - 2 * var(--gutter));
}

.stat {
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 28px;
  background: var(--vp-c-bg-elv);
}

.stat .n {
  font-family: var(--zx-font-display);
  font-weight: 600;
  font-size: 34px;
}

.stat .text {
  font-size: 15px;
  color: var(--vp-c-text-2);
}

.stat .where {
  font-family: var(--vp-font-family-mono);
  font-size: 13px;
  color: var(--zx-accent-ink);
}

.note {
  max-width: calc(1240px - 2 * var(--gutter));
  margin: 0 auto 80px;
  padding: 0 4px;
  font-size: 14px;
  line-height: 21px;
  color: var(--vp-c-text-2);
}

@media (max-width: 1288px) {
  .stats,
  .note {
    margin-left: var(--gutter);
    margin-right: var(--gutter);
  }
}

@media (max-width: 640px) {
  .home {
    --gutter: 16px;
  }
  .hero {
    padding-top: 40px;
  }
}
</style>
