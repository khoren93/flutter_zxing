import { readFileSync } from 'node:fs'
import { defineConfig } from 'vitepress'

// The site is served from GitHub Pages under /flutter_zxing/zx_camera/: the
// repository's one Pages site holds it (.github/workflows/pages.yml).
const base = '/flutter_zxing/zx_camera/'
const site = 'https://khoren.dev/flutter_zxing/zx_camera/'
const repo = 'https://github.com/khoren93/flutter_zxing'
const tree = `${repo}/tree/main/packages/zx_camera`

// The version the pages describe: the package's own, so the two never differ.
const pubspec = readFileSync(new URL('../../pubspec.yaml', import.meta.url), 'utf8')
const version = /^version:\s*(\S+)\s*$/m.exec(pubspec)?.[1]
if (!version) {
  throw new Error('No version in pubspec.yaml')
}

const description =
  'The Flutter camera for apps that work on its frames: no copies for native code, OpenCV and background isolates, on Android, iOS, macOS, Windows, Linux and the web.'

export default defineConfig({
  base,
  lang: 'en-US',
  title: 'zx_camera',
  description,
  cleanUrls: true,
  lastUpdated: false,
  sitemap: { hostname: site },

  head: [
    ['link', { rel: 'icon', type: 'image/svg+xml', href: `${base}favicon.svg` }],
    ['link', { rel: 'preconnect', href: 'https://fonts.googleapis.com' }],
    ['link', { rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: '' }],
    [
      'link',
      {
        rel: 'stylesheet',
        href: 'https://fonts.googleapis.com/css2?family=Instrument+Sans:wght@400;500;600&family=JetBrains+Mono:wght@400;500&family=Sora:wght@500;600&display=swap',
      },
    ],
    ['meta', { name: 'theme-color', content: '#5ce1e6' }],
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:url', content: site }],
    ['meta', { property: 'og:image', content: `${site}shots/results.png` }],
    ['meta', { name: 'twitter:card', content: 'summary' }],
    ['meta', { property: 'og:title', content: 'zx_camera' }],
    ['meta', { property: 'og:description', content: description }],
  ],

  markdown: {
    // Code is dark in both themes, as in the design.
    theme: { light: 'github-dark', dark: 'github-dark' },
    // %VERSION% in a page, code blocks included, is the package version.
    config(md) {
      md.core.ruler.after('normalize', 'package_version', (state) => {
        state.src = state.src.replaceAll('%VERSION%', version)
      })
    },
  },

  vite: {
    define: { __PACKAGE_VERSION__: JSON.stringify(version) },
  },

  themeConfig: {
    siteTitle: 'zx_camera',
    nav: [
      { text: 'Guides', link: '/guide/quick-start', activeMatch: '^/(guide|camera|frames)/' },
      { text: 'Measurements', link: '/more/measurements' },
      { text: 'Coming from camera', link: '/more/from-camera' },
      { text: 'API reference', link: `https://pub.dev/documentation/zx_camera/${version}/` },
      {
        text: version,
        items: [
          { text: 'Changelog', link: `${tree}/CHANGELOG.md` },
          { text: 'pub.dev', link: 'https://pub.dev/packages/zx_camera' },
          { text: 'The example app', link: `${tree}/example` },
        ],
      },
    ],

    sidebar: [
      {
        text: 'Get started',
        items: [
          { text: 'Quick start', link: '/guide/quick-start' },
          { text: 'Setting up', link: '/guide/setting-up' },
          { text: 'Platforms', link: '/guide/platforms' },
        ],
      },
      {
        text: 'The camera',
        items: [
          { text: 'The preview', link: '/camera/preview' },
          { text: 'What the camera does', link: '/camera/state' },
          { text: 'Controls', link: '/camera/controls' },
          { text: 'Lenses and cameras', link: '/camera/lenses' },
        ],
      },
      {
        text: 'Frames',
        items: [
          { text: 'Processors in Dart', link: '/frames/dart' },
          { text: 'With OpenCV', link: '/frames/opencv' },
          { text: 'Native processors', link: '/frames/native' },
          { text: 'WebAssembly on the web', link: '/frames/wasm' },
          { text: 'Images as copies', link: '/frames/images' },
          { text: 'Results on the screen', link: '/frames/on-screen' },
        ],
      },
      {
        text: 'More',
        items: [
          { text: 'Testing', link: '/more/testing' },
          { text: 'Coming from camera', link: '/more/from-camera' },
          { text: 'Measurements', link: '/more/measurements' },
          { text: 'What to know', link: '/more/what-to-know' },
        ],
      },
    ],

    outline: { level: [2, 3], label: 'On this page' },
    docFooter: { prev: 'Previous', next: 'Next' },
    socialLinks: [{ icon: 'github', link: tree }],
    search: { provider: 'local' },
    editLink: {
      pattern: `${repo}/edit/main/packages/zx_camera/website/:path`,
      text: 'Edit this page on GitHub',
    },
    footer: {
      message: 'MIT licence · a C core inside',
      copyright: `<a href="${tree}">GitHub</a> · <a href="https://pub.dev/packages/zx_camera">pub.dev</a>`,
    },
  },
})
