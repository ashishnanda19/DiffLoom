import { site } from "@/lib/site.config";
import { DesktopScene } from "../mockups/DesktopScene";
import { DownloadButton } from "../ui/DownloadButton";
import { LaptopIcon, NoAccountIcon, NoSignalIcon } from "../ui/icons";
import { Tag } from "../ui/Tag";

const trust = [
  { label: "Runs on your Mac", Icon: LaptopIcon },
  { label: "No account needed", Icon: NoAccountIcon },
  { label: "No telemetry", Icon: NoSignalIcon },
];

export function Hero() {
  return (
    <section aria-labelledby="hero-title" className="pt-12 md:pt-16">
      <div className="shell text-center">
        <p className="inline-flex flex-wrap items-center justify-center gap-2 rounded-full border border-line bg-surface px-3.5 py-1.5 text-[13px] text-muted">
          Built for Claude Code and Codex
          <Tag>Codex soon</Tag>
        </p>
        <h1 id="hero-title" className="display mt-6 text-[clamp(48px,8vw,96px)]">
          Three agents wrote it. <span className="serif-line">Review it once.</span>
        </h1>
        <p className="mx-auto mt-6 max-w-[36rem] text-[17px] leading-7 text-pretty text-muted md:text-[18px]">
          Diffloom lives in your Mac&apos;s menu bar. It gathers what your coding agents changed, groups the pieces that belong
          together, and flags what needs a second look.
        </p>
        <div className="mt-8 flex flex-wrap justify-center gap-3">
          <DownloadButton />
          <a href="#how" className="btn btn-secondary">
            See how it works
          </a>
        </div>
        <p className="mt-4 text-[13px] text-muted">
          {site.requirement} · {site.buildStatus}
        </p>
      </div>

      <div className="shell mt-12 md:mt-14">
        <DesktopScene />
        <ul className="mt-7 flex flex-wrap items-center justify-center gap-x-10 gap-y-3 text-[14px] font-medium text-muted">
          {trust.map(({ label, Icon }) => (
            <li key={label} className="flex items-center gap-2">
              <Icon className="text-ink" />
              {label}
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
