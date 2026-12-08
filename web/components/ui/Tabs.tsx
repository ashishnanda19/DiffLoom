"use client";

import { useRef, useState, type KeyboardEvent, type ReactNode } from "react";

export type TabItem = { id: string; label: string; caption: string; panel: ReactNode };

/**
 * Tabs with arrow, Home and End keys. Panels share one grid cell, so the height stays
 * steady and switching cross-fades.
 */
export function Tabs({ items, label }: { items: TabItem[]; label: string }) {
  const [active, setActive] = useState(0);
  const buttons = useRef<(HTMLButtonElement | null)[]>([]);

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
    setActive(next);
    buttons.current[next]?.focus();
  }

  return (
    <div>
      <div role="tablist" aria-label={label} onKeyDown={onKeyDown} className="mx-auto mb-7 flex w-fit max-w-full gap-1 rounded-full border border-line bg-[#eceef5] p-1">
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
            onClick={() => setActive(i)}
            className={`min-h-10 cursor-pointer rounded-full px-3.5 text-[14px] font-semibold transition-colors sm:px-5 ${i === active ? "bg-surface text-ink shadow-chip" : "text-muted hover:text-ink"}`}
          >
            {item.label}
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
            className={`col-start-1 row-start-1 min-w-0 rounded-card transition-[opacity,visibility] duration-300 ${i === active ? "visible opacity-100" : "invisible opacity-0"}`}
          >
            {item.panel}
          </div>
        ))}
      </div>
      <p aria-live="polite" className="mx-auto mt-5 max-w-[44rem] text-center text-[15px] text-muted">
        {items[active].caption}
      </p>
    </div>
  );
}
