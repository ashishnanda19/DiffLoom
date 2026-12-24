import { expect, test, type Page } from "@playwright/test";
import { faq } from "../lib/faq";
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
  expect(count).toBe(5); // nav, hero, pricing, closing section, footer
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
  await expect(items).toHaveCount(faq.length);
  await items.first().locator("summary").focus();
  await page.keyboard.press("Enter");
  await expect(items.first()).toHaveAttribute("open", "");
  await expect(items.first().locator("p")).toBeVisible();
  await page.keyboard.press("Space");
  await expect(items.first()).not.toHaveAttribute("open", "");
});

test("/download links to a real file and explains Open Anyway", async ({ page }) => {
  test.skip((site.downloadUrl as string) === "", "no file yet; the not-ready page is tested below");
  expect(site.downloadUrl).toMatch(/^https:\/\/.+\.dmg$/);
  await page.goto("/download");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText(`Download ${site.name}`);
  await expect(page.locator(`main a[href="${site.downloadUrl}"]`)).toHaveCount(1);
  await expect(page.getByRole("heading", { name: "If macOS says it cannot verify Diffloom" })).toBeVisible();
  await expect(page.getByText("Open Anyway", { exact: false }).first()).toBeVisible();
  await expect(page.locator("main pre")).toContainText("xattr -dr com.apple.quarantine /Applications/Diffloom.app");
});

test("/download is honest while there is no file, and validates the email", async ({ page }) => {
  test.skip((site.downloadUrl as string) !== "", "a file is published, so the not-ready page is not shown");
  await page.goto("/download");
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("The first build is not ready yet");
  await expect(page.locator(`main a[href="mailto:${site.contactEmail}"]`)).toBeVisible();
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

for (const width of [320, 375, 768, 1440]) {
  test(`no horizontal scroll at ${width}px`, async ({ page }) => {
    await page.setViewportSize({ width, height: 900 });
    for (const path of ["/", "/download", "/privacy", "/terms"]) {
      await page.goto(path, { waitUntil: "networkidle" });
      const overflow = await page.evaluate(() => document.documentElement.scrollWidth - document.documentElement.clientWidth);
      expect(overflow, path).toBeLessThanOrEqual(0);
    }
  });
}

test("mobile navigation keeps the links behind a menu button", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await page.goto("/");
  const nav = page.getByRole("navigation", { name: "Main" });
  await expect(nav.getByRole("link", { name: "Diffloom" })).toBeVisible();
  await expect(nav.getByRole("link", { name: "Download" })).toBeVisible();
  await expect(nav.getByRole("link", { name: "Features" })).toBeHidden();
  await expect(nav.getByRole("button", { name: "Open menu" })).toBeVisible();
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

test("the hero names no fixed number of agents and shows both agent marks", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await expect(page.getByRole("heading", { level: 1 })).toHaveText("Your agents wrote it. Review it once.");
  const pill = page.getByText("Built for").first();
  for (const src of ["/logos/claude.svg", "/logos/codex.png"]) {
    const logo = pill.locator(`img[src="${src}"]`);
    await expect(logo).toBeVisible();
    expect(await logo.evaluate((img) => (img as HTMLImageElement).naturalWidth), src).toBeGreaterThan(0);
  }
});

test("Codex carries no coming-soon label, and headings carry no dot", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await expect(page.getByText(/Codex soon|Codex support|^Soon$/)).toHaveCount(0);
  await expect(page.locator(".eyebrow-pill > *, .announce .live-dot")).toHaveCount(0);
});

const demo = (page: Page) => page.getByTestId("hero-demo");
const beat = async (page: Page) => Number(await demo(page).getAttribute("data-beat"));
const intoView = (page: Page) => demo(page).evaluate((el) => el.scrollIntoView({ block: "center", behavior: "instant" }));

test("the walkthrough plays by itself, and Pause holds it", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await intoView(page);
  await expect.poll(() => beat(page), { timeout: 10_000 }).toBeGreaterThanOrEqual(2);
  await page.getByRole("button", { name: "Pause demo" }).click();
  const held = await beat(page);
  await page.waitForTimeout(3500);
  expect(await beat(page)).toBe(held);
  await page.getByRole("button", { name: "Play demo" }).click();
  await expect.poll(() => beat(page), { timeout: 10_000 }).not.toBe(held);
});

