import { randomBytes } from "node:crypto";
import { defineConfig, devices } from "@playwright/test";

// E2E-ийн түр админуудын санамсаргүй нууц үг. Хэзээ ч хэвлэгдэхгүй, хадгалагдахгүй.
process.env.E2E_ADMIN_PASSWORD ||= randomBytes(18).toString("base64url");
process.env.E2E_STAFF_PASSWORD ||= randomBytes(18).toString("base64url");

const ADMIN = "http://localhost:3301";
const API = "http://localhost:4301";

export default defineConfig({
  testDir: "./e2e",
  // Нэг сан: тестүүд ээлжилж ажиллана
  workers: 1,
  fullyParallel: false,
  retries: 0,
  timeout: 60_000,
  expect: { timeout: 10_000 },
  reporter: [["list"]],
  use: {
    baseURL: ADMIN,
    locale: "mn-MN",
    // Санаатайгаар Улаанбаатар биш: админ УБ-ын цагаар харуулсаар байх ёстой
    timezoneId: "America/New_York",
    trace: "retain-on-failure",
    ...devices["Desktop Chrome"],
    viewport: { width: 1366, height: 900 },
  },
  webServer: [
    {
      command: "node e2e/start-backend.cjs",
      url: `${API}/api/health`,
      reuseExistingServer: false,
      timeout: 60_000,
      stdout: "pipe",
    },
    {
      // Production build тусдаа хавтаст, E2E backend руу заасан
      command: "npx next build && npx next start -p 3301",
      url: `${ADMIN}/login`,
      reuseExistingServer: false,
      timeout: 300_000,
      env: { NEXT_DIST_DIR: ".next-e2e", NEXT_PUBLIC_API_URL: API },
    },
  ],
});
