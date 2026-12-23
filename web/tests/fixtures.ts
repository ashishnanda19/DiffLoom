import { test as base } from "@playwright/test";

export { expect, type Page } from "@playwright/test";

/** A visit where the opening video has already played, so tests start on the page itself. */
export const test = base.extend({
  context: async ({ context }, run) => {
    await context.addInitScript(() => sessionStorage.setItem("diffloom-intro", "1"));
    await run(context);
  },
});
