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
    body: <p>Nothing about using the app gives us any right to your code. It stays on your Mac.</p>,
  },
  {
    title: "Changes to your files",
    body: (
      <p>
        The app changes files only when you ask it to, for example to revert a change, and saves a backup first. Keep your own
        version control and backups as well. A review tool can miss problems, so you remain responsible for what you ship.
      </p>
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
