import react from '@vitejs/plugin-react';
import { defineConfig } from 'vite';

// https://vite.dev/config/
export default defineConfig({
  plugins: [react()],
  resolve: {
    // tsconfig.app.json의 paths(@shared)를 Vite도 똑같이 읽게 함
    tsconfigPaths: true,
  },
});
