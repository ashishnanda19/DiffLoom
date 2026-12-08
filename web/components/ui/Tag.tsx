import type { ReactNode } from "react";
import type { Tone } from "@/lib/demo";

const tones: Record<Tone, string> = {
  red: "bg-red-soft text-red-ink",
  amber: "bg-amber-soft text-amber-ink",
  green: "bg-green-soft text-green-ink",
  accent: "bg-tint text-accent",
  grey: "bg-line/70 text-muted",
};

const dots: Record<Tone, string> = {
  red: "bg-red",
  amber: "bg-amber",
  green: "bg-green",
  accent: "bg-accent",
  grey: "bg-[#9aa0b2]",
};

export function Tag({ tone = "accent", children, className = "" }: { tone?: Tone; children: ReactNode; className?: string }) {
  return (
    <span className={`inline-flex items-center rounded-full px-2 py-0.5 text-[11px] leading-4 font-semibold whitespace-nowrap ${tones[tone]} ${className}`}>
      {children}
    </span>
  );
}

export function Dot({ tone, className = "" }: { tone: Tone; className?: string }) {
  return <span aria-hidden="true" className={`inline-block size-2 shrink-0 rounded-full ${dots[tone]} ${className}`} />;
}
