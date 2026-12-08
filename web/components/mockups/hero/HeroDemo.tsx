"use client";

import { useRef } from "react";
import { sessions } from "@/lib/demo";
import { BatteryIcon, PauseIcon, PlayIcon, WifiIcon } from "../../ui/icons";
import { LogoMark } from "../../ui/Logo";
import { Collector } from "./Collector";
import "./demo.css";
import { Flights } from "./Flights";
import { ReviewSheet } from "./ReviewSheet";
import { SessionWindow } from "./SessionWindow";
import { at, beats, stepMs, steps } from "./timeline";
import { useTimeline } from "./useTimeline";

function MenuBar({ ready }: { ready: boolean }) {
  return (
    <div className="relative z-10 flex h-9 items-center justify-between bg-white/70 px-4 text-[12px] font-medium text-ink">
      <div className="flex gap-4">
        <span className="font-bold">Finder</span>
        <span className="hidden sm:inline">File</span>
        <span className="hidden sm:inline">Edit</span>
        <span className="hidden sm:inline">View</span>
        <span className="hidden md:inline">Window</span>
      </div>
      <div className="flex items-center gap-4">
        <span className="relative flex items-center">
          <LogoMark size={18} />
          <span className="absolute -top-1.5 -right-2.5 grid size-4 place-items-center rounded-full bg-ink text-[10px] font-bold text-white">
            {ready ? 1 : 0}
          </span>
        </span>
        <WifiIcon size={15} />
        <BatteryIcon size={17} />
        <span className="tabular-nums">Wed 9:41</span>
      </div>
    </div>
  );
}

/** The first screen's product walkthrough, with sample data. */
export function HeroDemo() {
  const stage = useRef<HTMLDivElement>(null);
  const { beat, loop, jumped, playing, running, jump, toggle } = useTimeline(stage);
  const step = beats[beat].step;

  return (
    <div>
      {/* Without script nothing can play, so show the finished review. */}
      <noscript>
        <style>{`.demo [data-show]{opacity:1!important;transform:none!important}.demo .demo-type{animation:none!important}.demo .demo-review,.demo [data-late],.demo-controls{display:none}`}</style>
      </noscript>
      <p className="sr-only">
        Walkthrough with sample data. {steps.map((item) => `${item.label}: ${item.text}`).join(" ")}
      </p>

      <div
        ref={stage}
        aria-hidden="true"
        data-testid="hero-demo"
        data-beat={beat}
        data-running={running}
        data-jumped={jumped}
        className="demo demo-wallpaper relative overflow-hidden rounded-[28px] border border-white/60 shadow-soft"
      >
        <MenuBar ready={beat >= at.grouped} />
        <div className="relative p-3 sm:p-5 lg:grid lg:h-[524px] lg:grid-cols-[minmax(0,1fr)_130px_400px] lg:px-7 lg:py-0">
          <div className="space-y-2 lg:space-y-[26px] lg:pt-[38px]">
            {sessions.map((session) => (
              <SessionWindow key={session.id} session={session} beat={beat} loop={loop} />
            ))}
          </div>
          <Flights beat={beat} loop={loop} jumped={jumped} />
          <div className="mx-auto max-w-[420px] lg:mx-0 lg:pt-4">
            <Collector beat={beat} />
          </div>
          <ReviewSheet beat={beat} />
        </div>
      </div>

      <div className="demo-controls mt-4" data-running={running}>
        <div className="flex items-start gap-3">
          <button
            type="button"
            onClick={toggle}
            aria-label={playing ? "Pause demo" : "Play demo"}
            className="grid size-11 shrink-0 cursor-pointer place-items-center rounded-full border border-line bg-surface shadow-chip hover:bg-tint"
          >
            {playing ? <PauseIcon size={18} /> : <PlayIcon size={18} />}
          </button>
          <ol className="grid flex-1 grid-cols-5 gap-1.5 sm:gap-3">
            {steps.map((item, i) => (
              <li key={item.label}>
                <button
                  type="button"
                  onClick={() => jump(i)}
                  aria-current={i === step ? "step" : undefined}
                  className={`block min-h-11 w-full cursor-pointer rounded-[10px] pt-1 text-left text-[13px] font-semibold ${i === step ? "text-ink" : "text-muted hover:text-ink"}`}
                >
                  <span className="block h-1 overflow-hidden rounded-full bg-[#d9dce8]">
                    <span
                      key={i === step ? `${loop}-run` : "still"}
                      style={i === step && !jumped ? { animationDuration: `${stepMs(i)}ms` } : undefined}
                      className={`block h-full origin-left bg-accent ${i === step && !jumped ? "demo-fill" : ""} ${i > step ? "scale-x-0" : ""}`}
                    />
                  </span>
                  <span className="mt-2 block max-md:sr-only">{item.label}</span>
                </button>
              </li>
            ))}
          </ol>
        </div>
        <p className="mx-auto mt-2 min-h-[3rem] max-w-[36rem] text-center text-[14.5px] leading-6 text-pretty text-muted">
          <span className="font-semibold text-ink">{steps[step].label}. </span>
          {steps[step].text}
        </p>
      </div>
      <p className="mt-1 text-center text-[12.5px] text-muted">Sample data. Codex support is coming soon.</p>
    </div>
  );
}
