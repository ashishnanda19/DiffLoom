"use client";

import { useState, type CSSProperties } from "react";
import { Motion } from "../motion/Motion";
import { AgentLogo } from "../ui/AgentLogo";
import { CheckIcon } from "../ui/icons";
import { Tag } from "../ui/Tag";

const local = ["Your code and diffs", "Your prompts", "Session history", "Everything the app stores"];

/** Flip AI review on to see the one thing that would leave the Mac, and where it goes. */
export function PrivacyDiagram() {
  const [on, setOn] = useState(false);

  return (
    <div className="grid items-stretch md:grid-cols-[1fr_168px_1fr]">
      <div className="orbit-ring">
        <div className="glow card relative h-full p-6 sm:p-8">
          <h3 className="text-[19px] font-semibold tracking-[-0.015em]">Stays on your Mac</h3>
          <ul className="mt-5 space-y-3.5 text-[15.5px]">
            {local.map((item, i) => (
              <li key={item} style={{ "--i": i } as CSSProperties} className="priv-li flex items-center gap-3">
                <span className="grid size-6 shrink-0 place-items-center rounded-full bg-ink text-white">
                  <CheckIcon size={14} />
                </span>
                {item}
              </li>
            ))}
          </ul>
        </div>
      </div>

      <Motion className="flex flex-col items-center justify-center gap-3 py-4 md:py-0">
        <button
          type="button"
          role="switch"
          aria-checked={on}
          onClick={() => setOn((value) => !value)}
          className="flex min-h-11 cursor-pointer items-center gap-2.5 rounded-full border border-line bg-surface py-1.5 pr-1.5 pl-4 text-[13px] font-semibold shadow-chip"
        >
          AI review
          <span aria-hidden="true" className={`flex h-7 w-12 items-center rounded-full p-1 transition-colors duration-300 ${on ? "bg-accent" : "bg-[#c9cddb]"}`}>
            <span className={`size-5 rounded-full bg-white shadow transition-transform duration-300 ${on ? "translate-x-5" : ""}`} />
          </span>
        </button>
        <span aria-hidden="true" className="relative block h-12 w-0.5 md:h-0.5 md:w-full">
          <span className={`absolute inset-0 transition-colors duration-300 ${on ? "bg-accent" : "bg-[#c9cddb]"}`} />
          <span data-side="left" className={`wire-end ${on ? "bg-accent" : "bg-[#c9cddb]"}`} />
          <span data-side="right" className={`wire-end ${on ? "bg-accent" : "bg-[#c9cddb]"}`} />
          {on ? (
            <span className="send-packet absolute rounded-full bg-accent px-2 py-0.5 text-[10.5px] font-semibold whitespace-nowrap text-white shadow-chip">1 diff</span>
          ) : null}
        </span>
        <p aria-live="polite" className="max-w-[26ch] px-2 text-center text-balance text-[12.5px] leading-5 text-muted">
          {on ? "One group's diff leaves, when you click." : "Nothing leaves your Mac."}
        </p>
      </Motion>

      <div className={`rounded-card border p-6 transition-[background-color,border-color,box-shadow] duration-500 sm:p-8 ${on ? "border-accent/60 bg-tint shadow-[0_24px_60px_rgba(79,70,229,0.18)]" : "border-accent/20 bg-tint/60"}`}>
        <h3 className="flex flex-wrap items-center gap-2.5 text-[19px] font-semibold tracking-[-0.015em]">
          Only if you choose <Tag className="!bg-surface">Optional</Tag>
        </h3>
        <p className="mt-5 text-[15.5px] leading-7">AI review sends one group&apos;s diff through your own Claude Code login, when you click.</p>
        <p className="mt-4 text-[14px] text-muted">Off by default.</p>
        <p className={`mt-5 inline-flex items-center gap-2 rounded-full bg-surface px-3.5 py-2 text-[13px] font-semibold transition-opacity duration-500 ${on ? "" : "text-muted"}`}>
          <AgentLogo agent="Claude Code" size={16} className={on ? "" : "grayscale"} />
          Claude, with your login
        </p>
      </div>
    </div>
  );
}
