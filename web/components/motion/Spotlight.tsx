"use client";

import type { PointerEvent, ReactNode } from "react";

/** Gives every `.spot` card inside a soft light that follows the pointer. */
export function Spotlight({ children, className = "" }: { children: ReactNode; className?: string }) {
  function move(event: PointerEvent) {
    const card = (event.target as HTMLElement).closest<HTMLElement>(".spot");
    if (!card) return;
    const box = card.getBoundingClientRect();
    card.style.setProperty("--mx", `${event.clientX - box.left}px`);
    card.style.setProperty("--my", `${event.clientY - box.top}px`);
  }

  return (
    <div onPointerMove={move} className={className}>
      {children}
    </div>
  );
}
