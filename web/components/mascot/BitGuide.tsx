"use client";

import { usePathname } from "next/navigation";
import { useCallback, useEffect, useRef, useState } from "react";
import { BitBot } from "./BitBot";

/** What Bit says when each section reaches the middle of the screen. Only true things. */
const sectionLines: Record<string, string> = {
  "hero-title": "Hi, I’m Bit! Scroll and I’ll show you around.",
  "rules-title": "These rules flag risky changes for you.",
  "problem-title": "Lots of agents, lots of slices. Messy!",
  "features-title": "Related changes get grouped, with the reason.",
  "review-title": "Peek inside the review window!",
  "compare-title": "git diff shows one terminal at a time.",
  "how-title": "Setup takes about two minutes.",
  "privacy-title": "Your code never leaves your Mac.",
  "pricing-title": "It’s free during early access!",
  "faq-title": "Questions? Tap one to open it.",
  "cta-title": "Ready when you are!",
};
const pageLines: Record<string, string> = {
  "/download": "Follow the steps. I’ll wait right here!",
  "/privacy": "Plain words, no tricks.",
  "/terms": "Plain words, no tricks.",
};
const tapLines = ["Boop!", "Coin flip!", "Hehe, that tickles.", "Beep boop!", "Made of pixels!", "Again! Again!"];

const ART = 128; // the drawing's own width; everything else is scaled from it
const clamp = (n: number) => Math.min(1, Math.max(0, n));

/**
 * Bit starts beside the hero headline (wherever [data-bit-home] sits) and flies to the
 * bottom-left corner as you scroll, then stays as a guide on every page and screen size.
 * It takes each section's colour and says one line about it. Hover: it smiles and waves.
 * Tap: it flips like a coin and throws confetti. Decorative, so hidden from assistive tech.
 */
