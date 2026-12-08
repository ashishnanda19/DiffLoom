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
          {site.name} is designed to run entirely on your Mac. Your code, diffs, prompts and session history are read and stored
          locally. There is no account and no telemetry.
        </p>
        <p>The app is still in development. This page describes how it is meant to work and will be checked before release.</p>
      </>
    ),
  },
  {
    title: "Optional AI review",
    body: (
      <p>
        If you turn on AI review and click it for a group, that group&apos;s diff and labels are sent through your own Claude Code
        login to Anthropic, under your own terms with them. It is off by default.
      </p>
    ),
  },
  {
    title: "This website",
    body: (
      <p>
        This website sets no cookies and runs no analytics. The company hosting it may keep ordinary server logs, such as IP
        address and time of request.
      </p>
    ),
  },
  {
    title: "Email",
    body: (
      <p>
        If you write to us, we use your address to reply and to tell you about releases. Ask at any time and we will delete it.
        Contact:{" "}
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
