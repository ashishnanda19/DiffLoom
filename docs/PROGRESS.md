# Progress

Order: W, 0, 1, 2, 3, 4, 5, simulator, 6, 7, 8, 9, 10.

| Phase | State |
| --- | --- |
| W: Landing page | Built 2026-12-09, revised after the owner's first review. Not deployed. |
| 0 onwards | Not started |

## Phase W: Landing page

Built in `web/` (Next.js 16, React 19, TypeScript, Tailwind CSS 4). The thirteen
sections, `/download`, `/privacy`, `/terms`, a 404, sitemap, robots, social image.
Design record: `DESIGN.md`. How to run: `web/README.md`.

### Check results

- Lint, type check and build pass.
- Playwright smoke tests: 22 passed, 0 failed.
- Screenshots at 375, 768 and 1440: `web/screenshots/` (not committed;
  `npm run screenshots` rebuilds them). No horizontal overflow.
- Lighthouse, performance / accessibility / best practices / SEO:

| Page | Mobile | Desktop |
| --- | --- | --- |
| `/` | 93 / 100 / 100 / 100 | 100 / 100 / 100 / 100 |
| `/download` | 98 / 100 / 100 / 100 | 100 / 100 / 100 / 100 |

The first Lighthouse run scored 64 for mobile performance on `/` (3,330 ms of blocking
time). Later runs, including 7 cold ones, scored 93 or more. Treated as a one-off.

### Changes from the owner's first review

- Headline is "Your agents wrote it." No fixed number of agents anywhere.
- Claude and Codex marks beside their names, with a trademark note in the footer.
- The blurred, still hero picture is now a sharp five-step walkthrough with Pause and
  step buttons (`web/components/mockups/hero/`).
- Announcement and build line read "Early access is on the way" and "First build coming soon".

### Departures from the plan

- Tour heading is "A review window / for the whole change." The plan's second line
  matched a reference site word for word.
- The main button says "Download", with a download arrow rather than the Apple logo.
- Nothing unbuilt is presented as built: new announcement text, "First build coming
  soon", Codex marked "Soon", the comparison column marked "In development", the demo
  files really overlap, and the negative-total finding is tagged "Optional AI review".
- `/download` stores nothing; the email field opens the visitor's mail app.
- Copy the plan did not give (card sentences, captions, FAQ answers, footer line) is new.
- `next.config.ts` stops `next dev` writing agent instruction files into the repo.

### Open before launch

- Domain: set `url` in `web/lib/site.config.ts`.
- Check Anthropic's and OpenAI's brand guidelines for the marks.
- Privacy and terms are drafts and need legal review.
- "Your code never leaves your Mac." is absolute, but the optional AI review sends a diff.
- Tested in Chromium only. The mail app opening was not verified.

## Before Phase 0

Xcode is not installed (Command Line Tools only), and `xcodegen` is not on the PATH.
Both are needed for `xcodebuild` and the Phase 0 check.