test("the walkthrough types the prompts once it is on screen", async ({ page }) => {
  await page.setViewportSize({ width: 375, height: 812 });
  await page.goto("/", { waitUntil: "networkidle" });
  await intoView(page);
  const prompt = demo(page).locator(".demo-type").first();
  // Fully typed means nothing is clipped off the right-hand side.
  await expect.poll(() => prompt.evaluate((el) => getComputedStyle(el).clipPath), { timeout: 5_000 }).toBe("inset(0px 0% 0px 0px)");
});

test("each walkthrough step can be chosen by keyboard", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  await intoView(page);
  await page.getByRole("button", { name: "Pause demo" }).click();
  const flagged = page.getByRole("button", { name: "Risk flagged", exact: true });
  await flagged.focus();
  await page.keyboard.press("Enter");
  await expect(flagged).toHaveAttribute("aria-current", "step");
  await expect(demo(page)).toHaveAttribute("data-beat", "6");
  await expect(demo(page).getByText("Overlap", { exact: true })).toBeVisible();
});

test("nothing in the walkthrough is blurred or half faded", async ({ page }) => {
  await page.goto("/", { waitUntil: "networkidle" });
  const soft = await demo(page).evaluate((root) =>
    [root, ...root.querySelectorAll("*")].filter((el) => {
      const style = getComputedStyle(el);
      const opacity = Number(style.opacity);
      return style.filter.includes("blur") || (opacity > 0 && opacity < 1 && !el.matches(".demo-pulse, .demo-fly, .demo-drop, [data-show]"));
    }).length,
  );
  expect(soft).toBe(0);
});

test("reduced motion shows the flagged review without autoplay", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/", { waitUntil: "networkidle" });
  await intoView(page);
  await expect(demo(page)).toHaveAttribute("data-beat", "6");
  await expect(page.getByRole("button", { name: "Play demo" })).toBeVisible();
  await page.waitForTimeout(3500);
  await expect(demo(page)).toHaveAttribute("data-beat", "6");
  await expect(page.locator("[data-reveal='pending']")).toHaveCount(0);
});

// A repeated id can leave a drawing unpainted when the first copy is hidden.
test("no id is used twice, so every drawing paints", async ({ page }) => {
  for (const path of ["/", "/download"]) {
    await page.goto(path, { waitUntil: "networkidle" });
    const repeated = await page.locator("[id]").evaluateAll((els) => els.map((el) => el.id).filter((id, i, all) => all.indexOf(id) !== i));
    expect(repeated, path).toEqual([]);
  }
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

test("sections are joined by drawn threads, and reduced motion keeps them whole", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "reduce" });
  await page.goto("/", { waitUntil: "networkidle" });
  expect(await page.locator(".conn").count()).toBeGreaterThanOrEqual(8);
  const node = page.locator(".conn-node").first();
  await expect(node).toHaveCSS("transform", "none");
});

test("the corner video opens with sound and closes with Escape", async ({ page }) => {
  await page.goto("/");
  const peek = page.getByRole("button", { name: "Play the Diffloom video with sound" });
  await page.mouse.wheel(0, 1600);
  await expect(peek).toBeInViewport();
  await peek.click();
  const dialog = page.getByRole("dialog", { name: "Diffloom video" });
  await expect(dialog).toBeVisible();
  await expect.poll(() => dialog.locator("video").evaluate((v: HTMLVideoElement) => !v.muted && !v.paused)).toBe(true);
  await page.keyboard.press("Escape");
  await expect(dialog).toBeHidden();
  expect(await page.locator("dialog video").evaluate((v: HTMLVideoElement) => v.paused)).toBe(true);
  await page.getByRole("button", { name: "Hide the video preview" }).click();
  await expect(peek).toHaveCount(0);
});
