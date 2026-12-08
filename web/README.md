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
npm test             # Playwright tests; needs a build first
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
| Diffloom logo | `components/ui/Logo.tsx`, `components/ui/logoPaths.ts`, `app/icon.svg`, `public/brand/` |
| Risk rules panel | `components/sections/RiskRules.tsx` |
| Agent marks | `public/logos/` |
| Animations | `components/motion/fx.css`, `app/chrome.css`, `app/sections.css` |
| Download button | `components/ui/DownloadButton.tsx`, `app/globals.css` |
| Closing section and footer | `components/sections/FinalCta.tsx`, `components/site/Footer.tsx`, `app/ending.css` |
| Colours, radii, shadows | `app/globals.css` |

If `npm run dev` keeps reporting a stylesheet it cannot resolve although the file exists,
stop it, delete `.next/dev` and start it again.

## Before deploying

- Set `url` in `lib/site.config.ts` once the domain is chosen. On Vercel it falls back
  to the production URL.
- The privacy and terms pages are drafts and need legal review.
- `downloadUrl` is empty, so `/download` says the first build is not ready.

The owner deploys. Set the Vercel project's root directory to `web`.
