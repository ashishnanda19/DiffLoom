import { expect, test, type Page } from "@playwright/test";
import { site } from "../lib/site.config";

function collectErrors(page: Page) {
  const errors: string[] = [];
  page.on("console", (message) => {
    if (message.type() === "error") errors.push(message.text());
  });
  page.on("pageerror", (error) => errors.push(error.message));
  return errors;
}

for (const path of ["/", "/download", "/privacy", "/terms"]) {
  test(`${path} loads with one h1 and no console errors`, async ({ page }) => {
    const errors = collectErrors(page);
    const response = await page.goto(path, { waitUntil: "networkidle" });
    expect(response?.status()).toBe(200);
    await expect(page.locator("h1")).toHaveCount(1);
    expect(errors).toEqual([]);
  });
}

test("every nav anchor exists and scrolls to its section", async ({ page }) => {
  await page.goto("/");
  const links = page.getByRole("navigation", { name: "Main" }).locator("a[href^='/#']");
  await expect(links).toHaveCount(5);
  for (const link of await links.all()) {
    const id = (await link.getAttribute("href"))!.slice(2);
    await expect(page.locator(`#${id}`)).toHaveCount(1);
    await link.click();
    await expect(page.locator(`#${id}`)).toBeInViewport();
  }
});

test("every Download control reaches /download", async ({ page }) => {
  await page.goto("/");
  const count = await page.getByRole("link", { name: "Download", exact: true }).count();
  expect(count).toBe(4); // nav, hero, pricing, closing band
  for (let i = 0; i < count; i++) {
    await page.goto("/");
    await page.getByRole("link", { name: "Download", exact: true }).nth(i).click();
    await expect(page).toHaveURL(/\/download$/);
  }
});

test("no link points at a missing page, file or anchor", async ({ page, request, baseURL }) => {
  const seen = new Set<string>();
  for (const path of ["/", "/download", "/privacy", "/terms"]) {
    await page.goto(path);
    const hrefs = await page.locator("a[href]").evaluateAll((links) => links.map((a) => (a as HTMLAnchorElement).href));
    hrefs.filter((href) => href.startsWith(baseURL!)).forEach((href) => seen.add(href));
  }
  for (const href of seen) {
    const url = new URL(href);
    const response = await request.get(url.pathname);
    expect(response.status(), href).toBe(200);
    if (url.hash) expect(await response.text(), href).toContain(`id="${url.hash.slice(1)}"`);
  }
});

test("tabs work by keyboard", async ({ page }) => {
  await page.goto("/");
  const tab = (name: string) => page.getByRole("tab", { name });
  await tab("Groups").focus();
  await page.keyboard.press("ArrowRight");
  await expect(tab("Diff")).toBeFocused();
  await expect(tab("Diff")).toHaveAttribute("aria-selected", "true");
  await expect(page.getByRole("tabpanel", { name: "Diff" })).toBeVisible();
  await expect(page.locator("#panel-groups")).toBeHidden();
  await page.keyboard.press("End");
  await expect(tab("Sessions")).toBeFocused();
  await page.keyboard.press("ArrowRight");
  await expect(tab("Groups")).toBeFocused();
  await page.keyboard.press("ArrowLeft");
  await expect(tab("Sessions")).toBeFocused();
  await page.keyboard.press("Home");
  await expect(page.getByRole("tabpanel", { name: "Groups" })).toBeVisible();
});

test("accordion works by keyboard", async ({ page }) => {
  await page.goto("/");
  const items = page.locator("#faq details");
  await expect(items).toHaveCount(9);
  await items.first().locator("summary").focus();
  await page.keyboard.press("Enter");
  await expect(items.first()).toHaveAttribute("open", "");
  await expect(items.first().locator("p")).toBeVisible();
  await page.keyboard.press("Space");
  await expect(items.first()).not.toHaveAttribute("open", "");
});

test("/download is honest while there is no file, and validates the email", async ({ page }) => {
  expect(site.downloadUrl).toBe("");
  await page.goto("/download");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("The first build is not ready yet");
  await expect(page.locator(`a[href="mailto:${site.contactEmail}"]`)).toBeVisible();
  await expect(page.locator("a[href$='.dmg'], a[href$='.zip']")).toHaveCount(0);

  const field = page.getByLabel("Your email");
  await field.fill("nope");
  await page.getByRole("button", { name: "Tell me when it is ready" }).click();
  await expect(field).toHaveAttribute("aria-invalid", "true");
  await expect(page.locator("#email-help")).toContainText("does not look like an email");

  await field.fill("someone@example.com");
  await page.getByRole("button", { name: "Tell me when it is ready" }).click();
  await expect(page.locator("#email-help")).toContainText("mail app should have opened");
});

for (const width of [375, 768, 1440]) {
  test(`no horizontal scroll at ${width}px`, async ({ page }) => {
    await page.setViewportSize({ width, height: 900 });
    for (const path of ["/", "/download", "/privacy", "/terms"]) {
      await page.goto(path, { waitUntil: "networkidle" });
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
      expect(overflow, path).toBeLessThanOrEqual(0);
    }
  });
}

test("mobile navigation shows only the logo and Download", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await page.goto("/");
  const nav = page.getByRole("navigation", { name: "Main" });
  await expect(nav.getByRole("link", { name: "Diffloom" })).toBeVisible();
  await expect(nav.getByRole("link", { name: "Download" })).toBeVisible();
  await expect(nav.getByRole("link", { name: "Features" })).toBeHidden();
});

test("sections fade in on scroll and none stays hidden", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await expect(page.locator("[data-reveal='pending']").first()).toBeAttached();
  for (let y = 0; y < 12_000; y += 500) {
    await page.mouse.wheel(0, 500);
    await page.waitForTimeout(40);
  }
  await expect(page.locator("[data-reveal='pending']")).toHaveCount(0);
});

test("reduced motion shows the hero popover at once and hides nothing", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/");
  await expect(page.locator(".hero-popover")).toHaveCSS("opacity", "1");
  await expect(page.locator(".hero-popover")).toHaveCSS("animation-name", "none");
  await expect(page.locator("[data-reveal='pending']")).toHaveCount(0);
});

test("search and sharing files are served", async ({ page, request }) => {
  for (const path of ["/robots.txt", "/sitemap.xml", "/opengraph-image", "/icon.svg"]) {
    expect((await request.get(path)).status(), path).toBe(200);
  }
  await page.goto("/");
  const data = JSON.parse((await page.locator("script[type='application/ld+json']").textContent())!);
  expect(data["@type"]).toBe("SoftwareApplication");
  await expect(page.locator("meta[property='og:image']")).toHaveCount(1);
});
