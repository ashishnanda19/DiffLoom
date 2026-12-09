import { site } from "./site.config";

export const faq: { q: string; a: string }[] = [
  {
    q: "What does Diffloom do?",
    a: "It is a Mac menu bar app, still in development, that collects what your coding agents changed, groups related changes into one review, and flags the risky or conflicting ones.",
  },
  {
    q: "Which agents does it work with?",
    a: "Claude Code and Codex. Both report what they do through their hooks.",
  },
  {
    q: "How does it know what my agents changed?",
    a: "Through hooks, the small commands an agent runs when a session starts, edits a file or stops. Diffloom records which session touched which file and asks git for the diffs.",
  },
  {
    q: "Does it see or upload my code?",
    a: "It reads your repositories on your Mac to build the diffs and uploads nothing on its own. The one exception is the optional AI review, which sends one group's diff when you click. Your agents still talk to their own providers as they do today.",
  },
  {
    q: "Can it change my files?",
    a: "Only when you ask. Reverting a file or a hunk saves a backup first. Connecting an agent edits its settings file, after showing you the exact change and keeping a copy.",
  },
  {
    q: "Do I need a MacBook with a notch?",
    a: "No. It lives in the menu bar, so any Mac that runs a supported macOS works.",
  },
  {
    q: "Is it useful with a single agent?",
    a: "Yes. You see exactly what it touched, and get a flag when it skips a test, changes a .env file or runs git push.",
  },
  {
    q: "Can I turn the AI review off?",
    a: "It is off by default. Nothing is sent unless you turn it on and click to review a group.",
  },
  {
    q: "macOS says it cannot verify Diffloom. How do I open it?",
    a: "Diffloom is not notarized by Apple yet, so macOS warns the first time you open it. Click Done, open System Settings, then Privacy & Security, scroll to Security and click Open Anyway next to the Diffloom message, then confirm. On macOS 14 you can right-click the app and choose Open instead. You only do this once per download.",
  },
  {
    q: "Which macOS version do I need?",
    a: `${site.requirement}.`,
  },
];
