import type { CSSProperties } from "react";
import { LogoMark } from "../ui/Logo";
import type { Agent } from "../ui/AgentLogo";

type Source = { x: number; y: number; agent: Agent; d: string };

const file: Record<Agent, string> = { "Claude Code": "/logos/claude.svg", Codex: "/logos/codex.png" };

/** Wide screens: three agents on each side, woven into the middle. */
const wide: Source[] = [
  { x: 60, y: 40, agent: "Claude Code", d: "M88 40 C 290 40, 330 130, 480 130" },
  { x: 30, y: 130, agent: "Codex", d: "M58 130 H 480" },
  { x: 60, y: 220, agent: "Claude Code", d: "M88 220 C 290 220, 330 130, 480 130" },
  { x: 980, y: 40, agent: "Codex", d: "M952 40 C 750 40, 710 130, 560 130" },
  { x: 1010, y: 130, agent: "Claude Code", d: "M982 130 H 560" },
  { x: 980, y: 220, agent: "Claude Code", d: "M952 220 C 750 220, 710 130, 560 130" },
];

/** Phones: three agents above, woven downwards. */
const narrow: Source[] = [
  { x: 50, y: 30, agent: "Claude Code", d: "M50 56 C 50 110, 170 90, 170 140" },
  { x: 170, y: 30, agent: "Codex", d: "M170 56 V 140" },
  { x: 290, y: 30, agent: "Claude Code", d: "M290 56 C 290 110, 170 90, 170 140" },
];

function Weave({ sources, viewBox, className }: { sources: Source[]; viewBox: string; className: string }) {
  return (
    <svg aria-hidden="true" viewBox={viewBox} fill="none" className={className}>
      {sources.map((source, i) => (
        <g key={source.d}>
          <path d={source.d} stroke="#4f46e5" strokeOpacity="0.2" strokeWidth="1.5" />
          <path
            d={source.d}
            pathLength={100}
            stroke="#6366f1"
            strokeWidth="3"
            strokeLinecap="round"
            className="thread-pulse"
            style={{ "--run": "2.6s", "--d": `${(i * 0.45) % 2.6}s` } as CSSProperties}
          />
          <g className="loom-float" style={{ animationDelay: `${i * -0.8}s` }}>
            <rect x={source.x - 25} y={source.y - 25} width="50" height="50" rx="15" fill="#ffffff" stroke="#e4e7ef" className="loom-tile" />
            <image href={file[source.agent]} x={source.x - 15} y={source.y - 15} width="30" height="30" />
          </g>
        </g>
      ))}
    </svg>
  );
}

/** The mark the threads run into. A component, so each copy gets its own gradient id. */
function Core() {
  return (
    <span className="relative grid place-items-center">
      <span className="loom-ring absolute size-[84px] rounded-[24px]" />
      <span className="loom-ring absolute size-[84px] rounded-[24px] [animation-delay:1.3s]" />
      <span className="relative rounded-[20px] shadow-[0_18px_44px_rgba(79,70,229,0.28)]">
        <LogoMark size={80} />
      </span>
    </span>
  );
}

/** Many agents' threads run into one place. */
export function LoomStage() {
  return (
    <>
      <div className="relative mx-auto hidden max-w-[1040px] md:block">
        <Weave sources={wide} viewBox="0 0 1040 260" className="block h-auto w-full" />
        <span className="absolute top-1/2 left-1/2 -translate-x-1/2 -translate-y-1/2"><Core /></span>
      </div>
      <div className="relative mx-auto max-w-[340px] md:hidden">
        <Weave sources={narrow} viewBox="0 0 340 180" className="block h-auto w-full" />
        <span className="absolute top-[78%] left-1/2 -translate-x-1/2 -translate-y-1/2"><Core /></span>
      </div>
    </>
  );
}
