import { site } from "@/lib/site.config";
import { HeroBackdrop } from "./HeroBackdrop";
import { HeroDemo } from "../mockups/hero/HeroDemo";
import { AgentLogo } from "../ui/AgentLogo";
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
    <section aria-labelledby="hero-title" className="relative isolate pt-8 md:pt-12">
      <HeroBackdrop />
      <div className="shell text-center">
        <p className="inline-flex flex-wrap items-center justify-center gap-x-2 gap-y-1 rounded-[22px] border border-line bg-surface px-4 py-2 text-[13.5px] text-muted shadow-chip">
          Built for
          <span className="inline-flex items-center gap-1.5 font-semibold text-ink">
            <AgentLogo agent="Claude Code" size={17} />
            Claude Code
          </span>
          and
          <span className="inline-flex items-center gap-1.5 font-semibold text-ink">
            <AgentLogo agent="Codex" size={22} />
            Codex
          </span>
          <Tag>Codex soon</Tag>
        </p>
        <h1 id="hero-title" className="display mt-6 text-[clamp(48px,8vw,96px)]">
          Your agents wrote it.{" "}
          <span className="serif-line">
            Review it{" "}
            <span className="relative inline-block">
              once.
              <svg aria-hidden="true" viewBox="0 0 200 24" preserveAspectRatio="none" className="absolute -bottom-1 left-0 h-[0.2em] w-full" fill="none">
                <path className="underline-draw" pathLength={1} d="M3 17C45 6 120 3 197 11" stroke="#4f46e5" strokeWidth="5" strokeLinecap="round" />
              </svg>
            </span>
          </span>
        </h1>
        <p className="mx-auto mt-6 max-w-[36rem] text-[17px] leading-7 text-pretty text-muted md:text-[18px]">
          Diffloom lives in your Mac&apos;s menu bar. It gathers what your coding agents changed, groups the pieces that belong
          together, and flags what needs a second look.
        </p>
        <div className="mt-8 flex flex-wrap items-center justify-center gap-3">
          <DownloadButton />
          <a href="#how" className="btn btn-secondary btn-tall">
            See how it works
          </a>
        </div>
        <p className="mt-4 text-[13px] text-muted">
          {site.requirement} · {site.buildStatus}
        </p>
      </div>

      <div className="shell mt-12 md:mt-14">
        <HeroDemo />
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
