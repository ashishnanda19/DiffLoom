import type { ReactNode } from "react";
import { site } from "@/lib/site.config";
import { AgentLogo } from "../ui/AgentLogo";
import { ArrowRightIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tag } from "../ui/Tag";

function InstallMock() {
  return (
    <div className="flex items-center gap-4">
      <span className="flex flex-col items-center gap-1.5">
        <span className="rounded-[18px] shadow-chip">
          <LogoMark size={60} />
        </span>
        <span className="text-[11px] font-medium">Diffloom</span>
      </span>
      <ArrowRightIcon size={26} className="mb-5 text-muted" />
      <span className="flex flex-col items-center gap-1.5">
        <svg width="66" height="60" viewBox="0 0 66 60">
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
        <span className="ml-auto text-[11.5px] text-green-ink">Connected</span>
      </li>
      <li className="flex items-center gap-2.5 rounded-[12px] border border-line bg-surface px-3 py-3 text-[13px] font-semibold text-muted">
        <AgentLogo agent="Codex" className="opacity-60" />
        Codex
        <Tag className="ml-auto">Soon</Tag>
      </li>
    </ul>
  );
}

function NotifyMock() {
  return (
    <div className="flex w-full items-start gap-3 rounded-panel border border-line bg-surface p-3.5 shadow-chip">
      <LogoMark size={34} />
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
    <section id="how" aria-labelledby="how-title" className="section">
      <div className="shell">
        <SectionHeading id="how-title" eyebrow="How it works" first="Two minutes to set up." second="Then it just collects." />
        <ol className="grid gap-3 md:grid-cols-3">
          {steps.map((step, i) => (
            <li key={step.title}>
              <Reveal className="h-full">
                <div className="card flex h-full flex-col p-2">
                  <div aria-hidden="true" className="flex h-[168px] items-center justify-center rounded-panel bg-bg px-4 md:px-2 lg:px-4">
                    {step.mock}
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
