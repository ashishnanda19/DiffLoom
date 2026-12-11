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
    /** Plus and Pro cannot be bought yet, so the page says so (SPEC A13). */
    note: "Early access: everything in the app today is free. Plus and Pro start later, and early users hear first.",
    plans: [
      {
        name: "Free",
        price: "$0",
        period: "forever",
        line: "See what changed, and what is risky.",
        lead: "",
        soon: false,
        features: [
          "Claude Code and Codex in one review",
          "Related changes grouped, with the reason",
          "Two agents editing one file, flagged",
          "Risk rules for secrets, tests and pushes",
          "Approve or revert, with an automatic backup",
          "Up to 2 agents at once, last 24 hours",
          "Local only: no account, no telemetry",
        ],
      },
      {
        name: "Plus",
        price: "$9",
        period: "/ month",
        line: "No limits, and fix things fast.",
        lead: "Everything in Free, plus",
        soon: true,
        features: [
          "Unlimited agents and projects",
          "Send back a fix prompt, or resume in Terminal",
          "Undo one part of a file, not the whole file",
          "Alerts when work is ready or needs you",
          "Your own risk rules",
          "30 days of history",
        ],
      },
      {
        name: "Pro",
        price: "$19",
        period: "/ month",
        line: "An AI reviewer on top.",
        lead: "Everything in Plus, plus",
        soon: true,
        features: [
          "AI review: catches logic bugs that rules miss",
          "Runs on your own Claude login",
          "Search and export past reviews",
          "New features first",
          "Priority support",
        ],
      },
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
