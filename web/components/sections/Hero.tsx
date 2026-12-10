import type { CSSProperties } from "react";
import { site } from "@/lib/site.config";
import { HeroBackdrop } from "./HeroBackdrop";
import { PixelBot } from "../mascot/PixelBot";
import { HeroDemo } from "../mockups/hero/HeroDemo";
import { AgentLogo } from "../ui/AgentLogo";
import { DownloadButton } from "../ui/DownloadButton";
import { Words } from "../ui/Words";

const heroLines = ["Hi! I\u2019m Bit.", "I keep an eye on your agents.", "Psst. Watch the demo below.", "One review. Not five terminals."] as const;

const hd = (step: number) => ({ "--hd": `${step * 110}ms` }) as CSSProperties;

export function Hero() {
  return (
    <section aria-labelledby="hero-title" className="relative isolate pt-8 md:pt-12">
      <HeroBackdrop />
      <div style={hd(5)} className="hero-in absolute top-[300px] right-[max(24px,calc(50%-610px))] z-10 hidden xl:block">
        <PixelBot size={116} bubble="left" lines={heroLines} />
      </div>
      <div className="shell text-center">
        <p style={hd(0)} className="hero-in inline-flex flex-wrap items-center justify-center gap-x-2 gap-y-1 rounded-[22px] border border-line bg-surface px-4 py-2 text-[13.5px] text-muted shadow-chip">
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
        </p>
        <h1 id="hero-title" className="display hero-words mt-6 text-[clamp(48px,8vw,96px)]">
          <Words text="Your agents wrote it." />{" "}
          <span className="serif-line">
            <Words text="Review it" start={4} />{" "}
            <span className="relative inline-block">
              <Words text="once." start={6} />
              <svg aria-hidden="true" viewBox="0 0 200 24" preserveAspectRatio="none" className="absolute -bottom-1 left-0 h-[0.2em] w-full" fill="none">
                <path className="underline-draw" pathLength={1} d="M3 17C45 6 120 3 197 11" stroke="#4f46e5" strokeWidth="5" strokeLinecap="round" />
              </svg>
            </span>
          </span>
        </h1>
        <p style={hd(2)} className="hero-in mx-auto mt-6 max-w-[36rem] text-[17px] leading-7 text-pretty text-muted md:text-[18px]">
          Diffloom lives in your Mac&apos;s menu bar. It gathers what your coding agents changed, groups the pieces that belong
          together, and flags what needs a second look.
        </p>
        <div style={hd(3)} className="hero-in mt-8 flex flex-wrap items-center justify-center gap-3">
          <DownloadButton />
          <a href="#how" className="btn btn-secondary">
            See how it works
          </a>
        </div>
        <p style={hd(4)} className="hero-in mt-4 text-[13px] text-muted">
          {site.requirement} · {site.buildStatus}
        </p>
      </div>

      <div style={hd(5)} className="shell hero-in mt-12 md:mt-14">
        <div className="relative">
          <div data-scrub className="scrub">
            <HeroDemo />
          </div>
        </div>
      </div>
    </section>
  );
}
