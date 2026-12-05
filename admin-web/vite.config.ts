import { defineConfig } from "vitest/config";

export default defineConfig({
  server: { port: 5175, strictPort: true },
  build: { target: "es2022", sourcemap: true },
  test: { environment: "happy-dom", include: ["src/**/*.test.ts", "scripts/**/*.test.mjs"] },
});
