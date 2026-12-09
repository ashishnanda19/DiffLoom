import type { Metadata } from "next";
import { LegalPage, type LegalSection } from "@/components/site/LegalPage";
import { site } from "@/lib/site.config";

export const metadata: Metadata = {
  title: "Terms",
  description: `Plain-English draft terms for ${site.name}.`,
  alternates: { canonical: "/terms" },
};

const sections: LegalSection[] = [
  {
    title: "Early access",
    body: (
      <p>
        {site.name} is early-access software, still in development. It can change, break or be withdrawn. Builds are not yet
        notarized by Apple, so macOS asks you to approve the first launch.
      </p>
    ),
  },
  {
    title: "Your code is yours",
    body: (
      <p>
        Nothing about using the app gives us any right to your code. It stays on your Mac, except for what you choose to send
        in the optional AI review, which the Privacy page lists.
      </p>
    ),
  },
  {
    title: "What the app can change",
    body: (
      <>
        <p>The app changes things only when you click for it, and only these:</p>
        <ul className="list-disc space-y-1.5 pl-5">
          <li>
            Your code, when you revert a file or a hunk. It saves a copy first, and you can undo the revert.
          </li>
          <li>
            Claude Code&apos;s and Codex&apos;s settings files, to connect or disconnect them. It shows you the exact change
            and keeps a backup copy before it writes.
          </li>
          <li>
            Its own helper script in <span className="font-mono text-[14px]">~/.diffloom/bin</span> and its own data folder.
            Uninstall removes them.
          </li>
          <li>
            Terminal, when you use &ldquo;Copy, then resume&hellip; in Terminal&rdquo; on a Claude Code session: it opens a
            window and runs <span className="font-mono text-[14px]">claude --resume</span> there. macOS asks you first.
          </li>
          <li>Your clipboard, when you copy a send-back prompt.</li>
          <li>Your login items, if you turn on &ldquo;Open Diffloom when I log in&rdquo;.</li>
          <li>
            Claude Code, run in the background with your own login, if you use AI review. It counts as your own use of
            Claude.
          </li>
        </ul>
        <p>
          Keep your own version control and backups as well. A review tool can miss problems, so you remain responsible for what
          you ship.
        </p>
      </>
    ),
  },
  {
    title: "No warranty",
    body: (
      <p>
        The app is provided as it is, without warranty. To the extent the law allows, we are not liable for lost data, lost
        work or other damage from using it.
      </p>
    ),
  },
  {
    title: "Contact",
    body: (
      <p>
        {site.owner},{" "}
        <a href={`mailto:${site.contactEmail}`} className="break-all text-ink underline">
          {site.contactEmail}
        </a>
      </p>
    ),
  },
];

export default function TermsPage() {
  return <LegalPage title="Terms" sections={sections} />;
}
