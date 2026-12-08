// The default VitePress theme in the look of the package: its accent,
// Sora / Instrument Sans / JetBrains Mono, and code that is dark in both
// themes; with the home page of its own.
import DefaultTheme from 'vitepress/theme'
import type { Theme } from 'vitepress'
import HomePage from './components/HomePage.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('HomePage', HomePage)
  },
} satisfies Theme
