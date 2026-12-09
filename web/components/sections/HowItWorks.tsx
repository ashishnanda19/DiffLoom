import type { CSSProperties, ReactNode } from "react";
import { site } from "@/lib/site.config";
import { AgentLogo } from "../ui/AgentLogo";
import { ArrowRightIcon } from "../ui/icons";
import { Motion } from "../motion/Motion";
import { LogoMark } from "../ui/Logo";
import { Ambient } from "./Ambient";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";

function InstallMock() {
  return (
    <div className="flex items-center gap-4">
      <span className="flex flex-col items-center gap-1.5">
        <span className="relative size-[60px] rounded-[18px] border border-dashed border-line">
          <span className="install-drag absolute inset-0 z-10 rounded-[18px] shadow-chip">
            <LogoMark size={60} />
          </span>
        </span>
        <span className="text-[11px] font-medium">Diffloom</span>
      </span>
      <ArrowRightIcon size={26} className="mb-5 text-muted" />
      <span className="flex flex-col items-center gap-1.5">
        <svg width="66" height="60" viewBox="0 0 66 60" className="install-folder">
          <path d="M4 14a6 6 0 0 1 6-6h14l6 7h26a6 6 0 0 1 6 6v27a6 6 0 0 1-6 6H10a6 6 0 0 1-6-6z" fill="#c9ceff" />
          <path d="M4 24h58v24a6 6 0 0 1-6 6H10a6 6 0 0 1-6-6z" fill="#a5acf8" />
        </svg>
        <span className="text-[11px] font-medium">Applications</span>
      </span>
    </div>
  );
}

function ConnectMock() {
  return (
    <ul className="w-full space-y-2">
      <li className="flex items-center gap-2 rounded-[12px] border border-line bg-surface px-2.5 py-3 text-[13px] font-semibold whitespace-nowrap shadow-chip lg:gap-2.5 lg:px-3">
        <AgentLogo agent="Claude Code" />
        Claude Code
        <span className="relative ml-auto h-4 w-[66px] text-right text-[11.5px] leading-4">
          <span className="fx-wait absolute inset-0 text-muted">Connecting</span>
          <span className="fx-after absolute inset-0 text-green-ink">Connected</span>
        </span>
      </li>
      <li className="flex items-center gap-2 rounded-[12px] border border-line bg-surface px-2.5 py-3 text-[13px] font-semibold whitespace-nowrap shadow-chip lg:gap-2.5 lg:px-3">
        <AgentLogo agent="Codex" />
        Codex
        <span className="relative ml-auto h-4 w-[66px] text-right text-[11.5px] leading-4">
          <span className="fx-wait absolute inset-0 text-muted">Connecting</span>
          <span className="fx-after absolute inset-0 text-green-ink">Connected</span>
        </span>
      </li>
    </ul>
  );
}

function NotifyMock() {
  return (
    <div className="fx-side flex w-full items-start gap-3 rounded-panel border border-line bg-surface p-3.5 shadow-chip">
      <span className="relative shrink-0">
        <LogoMark size={34} />
      </span>
      <div className="min-w-0 flex-1">
        <p className="flex justify-between text-[11px] text-muted">
          <span>Diffloom</span>
          <span>now</span>
        </p>
        <p className="text-[13px] leading-5 font-semibold">Coupon feature is ready for review</p>
        <p className="text-[12px] text-muted">3 sessions · 7 files</p>
      </div>
    </div>
  );
}

const steps: { title: string; note?: string; mock: ReactNode }[] = [
  { title: "Download and open", note: `${site.buildStatus}.`, mock: <InstallMock /> },
  { title: "Connect your agents", note: "You see the exact change before anything is written.", mock: <ConnectMock /> },
  { title: "Review once", note: "One notification when a group is ready.", mock: <NotifyMock /> },
];

export function HowItWorks() {
  return (
    <section id="how" aria-labelledby="how-title" className="section relative isolate">
      <Ambient side="left" />
      <div className="shell">
        <SectionHeading id="how-title" eyebrow="How it works" first="Two minutes to set up." second="Then it just collects." />
        <Reveal className="mb-5 hidden md:block">
          <div aria-hidden="true" className="relative mx-[16.66%] h-3">
            <span className="step-line absolute inset-x-0 top-[5px] h-0.5 bg-accent/30" />
            <Motion className="absolute inset-0">
              <span className="step-runner absolute top-0 size-3 -translate-x-1/2 rounded-full bg-accent shadow-[0_0_12px_4px_rgba(79,70,229,0.45)]" />
            </Motion>
            {[0, 50, 100].map((left, i) => (
              <span key={left} style={{ left: `${left}%`, "--i": i } as CSSProperties} className="absolute top-0 size-3 -translate-x-1/2">
                <span className="step-node absolute inset-0 rounded-full border-2 border-accent bg-accent" />
                <span className="step-stub absolute top-3 left-1/2 h-5 w-0.5 -translate-x-1/2 bg-accent/40" />
              </span>
            ))}
          </div>
        </Reveal>
        <ol className="grid gap-3 md:grid-cols-3">
          {steps.map((step, i) => (
            <li key={step.title}>
              <Reveal className="h-full" delay={i * 160}>
                <div className="spot card flex h-full flex-col p-2">
                  <div aria-hidden="true" className="h-[168px] overflow-hidden rounded-panel bg-bg">
                    <Motion className="flex h-full items-center justify-center px-4 md:px-2 lg:px-4">{step.mock}</Motion>
                  </div>
                  <div className="px-3.5 pt-4 pb-3">
                    <h3 className="flex items-center gap-3 text-[17px] font-semibold tracking-[-0.01em]">
                      <span className="grid size-7 shrink-0 place-items-center rounded-full bg-tint text-[13px] font-bold text-accent">{i + 1}</span>
                      {step.title}
                    </h3>
                    {step.note ? <p className="mt-2 text-[14.5px] leading-6 text-muted">{step.note}</p> : null}
                  </div>
                </div>
              </Reveal>
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}
