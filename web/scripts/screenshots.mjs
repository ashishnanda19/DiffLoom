import { chromium } from "@playwright/test";
import { serve } from "./serve.mjs";

const sizes = [
  { width: 375, height: 812 },
  { width: 768, height: 1024 },
  { width: 1440, height: 900 },
];

const server = await serve(3124);
const browser = await chromium.launch();
try {
  for (const viewport of sizes) {
    // Reduced motion shows every section in its final state.
    const page = await browser.newPage({ viewport, reducedMotion: "reduce" });
    await page.goto(server.url, { waitUntil: "networkidle" });
    await page.screenshot({ path: `screenshots/home-${viewport.width}.png`, fullPage: true });
    await page.screenshot({ path: `screenshots/fold-${viewport.width}.png` });
    const overflow = await page.evaluate(() => document.documentElement.scrollWidth - window.innerWidth);
    console.log(`${viewport.width}px: horizontal overflow ${overflow}px`);
    await page.goto(`${server.url}/download`, { waitUntil: "networkidle" });
    await page.screenshot({ path: `screenshots/download-${viewport.width}.png`, fullPage: true });
    await page.close();
  }
} finally {
  await browser.close();
  server.stop();
}
