import type { Metadata } from "next";
import { DownloadForm } from "@/components/DownloadForm";
import { HeroBackdrop } from "@/components/sections/HeroBackdrop";
import { DownloadIcon } from "@/components/ui/icons";
import { LogoMark } from "@/components/ui/Logo";
import { site } from "@/lib/site.config";

export const metadata: Metadata = {
  title: "Download",
  description: `Download ${site.name} for Mac. Needs ${site.requirement}.`,
  alternates: { canonical: "/download" },
};

const firstOpen = [
  "Open the downloaded file and drag Diffloom into your Applications folder.",
  "Open Diffloom. Its icon appears in the menu bar.",
  "Connect Claude Code. You see the exact change to its settings before it is written.",
];

const openAnyway = [
  "Open Diffloom. When macOS shows the warning, click Done (not Move to Trash).",
  "Open System Settings, then Privacy & Security, and scroll down to Security.",
  "Next to \u201cDiffloom was blocked to protect your Mac\u201d, click Open Anyway.",
  "Confirm with your password or Touch ID, then click Open Anyway once more.",
];

function Ready({ url }: { url: string }) {
  return (
    <>
      <h1 className="display mt-6 text-[clamp(34px,5vw,52px)]">
        Download {site.name}
      </h1>
      <p className="mt-4 text-[16px] text-muted">Needs {site.requirement}.</p>
      <a href={url} className="btn btn-primary mt-8">
        <DownloadIcon size={17} />
        Download
      </a>
      <div data-seam>
        <h2 className="mt-10 text-[18px] font-semibold">First open</h2>
        <ol className="mt-3 list-decimal space-y-2 pl-5 text-left text-[15px] leading-7 text-muted">
          {firstOpen.map((step) => (
            <li key={step}>{step}</li>
          ))}
        </ol>
      </div>
      <div data-seam>
        <h2 className="mt-10 text-[18px] font-semibold">
          If macOS says it cannot verify Diffloom
        </h2>
        <p className="mt-3 text-left text-[15px] leading-7 text-muted">
          {site.name} is not notarized by Apple yet, so the first time you open
          it macOS shows a warning. This is expected. You approve it once and
          macOS remembers.
        </p>
        <ol className="mt-3 list-decimal space-y-2 pl-5 text-left text-[15px] leading-7 text-muted">
          {openAnyway.map((step) => (
            <li key={step}>{step}</li>
          ))}
        </ol>
        <p className="mt-3 text-left text-[15px] leading-7 text-muted">
          On macOS 14 you can instead right-click Diffloom in Applications and
          choose Open. Or run this in Terminal, only for a copy you downloaded
          from this page:
        </p>
        <pre className="mt-3 overflow-x-auto rounded-lg border border-line px-4 py-3 text-left font-mono text-[13px] leading-6">
          xattr -dr com.apple.quarantine /Applications/Diffloom.app
        </pre>
      </div>
    </>
  );
}

function NotReady() {
  return (
    <>
      <h1 className="display mt-6 text-[clamp(34px,5vw,52px)]">
        The first build is not ready yet
      </h1>
      <p className="mx-auto mt-4 max-w-[34rem] text-[16px] leading-7 text-muted">
        {site.name} is still being built, so there is no file to download. Leave
        your address and you will hear when there is. It will need{" "}
        {site.requirement}.
      </p>
      <div className="text-left">
        <DownloadForm contact={site.contactEmail} />
      </div>
      <p className="mt-6 text-[14px] text-muted">
        Or write directly to{" "}
        <a
          href={`mailto:${site.contactEmail}`}
          className="inline-block py-1 font-semibold break-all text-ink underline"
        >
          {site.contactEmail}
        </a>
      </p>
    </>
  );
}

export default function DownloadPage() {
  const url: string = site.downloadUrl;
  return (
    <div className="relative isolate">
      <HeroBackdrop />
      <div className="shell max-w-[720px] py-12 md:py-20">
        <div className="card hero-in px-5 py-10 text-center sm:px-12 sm:py-14">
          <span className="mark-float inline-block rounded-[18px] shadow-chip">
            <LogoMark size={64} />
          </span>
          {url ? <Ready url={url} /> : <NotReady />}
        </div>
      </div>
    </div>
  );
}
