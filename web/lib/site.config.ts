/** Everything that may change: names, links, prices, download URL, contact email. */
export const site = {
  name: "Diffloom",
  owner: "Ashish Kumar Nanda",
  title: "Diffloom: review what your coding agents changed, once",
  description:
    "A Mac menu bar app, in development, that gathers what your coding agents changed, groups the pieces that belong together, and flags what needs a second look.",
  footerLine: "A Mac menu bar app that gathers what your coding agents changed into one review.",
  /** Set to the production origin once a domain is chosen, e.g. "https://example.com". */
  url: "",
  contactEmail: "ashish.nanda1902@gmail.com",
  /** Leave empty until a real file exists. The site never links to a missing file. An unnotarized build is fine while the download page explains Open Anyway. */
  downloadUrl: "https://github.com/ashishnanda19/DiffLoom/releases/download/v0.1.0/Diffloom-0.1.0.dmg",
  requirement: "macOS 14 Sonoma or later",
  buildStatus: "Early access, free",
  links: {
    linkedin: "https://www.linkedin.com/in/ashishnanda19/",
    github: "https://github.com/ashishnanda19",
    x: "https://x.com/ashish19n",
  },
  announcement: {
    text: "Early access is open. Local-first, no account.",
    linkLabel: "See how it works",
    href: "/#how",
  },
  pricing: {
    plan: "Early access",
    price: "Free",
    line: "Free while we are in early access. A paid plan comes later, and early users hear first.",
    features: [
      "Every session's changes in one review",
      "Related files grouped, with the reason",
      "Two agents editing one file, flagged",
      "Risk rules for secrets, tests and pushes",
      "Revert with an automatic backup",
      "Local only: no account, no telemetry",
    ],
  },
} as const;

export const siteUrl: string =
  site.url ||
  (process.env.VERCEL_PROJECT_PRODUCTION_URL
    ? `https://${process.env.VERCEL_PROJECT_PRODUCTION_URL}`
    : "http://localhost:3000");

export const navLinks = [
  { label: "Features", href: "/#features" },
  { label: "Review", href: "/#review" },
  { label: "How it works", href: "/#how" },
  { label: "Pricing", href: "/#pricing" },
  { label: "FAQ", href: "/#faq" },
] as const;
