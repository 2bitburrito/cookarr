import { svelte } from '@sveltejs/vite-plugin-svelte'
import { defineConfig } from 'vite'

// The Go API listens here by default (ADDR=:1347 in .env.example).
const apiURL = process.env.COOKARR_API_URL ?? 'http://localhost:1347'

// https://vite.dev/config/
export default defineConfig({
  plugins: [svelte()],
  server: {
    proxy: {
      // Keep the Host header as localhost:5173 (changeOrigin stays false) so
      // the API's same-origin check accepts proxied POSTs.
      '/api': { target: apiURL },
    },
  },
})
