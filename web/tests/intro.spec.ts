import { expect, test } from "@playwright/test";

/* The opening video, on a first visit. */

test("the video plays first, then gives way to the site, once per tab", async ({ page }) => {
  await page.goto("/");
  const intro = page.getByRole("region", { name: "Diffloom introduction" });
  await expect(intro).toBeVisible();
  await expect.poll(() => intro.locator("video").evaluate((v: HTMLVideoElement) => v.currentTime)).toBeGreaterThan(0.5);
  // The short cut of the hook, ending on the logo over the gradient.
  expect(await intro.locator("video").evaluate((v: HTMLVideoElement) => v.duration)).toBeCloseTo(1.45, 1);
  await expect(intro).toBeHidden({ timeout: 12_000 });
  await expect(page.getByRole("heading", { level: 1 })).toBeInViewport();
  await expect(page.locator("[inert][data-intro-inert]")).toHaveCount(0);
  await page.reload();
  await expect(intro).toBeHidden();
});

test("Escape ends the intro early, and there is no skip button", async ({ page }) => {
  await page.goto("/", { waitUntil: "domcontentloaded" });
  const intro = page.getByRole("region", { name: "Diffloom introduction" });
  await expect(intro.getByRole("button")).toHaveCount(0);
  await expect.poll(() => intro.locator("video").evaluate((v: HTMLVideoElement) => v.currentSrc)).not.toBe("");
  await page.keyboard.press("Escape");
  await expect(intro).toBeHidden({ timeout: 3_000 });
});

for (const [screen, size, file] of [
  ["a phone", { width: 390, height: 844 }, /intro-tall\./],
  ["a desktop", { width: 1440, height: 900 }, /intro\./],
] as const) {
  test(`${screen} gets the cut made for its shape`, async ({ page }) => {
    await page.setViewportSize(size);
    await page.goto("/");
    const video = page.getByRole("region", { name: "Diffloom introduction" }).locator("video");
    await expect.poll(() => video.evaluate((v: HTMLVideoElement) => v.currentSrc)).toMatch(file);
  });
}

test("no intro on a link to a section, or with reduced motion", async ({ page }) => {
  const intro = page.getByRole("region", { name: "Diffloom introduction" });
  await page.goto("/#how");
  await expect(intro).toBeHidden();
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/");
  await expect(intro).toBeHidden();
});
