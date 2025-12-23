import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'

export default defineConfig({
  plugins: [vue()],
  build: {
    // Docker Compose 会把 deploy/web 挂载到 Nginx 的 /usr/share/nginx/html
    outDir: '../deploy/web',
    emptyOutDir: true
  },
  server: {
    proxy: {
      '/api': {
        target: 'http://localhost:8081',
        changeOrigin: true
      },
      '/order': {
        target: 'http://localhost:8081',
        changeOrigin: true
      },
      '/supplier': {
        target: 'http://localhost:8081',
        changeOrigin: true
      }
    }
  }
})


