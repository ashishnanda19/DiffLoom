"use client";

import { useEffect, useRef, useState, type CSSProperties, type KeyboardEvent, type ReactNode } from "react";
import { useInView, useMotion, useReducedMotion } from "../motion/motionStore";

/** What a panel may react to: whether it is shown, and whether it may move. */
export type PanelState = { active: boolean; moving: boolean };

export type TabItem = {
  id: string;
  label: string;
  caption: string;
  panel: ReactNode | ((state: PanelState) => ReactNode);
  /** How long this tab stays before the next, in milliseconds. */
  duration?: number;
};

const turn = 5000;

/**
 * Tabs with arrow, Home and End keys. Until the visitor touches them they turn over by
 * themselves. Panels share one grid cell, so the height stays steady.
 */
export function Tabs({ items, label }: { items: TabItem[]; label: string }) {
  const [active, setActive] = useState(0);
  const [auto, setAuto] = useState(true);
  const root = useRef<HTMLDivElement>(null);
  const buttons = useRef<(HTMLButtonElement | null)[]>([]);
  const inView = useInView(root, 0.35);
  const motionOn = useMotion();
  const reduced = useReducedMotion();
  const turning = auto && motionOn && !reduced && Boolean(inView);

  useEffect(() => {
    if (!turning) return;
    const timer = window.setTimeout(() => setActive((now) => (now + 1) % items.length), items[active].duration ?? turn);
    return () => window.clearTimeout(timer);
  }, [turning, active, items]);

  function choose(index: number) {
    setAuto(false);
    setActive(index);
  }

  function onKeyDown(event: KeyboardEvent) {
    const moves: Record<string, number> = {
      ArrowRight: (active + 1) % items.length,
      ArrowLeft: (active - 1 + items.length) % items.length,
      Home: 0,
      End: items.length - 1,
    };
    const next = moves[event.key];
    if (next === undefined) return;
    event.preventDefault();
    choose(next);
    buttons.current[next]?.focus();
  }

  return (
    <div ref={root} data-turning={turning}>
      <div
        role="tablist"
        aria-label={label}
        onKeyDown={onKeyDown}
        onFocus={() => setAuto(false)}
        className="mx-auto mb-7 flex w-fit max-w-full gap-1 rounded-full glass-pill border border-line p-1"
      >
        {items.map((item, i) => (
          <button
            key={item.id}
            ref={(el) => {
              buttons.current[i] = el;
            }}
            type="button"
            role="tab"
            id={`tab-${item.id}`}
            aria-selected={i === active}
            aria-controls={`panel-${item.id}`}
            tabIndex={i === active ? 0 : -1}
            onClick={() => choose(i)}
            className={`relative min-h-10 cursor-pointer overflow-hidden rounded-full px-3.5 text-[14px] font-semibold transition-colors sm:px-5 ${i === active ? "bg-surface text-ink shadow-chip" : "text-muted hover:text-ink"}`}
          >
            {item.label}
            {i === active && turning ? (
              <span aria-hidden="true" className="tab-fill absolute inset-x-3 bottom-1 h-0.5 rounded-full bg-accent" style={{ animationDuration: `${item.duration ?? turn}ms` } as CSSProperties} />
            ) : null}
          </button>
        ))}
      </div>
      <div className="grid">
        {items.map((item, i) => (
          <div
            key={item.id}
            role="tabpanel"
            id={`panel-${item.id}`}
            aria-labelledby={`tab-${item.id}`}
            tabIndex={i === active ? 0 : -1}
            data-active={i === active}
            className={`panel col-start-1 row-start-1 min-w-0 rounded-card ${i === active ? "visible opacity-100" : "invisible opacity-0"}`}
          >
            {typeof item.panel === "function" ? item.panel({ active: i === active, moving: motionOn && !reduced && Boolean(inView) }) : item.panel}
          </div>
        ))}
      </div>
      {/* Announced only when the visitor is the one changing it. */}
      <p aria-live={auto ? "off" : "polite"} className="mx-auto mt-5 max-w-[44rem] text-center text-[15px] text-muted">
        {items[active].caption}
      </p>
    </div>
  );
}