export function BitGuide() {
  const path = usePathname();
  const root = useRef<HTMLDivElement>(null);
  const flip = useRef<HTMLDivElement>(null);
  const burst = useRef<HTMLSpanElement>(null);
  const [text, setText] = useState("");
  const [talking, setTalking] = useState(false);
  const [happy, setHappy] = useState(false);
  const timer = useRef(0);
  const tap = useRef(0);

  const say = useCallback((line: string, ms = 3400) => {
    setText(line);
    setTalking(true);
    window.clearTimeout(timer.current);
    timer.current = window.setTimeout(() => setTalking(false), ms);
  }, []);

  const still = () =>
    window.matchMedia("(prefers-reduced-motion: reduce)").matches || document.documentElement.dataset.motion === "off";

  // Flight from the hero to the corner, and eyes that follow the pointer.
  useEffect(() => {
    const el = root.current;
    if (!el) return;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    let frame = 0;
    let px = -1;
    let py = -1;
    const place = () => {
      frame = 0;
      const vw = window.innerWidth;
      const vh = window.innerHeight;
      const small = vw < 640;
      const cs = small ? 54 : 74;
      const cx = small ? 14 : 24;
      const cy = vh - cs * 0.85 - (small ? 22 : 30);
      const home = document.querySelector<HTMLElement>("[data-bit-home]")?.getBoundingClientRect();
      const t = !reduced && home && home.width > 0 ? clamp(window.scrollY / (vh * 0.6)) : 1;
      const e = t * t * (3 - 2 * t);
      const hx = home?.left ?? cx;
      const hy = home?.top ?? cy;
      const hs = home?.width || cs;
      const x = hx + (cx - hx) * e;
      const y = hy + (cy - hy) * e - Math.sin(Math.PI * e) * 70;
      const s = hs + (cs - hs) * e;
      el.style.transform = `translate3d(${x.toFixed(1)}px, ${y.toFixed(1)}px, 0)`;
      el.style.setProperty("--size", `${s.toFixed(1)}px`);
      el.style.setProperty("--scale", (s / ART).toFixed(4));
      el.dataset.docked = e > 0.96 ? "true" : "false";
      if (px >= 0 && !reduced) {
        const dx = px - (x + s / 2);
        const dy = py - (y + s * 0.4);
        const len = Math.hypot(dx, dy) || 1;
        const reach = Math.min(1, len / 240);
        el.style.setProperty("--ex", ((dx / len) * reach * 1.4).toFixed(2));
        el.style.setProperty("--ey", ((dy / len) * reach * 1).toFixed(2));
      }
    };
    const queue = () => {
      if (!frame) frame = requestAnimationFrame(place);
    };
    const move = (event: PointerEvent) => {
      px = event.clientX;
      py = event.clientY;
      queue();
    };
    place();
    el.dataset.ready = "true";
    window.addEventListener("scroll", queue, { passive: true });
    window.addEventListener("resize", queue);
    window.addEventListener("pointermove", move, { passive: true });
    return () => {
      window.removeEventListener("scroll", queue);
      window.removeEventListener("resize", queue);
      window.removeEventListener("pointermove", move);
      cancelAnimationFrame(frame);
    };
  }, [path]);

  // Take on each section's colour and say a line about it.
  useEffect(() => {
    const el = root.current;
    if (!el) return;
    const sections = Array.from(document.querySelectorAll<HTMLElement>("main > section"));
    const greet = window.setTimeout(() => say(pageLines[path] ?? sectionLines["hero-title"]), 1200);
    let current: Element | null = null;
    const observer = new IntersectionObserver(
      (entries) => {
        const hit = entries.find((entry) => entry.isIntersecting)?.target as HTMLElement | undefined;
        if (!hit || hit === current) return;
        const first = current === null;
        current = hit;
        el.style.setProperty("--bot-pop", getComputedStyle(hit).getPropertyValue("--pop").trim() || "#8b5cf6");
        const line = sectionLines[hit.getAttribute("aria-labelledby") ?? ""];
        if (line && !first) {
          say(line);
          if (!still()) flip.current?.parentElement?.animate([{ translate: "0 0" }, { translate: "0 -18px" }, { translate: "0 0" }], { duration: 520, easing: "cubic-bezier(.34,1.56,.64,1)" });
        }
      },
      { rootMargin: "-45% 0px -50% 0px" },
    );
    sections.forEach((section) => observer.observe(section));
    return () => {
      observer.disconnect();
      window.clearTimeout(greet);
    };
  }, [path, say]);

  useEffect(() => {
    if (!happy) return;
    const t = window.setTimeout(() => setHappy(false), 1600);
    return () => window.clearTimeout(t);
  }, [happy]);

  const onTap = () => {
    say(tapLines[tap.current++ % tapLines.length], 2200);
    setHappy(true);
    if (still()) return;
    flip.current?.animate([{ transform: "rotateY(0deg)" }, { transform: "rotateY(360deg)" }], { duration: 760, easing: "cubic-bezier(.34,1.3,.64,1)" });
    burst.current?.querySelectorAll<HTMLElement>("i").forEach((bit, i) => {
      const angle = (i / 10) * Math.PI * 2;
      const far = 70 + (i % 3) * 22;
      bit.animate(
        [
          { opacity: 1, transform: "translate(0, 0) rotate(0deg) scale(1)" },
          { opacity: 0, transform: `translate(${Math.cos(angle) * far}px, ${Math.sin(angle) * far}px) rotate(${180 + i * 30}deg) scale(0.6)` },
        ],
        { duration: 900, easing: "cubic-bezier(.16,1,.3,1)" },
      );
    });
  };

  return (
    <div ref={root} aria-hidden="true" className="bit" data-talking={talking ? "" : undefined} data-happy={happy ? "" : undefined}>
      <span className="bit-bubble">{text}</span>
      <div
        className="bit-scale"
        onPointerEnter={(event) => {
          if (event.pointerType !== "touch" && !talking) say(path === "/" ? "Hover me, click me, I don’t mind!" : "Hi again!", 2000);
        }}
        onClick={onTap}
      >
        <span ref={burst} className="bit-burst">
          {Array.from({ length: 10 }, (_, i) => (
            <i key={i} style={{ background: ["var(--bot-pop)", "#ff7eb6", "#8be9ff", "#ffd84d"][i % 4] }} />
          ))}
        </span>
        <span className="bot-hearts">
          {[0, 1, 2].map((i) => (
            <svg key={i} viewBox="0 0 7 6" shapeRendering="crispEdges" className="bot-heart" style={{ ["--i" as string]: i }}>
              <path fill="#ff7eb6" d="M1 0h2v1h1V0h2v1h1v2H6v1H5v1H4v1H3V5H2V4H1V3H0V1h1z" />
            </svg>
          ))}
        </span>
        <div className="bot-float">
          <div ref={flip} className="bot-flip">
            <BitBot />
          </div>
        </div>
        <span className="bot-shadow" />
      </div>
    </div>
  );
}
