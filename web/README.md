# Diffloom landing page

Next.js (App Router), TypeScript, Tailwind CSS. No backend, no analytics.

## Run

```sh
npm install
npm run dev          # http://localhost:3000, or the next free port it prints
```

## Check

```sh
npm run lint
npm run typecheck
npm run build
npm test             # Playwright smoke tests; needs a build first
npm run screenshots  # writes screenshots/ at 375, 768 and 1440
npm run lighthouse   # fails below 90 / 95 / 95 / 95
```

`npm test` and `npm run screenshots` need Playwright's Chromium
(`npx playwright install chromium`). `npm run lighthouse` needs Google Chrome.

## Change

| What | Where |
| --- | --- |
| Name, links, email, price, download URL, domain | `lib/site.config.ts` |
| Demo data shown in the product views | `lib/demo.ts` |
| FAQ | `lib/faq.ts` |
| Hero walkthrough timing and captions | `components/mockups/hero/timeline.ts` |
| Agent marks | `public/logos/` |
| Colours, radii, shadows | `app/globals.css` |

## Before deploying

- Set `url` in `lib/site.config.ts` once the domain is chosen. On Vercel it falls back
  to the production URL.
- The privacy and terms pages are drafts and need legal review.
- `downloadUrl` is empty, so `/download` says the first build is not ready.

The owner deploys. Set the Vercel project's root directory to `web`.
