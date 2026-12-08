"use client";

import { useEffect, useRef, type CSSProperties, type ReactNode } from "react";

type Props = { children: ReactNode; className?: string; from?: "up" | "left" | "right" | "scale"; delay?: number };

/** Moves into place once when scrolled into view. Without script, content just shows. */
export function Reveal({ children, className = "", from = "up", delay = 0 }: Props) {
  const ref = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    if (el.getBoundingClientRect().top < window.innerHeight) return;

    el.dataset.reveal = "pending";
    const observer = new IntersectionObserver(
      ([entry]) => {
        // Also reveal anything already scrolled past, e.g. after an anchor jump.
        if (!entry.isIntersecting && entry.boundingClientRect.top > 0) return;
        el.dataset.reveal = "done";
        observer.disconnect();
      },
      { rootMargin: "0px 0px -8% 0px" },
    );
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  return (
    <div ref={ref} data-from={from} style={{ "--reveal-delay": `${delay}ms` } as CSSProperties} className={className}>
      {children}
    </div>
  );
}
