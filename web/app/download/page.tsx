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

function Ready({ url }: { url: string }) {
  return (
    <>
      <h1 className="display mt-6 text-[clamp(34px,5vw,52px)]">Download {site.name}</h1>
      <p className="mt-4 text-[16px] text-muted">Needs {site.requirement}.</p>
      <a href={url} className="btn btn-primary mt-8">
        <DownloadIcon size={17} />
        Download
      </a>
      <h2 className="mt-10 text-[18px] font-semibold">First open</h2>
      <ol className="mt-3 list-decimal space-y-2 pl-5 text-left text-[15px] leading-7 text-muted">
        {firstOpen.map((step) => (
          <li key={step}>{step}</li>
        ))}
      </ol>
    </>
  );
}

function NotReady() {
  return (
    <>
      <h1 className="display mt-6 text-[clamp(34px,5vw,52px)]">The first build is not ready yet</h1>
      <p className="mx-auto mt-4 max-w-[34rem] text-[16px] leading-7 text-muted">
        {site.name} is still being built, so there is no file to download. Leave your address and you will hear when there is. It
        will need {site.requirement}.
      </p>
      <div className="text-left">
        <DownloadForm contact={site.contactEmail} />
      </div>
      <p className="mt-6 text-[14px] text-muted">
        Or write directly to{" "}
        <a href={`mailto:${site.contactEmail}`} className="inline-block py-1 font-semibold break-all text-ink underline">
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
      <div className="card px-5 py-10 text-center sm:px-12 sm:py-14">
        <span className="cloud-float inline-block rounded-[18px] shadow-chip">
          <LogoMark size={64} />
        </span>
        {url ? <Ready url={url} /> : <NotReady />}
      </div>
      </div>
    </div>
  );
}
