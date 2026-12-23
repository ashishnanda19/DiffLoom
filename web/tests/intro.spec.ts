import { expect, test } from "@playwright/test";

/* The opening video, on a first visit. */

test("the video plays first, then gives way to the site, once per tab", async ({ page }) => {
  await page.goto("/");
  const intro = page.getByRole("region", { name: "Diffloom introduction" });
  await expect(intro).toBeVisible();
  await expect.poll(() => intro.locator("video").evaluate((v: HTMLVideoElement) => v.currentTime)).toBeGreaterThan(1);
  // The trimmed cut of the hook, ending on the logo over the gradient.
  expect(await intro.locator("video").evaluate((v: HTMLVideoElement) => v.duration)).toBeCloseTo(1.98, 1);
  await expect(intro).toBeHidden({ timeout: 12_000 });
  await expect(page.getByRole("heading", { level: 1 })).toBeInViewport();
  await expect(page.locator("[inert][data-intro-inert]")).toHaveCount(0);
  await page.reload();
  await expect(intro).toBeHidden();
});

for (const [name, leave] of [
  ["the Skip button", "button"],
  ["Escape", "key"],
] as const) {
  test(`${name} ends the intro early`, async ({ page }) => {
    await page.goto("/", { waitUntil: "networkidle" });
    const intro = page.getByRole("region", { name: "Diffloom introduction" });
    if (leave === "button") await intro.getByRole("button", { name: "Skip intro" }).click();
    else await page.keyboard.press("Escape");
    await expect(intro).toBeHidden({ timeout: 3_000 });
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
