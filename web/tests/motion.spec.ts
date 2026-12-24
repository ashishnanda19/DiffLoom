import { expect, test, type Page } from "@playwright/test";

/* Navigation and moving parts. Runs against the production build, like smoke.spec.ts. */

/** CSS animations still running, ignoring the bar that only follows the visitor's scroll. */
const running = (page: Page) =>
  page.evaluate(() =>
    document
      .getAnimations()
      .filter((a) => a instanceof CSSAnimation && a.playState === "running" && a.animationName !== "progress")
      .map((a) => (a as CSSAnimation).animationName),
  );

const jumpTo = (page: Page, selector: string) =>
  page.locator(selector).evaluate((el) => el.scrollIntoView({ block: "center", behavior: "instant" }));

test("the navigation names the review section and marks the section you are in", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  const nav = page.getByRole("navigation", { name: "Main" });
  await expect(nav.getByRole("link", { name: "Tour" })).toHaveCount(0);
  const review = nav.getByRole("link", { name: "Review", exact: true });
  await expect(review).not.toHaveAttribute("aria-current", "location");
  await review.click();
  await expect(page.locator("#review")).toBeInViewport();
  await expect(review).toHaveAttribute("aria-current", "location");
});

test("the phone menu opens, closes on Escape and takes you to a section", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await page.goto("/", { waitUntil: "networkidle" });
  const open = page.getByRole("button", { name: "Open menu" });
  const menu = page.locator("#nav-menu");

  await open.click();
  await expect(menu.getByRole("link")).toHaveCount(5);
  await expect(menu.getByRole("button", { name: "Pause animations" })).toBeVisible();
  await page.keyboard.press("Escape");
  await expect(menu).toHaveCount(0);

  await open.click();
  await menu.getByRole("link", { name: "Pricing" }).click();
  await expect(menu).toHaveCount(0);
  await expect(page.locator("#pricing")).toBeInViewport();
});

test("Pause animations stops the page, and Play starts it again", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await expect.poll(async () => (await running(page)).length).toBeGreaterThan(0);

  await page.getByRole("button", { name: "Pause animations" }).click();
  await expect(page.locator("html")).toHaveAttribute("data-motion", "off");
  await expect.poll(() => running(page)).toEqual([]);
  await expect(page.getByRole("button", { name: "Play demo" })).toBeVisible();

  await page.getByRole("button", { name: "Play animations" }).click();
  await expect(page.locator("html")).toHaveAttribute("data-motion", "on");
  await expect.poll(async () => (await running(page)).length).toBeGreaterThan(0);
});

test("pictures only move while they are on screen", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  const stage = page.locator("section[aria-labelledby='cta-title'] .fx");
  await expect(stage).toHaveAttribute("data-live", "false");
  await jumpTo(page, "section[aria-labelledby='cta-title']");
  await expect(stage).toHaveAttribute("data-live", "true");
});

test("the review tabs turn by themselves until you choose one", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  const tab = (name: string) => page.getByRole("tab", { name });
  await jumpTo(page, "[role='tablist']");
  await expect(tab("Diff")).toHaveAttribute("aria-selected", "true", { timeout: 9_000 });
  await tab("Risk").click();
  await page.waitForTimeout(6_000);
  await expect(tab("Risk")).toHaveAttribute("aria-selected", "true");
});

test("AI review is off until switched on, then shows what would leave", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  const toggle = page.getByRole("switch", { name: "AI review" });
  await expect(toggle).toHaveAttribute("aria-checked", "false");
  await expect(page.getByText("Nothing leaves your Mac.", { exact: true })).toBeVisible();
  await expect(page.getByText("1 diff", { exact: true })).toHaveCount(0);

  await toggle.focus();
  await page.keyboard.press("Space");
  await expect(toggle).toHaveAttribute("aria-checked", "true");
  await expect(page.getByText("One group's diff leaves, when you click.")).toBeVisible();
  await expect(page.getByText("1 diff", { exact: true })).toBeAttached();
});

test("reduced motion runs no animation anywhere and needs no switch", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/", { waitUntil: "networkidle" });
  await expect(page.getByRole("button", { name: "Pause animations" })).toHaveCount(0);
  for (const selector of ["#problem-title", "#features", "#review", "#how", "section[aria-labelledby='cta-title']"]) {
    await jumpTo(page, selector);
    await expect.poll(() => running(page), { message: selector }).toEqual([]);
  }
  await jumpTo(page, "[role='tablist']");
  await page.waitForTimeout(6_000);
  await expect(page.getByRole("tab", { name: "Groups" })).toHaveAttribute("aria-selected", "true");
});
