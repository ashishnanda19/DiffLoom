import type { Metadata } from "next";
import { LegalPage, type LegalSection } from "@/components/site/LegalPage";
import { site } from "@/lib/site.config";

export const metadata: Metadata = {
  title: "Privacy",
  description: `How ${site.name} and this website handle your data.`,
  alternates: { canonical: "/privacy" },
};

const sections: LegalSection[] = [
  {
    title: "The app",
    body: (
      <>
        <p>
          {site.name} runs on your Mac. It reads your repositories to build diffs and keeps what it learns on your Mac. There is
          no account and no telemetry. The app talks only to itself over 127.0.0.1, and it makes no other network connection
          unless you use the optional AI review below.
        </p>
        <p>This page was checked against version 0.1.0 of the app.</p>
      </>
    ),
  },
  {
    title: "What it stores, and for how long",
    body: (
      <>
        <p>
          Everything is in <span className="font-mono text-[14px]">~/Library/Application Support/Diffloom</span>, plus a small
          helper script in <span className="font-mono text-[14px]">~/.diffloom/bin</span>:
        </p>
        <ul className="list-disc space-y-1.5 pl-5">
          <li>
            Every event your agents report through their hooks, including your prompts and the details of each tool call.
          </li>
          <li>A database of sessions, the files they touched and your review marks.</li>
          <li>Full copies of files, made before each revert so that it can be undone.</li>
        </ul>
        <p>
          Events and sessions are deleted after 30 days. Revert backups are kept until you uninstall. &ldquo;Uninstall
          Diffloom&hellip;&rdquo; in Preferences removes all of it, and takes its entries out of your agents&apos; settings
          files.
        </p>
      </>
    ),
  },
  {
    title: "Your agents",
    body: (
      <p>
        Claude Code and Codex still send your prompts and code to their own providers, as they do without {site.name}. That is
        between you and them. {site.name} only listens to what they report on your Mac.
      </p>
    ),
  },
  {
    title: "Optional AI review",
    body: (
      <>
        <p>
          It is off by default. If you turn it on and click it for a group, {site.name} runs Claude Code on your Mac, with your
          own login and no tools, and sends this to Anthropic under your own terms with them:
        </p>
        <ul className="list-disc space-y-1.5 pl-5">
          <li>the diffs of that group&apos;s text files;</li>
          <li>the group&apos;s name, its file names and which agent changed each file;</li>
          <li>the first 400 characters of the first prompt of each session in the group;</li>
          <li>the risk flags raised for the group.</li>
        </ul>
        <p>
          Binary files, and files that look like they hold secrets (such as <span className="font-mono text-[14px]">.env</span>{" "}
          files), are left out. That check is best effort: a secret written into an ordinary source file is still part of its
          diff and would be sent.
        </p>
      </>
    ),
  },
  {
    title: "This website",
    body: (
      <p>
        This website sets no cookies and runs no analytics. The company hosting it may keep ordinary server logs, such as IP
        address and time of request. The app file is downloaded from GitHub, which keeps its own logs under its own policy.
      </p>
    ),
  },
  {
    title: "Email",
    body: (
      <p>
        The email form on the download page only opens your own mail app with a draft. This website receives and stores nothing
        from it. If you write to us, we use your address to reply and to tell you about releases. Ask at any time and we will
        delete it. Contact:{" "}
        <a href={`mailto:${site.contactEmail}`} className="break-all text-ink underline">
          {site.contactEmail}
        </a>
      </p>
    ),
  },
];

export default function PrivacyPage() {
  return <LegalPage title="Privacy" sections={sections} />;
}
