"use client";

import { useCallback, useEffect, useRef, type CSSProperties } from "react";
import { INTRO_DONE, INTRO_KEY } from "../motion/motionStore";

const THREADS = 9;
/** How long the strips take to leave; matches the CSS in intro.css. */
const LEAVE_MS = 1500;
/** Give up and show the site if the video has not started, or not finished, by then. */
const START_MS = 4000;
const END_MS = 12000;

/**
 * Decides before first paint whether to play. Skipped after the first time in a tab, on
 * links to a section, and with reduced motion. The last timer frees the page if the app
 * script never arrives.
 */
const decide = `(function(){try{if(!location.hash&&!sessionStorage.getItem("${INTRO_KEY}")&&!matchMedia("(prefers-reduced-motion: reduce)").matches){var d=document.documentElement;d.dataset.intro="playing";setTimeout(function(){if(!d.dataset.introReady)delete d.dataset.intro},8000)}}catch(e){}})()`;

/** The hook video, shown over the home page, which then parts like threads on a loom. */
export function Intro() {
  const overlay = useRef<HTMLDivElement>(null);
  const video = useRef<HTMLVideoElement>(null);
  const skip = useRef<HTMLButtonElement>(null);
  const timers = useRef<number[]>([]);

  const free = useCallback(() => {
    document.querySelectorAll("[data-intro-inert]").forEach((el) => {
      el.removeAttribute("inert");
      el.removeAttribute("data-intro-inert");
    });
  }, []);

  const leave = useCallback(() => {
    const root = document.documentElement;
    if (root.dataset.intro !== "playing") return;
    timers.current.forEach(clearTimeout);
    sessionStorage.setItem(INTRO_KEY, "1");
    root.dataset.intro = "leaving";
    video.current?.pause();
    free();
    window.dispatchEvent(new Event(INTRO_DONE));
    timers.current = [window.setTimeout(() => delete root.dataset.intro, LEAVE_MS)];
  }, [free]);

  useEffect(() => {
    const root = document.documentElement;
    const v = video.current;
    if (root.dataset.intro !== "playing" || !v) return;
    root.dataset.introReady = "1";

    for (const el of document.querySelectorAll("body > :not(main, script), main > :not(script)")) {
      if (el === overlay.current || el.hasAttribute("inert")) continue;
      el.setAttribute("inert", "");
      el.setAttribute("data-intro-inert", "");
    }
    skip.current?.focus({ preventScroll: true });

    const started = () => clearTimeout(timers.current[0]);
    const key = (event: KeyboardEvent) => event.key === "Escape" && leave();
    timers.current = [window.setTimeout(leave, START_MS), window.setTimeout(leave, END_MS)];
    v.addEventListener("playing", started);
    v.addEventListener("ended", leave);
    window.addEventListener("keydown", key);

    // Sources are added here so that nobody who skips the intro downloads it.
    for (const type of ["webm", "mp4"]) {
      const source = document.createElement("source");
      source.src = `/video/intro.${type}`;
      source.type = `video/${type}`;
      v.append(source);
    }
    v.muted = true;
    v.load();
    v.play().catch(leave);

    return () => {
      timers.current.forEach(clearTimeout);
      v.removeEventListener("playing", started);
      v.removeEventListener("ended", leave);
      window.removeEventListener("keydown", key);
      v.replaceChildren();
      free();
    };
  }, [leave, free]);

  // Leaving the home page part way through must not leave the next page locked.
  useEffect(() => () => void delete document.documentElement.dataset.intro, []);

  return (
    <>
      <script dangerouslySetInnerHTML={{ __html: decide }} />
      <div ref={overlay} className="intro" role="region" aria-label="Diffloom introduction">
        <div aria-hidden="true" className="intro-threads">
          {Array.from({ length: THREADS }, (_, i) => (
            <span key={i} style={{ "--d": Math.abs(i - (THREADS - 1) / 2) } as CSSProperties} />
          ))}
        </div>
        <video ref={video} muted playsInline aria-hidden="true" className="intro-video" />
        <button ref={skip} type="button" onClick={leave} className="intro-skip">
          Skip intro
        </button>
      </div>
    </>
  );
}
