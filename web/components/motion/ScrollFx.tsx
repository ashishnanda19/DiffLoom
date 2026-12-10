"use client";

import { usePathname } from "next/navigation";
import { useEffect } from "react";

const clamp = (n: number, lo = 0, hi = 1) => Math.min(hi, Math.max(lo, n));

/**
 * Page-wide pointer and scroll effects, driven by data attributes so views stay plain:
 *  - .spot            a light that follows the pointer (--mx, --my) inside any card
 *  - [data-tilt]      a gentle 3D lean towards the pointer (--rx, --ry)
 *  - [data-scrub]     --p goes 0 to 1 as the element rises into view
 *  - [data-parallax]  --py moves with scroll, scaled by the attribute
 *  - [data-seam]      (set on the home page's sections, or by hand) --in and --out (0 to 1): the section dissolves in on the way up, and out as it leaves
 *  - html --cx, --cy  the pointer, for the glow that trails it in the hero
 * Without script, or with reduced motion, none of this runs and every element rests finished.
 */
export function ScrollFx() {
  const path = usePathname();
  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    const root = document.documentElement;
    const off = () => root.dataset.motion === "off";

    let tiltEl: HTMLElement | null = null;
    const move = (event: PointerEvent) => {
      if (off() || event.pointerType === "touch") return;
      root.style.setProperty("--cx", `${event.clientX}px`);
      root.style.setProperty("--cy", `${event.clientY}px`);
      const target = event.target as HTMLElement | null;
      const spot = target?.closest<HTMLElement>(".spot");
      if (spot) {
        const box = spot.getBoundingClientRect();
        spot.style.setProperty("--mx", `${event.clientX - box.left}px`);
        spot.style.setProperty("--my", `${event.clientY - box.top}px`);
      }
      const tilt = target?.closest<HTMLElement>("[data-tilt]") ?? null;
      if (tiltEl && tiltEl !== tilt) reset(tiltEl);
      tiltEl = tilt;
      if (tilt) {
        const box = tilt.getBoundingClientRect();
        const x = (event.clientX - box.left) / box.width - 0.5;
        const y = (event.clientY - box.top) / box.height - 0.5;
        tilt.style.setProperty("--rx", `${(-y * 5).toFixed(2)}deg`);
        tilt.style.setProperty("--ry", `${(x * 6).toFixed(2)}deg`);
        tilt.dataset.tilting = "true";
      }
    };
    const reset = (el: HTMLElement) => {
      el.style.setProperty("--rx", "0deg");
      el.style.setProperty("--ry", "0deg");
      delete el.dataset.tilting;
    };
    const leave = () => {
      if (tiltEl) reset(tiltEl);
      tiltEl = null;
    };

    const scrubs = Array.from(document.querySelectorAll<HTMLElement>("[data-scrub]"));
    const shifts = Array.from(document.querySelectorAll<HTMLElement>("[data-parallax]"));
    const home = Array.from(document.querySelectorAll<HTMLElement>("main > section")).slice(1);
    // Hand-marked blocks that already show on arrival stay sharp; only what lies below the fold dissolves in.
    const marked = Array.from(document.querySelectorAll<HTMLElement>("main [data-seam]")).filter(
      (el) => !home.includes(el) && el.getBoundingClientRect().top > window.innerHeight * 0.9,
    );
    const seams = [...home, ...marked];
    for (const el of home) el.dataset.seam = "";
    let frame = 0;
    const paint = () => {
      frame = 0;
      if (off()) return;
      const vh = window.innerHeight;
      for (const el of scrubs) {
        const box = el.getBoundingClientRect();
        if (box.bottom < -100 || box.top > vh + 100) continue;
        el.style.setProperty("--p", clamp((vh - box.top) / (vh * 0.75)).toFixed(3));
      }
      for (const el of seams) {
        const box = el.getBoundingClientRect();
        el.style.setProperty("--in", clamp((vh - box.top) / (vh * 0.65)).toFixed(3));
        el.style.setProperty("--out", clamp(1 - box.bottom / (vh * 0.5)).toFixed(3));
      }
      for (const el of shifts) {
        const box = el.getBoundingClientRect();
        if (box.bottom < -300 || box.top > vh + 300) continue;
        const speed = Number(el.dataset.parallax) || 0;
        el.style.setProperty("--py", `${((box.top + box.height / 2 - vh / 2) * speed).toFixed(1)}px`);
      }
    };
    const queue = () => {
      if (!frame) frame = requestAnimationFrame(paint);
    };

    paint();
    window.addEventListener("scroll", queue, { passive: true });
    window.addEventListener("resize", queue);
    document.addEventListener("pointermove", move, { passive: true });
    document.addEventListener("pointerleave", leave);
    return () => {
      window.removeEventListener("scroll", queue);
      window.removeEventListener("resize", queue);
      document.removeEventListener("pointermove", move);
      document.removeEventListener("pointerleave", leave);
      cancelAnimationFrame(frame);
    };
  }, [path]);

  return null;
}
