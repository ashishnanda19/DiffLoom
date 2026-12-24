"use client";

import { useCallback, useEffect, useRef } from "react";
import { INTRO_DONE, INTRO_KEY } from "../motion/motionStore";

/** How long the fade to the page takes; matches the CSS in intro.css. */
const LEAVE_MS = 600;
/** Give up and show the site if the video has not started, or not finished, by then. */
const START_MS = 4000;
const END_MS = 12000;

/**
 * Decides before first paint whether to play. Skipped after the first time in a tab, on
 * links to a section, and with reduced motion. The last timer frees the page if the app
 * script never arrives.
 */
const decide = `(function(){try{if(!location.hash&&!sessionStorage.getItem("${INTRO_KEY}")&&!matchMedia("(prefers-reduced-motion: reduce)").matches){var d=document.documentElement;d.dataset.intro="playing";setTimeout(function(){if(!d.dataset.introReady)delete d.dataset.intro},8000)}}catch(e){}})()`;

/** The hook video, shown over the home page, which then fades away. */
export function Intro() {
  const overlay = useRef<HTMLDivElement>(null);
  const video = useRef<HTMLVideoElement>(null);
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
    // The page's demos start once the fade is over, so they do not make it stutter.
    timers.current = [
      window.setTimeout(() => {
        delete root.dataset.intro;
        window.dispatchEvent(new Event(INTRO_DONE));
      }, LEAVE_MS),
    ];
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
    const started = () => clearTimeout(timers.current[0]);
    const key = (event: KeyboardEvent) => event.key === "Escape" && leave();
    timers.current = [window.setTimeout(leave, START_MS), window.setTimeout(leave, END_MS)];
    v.addEventListener("playing", started);
    v.addEventListener("ended", leave);
    window.addEventListener("keydown", key);

    // Sources are added here so that nobody who is not shown the intro downloads it.
    // Upright screens get their own vertical cut; H.264 comes first as phones decode it in hardware.
    const name = window.innerHeight > window.innerWidth ? "intro-tall" : "intro";
    for (const type of ["mp4", "webm"]) {
      const source = document.createElement("source");
      source.src = `/video/${name}.${type}`;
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
        <video ref={video} muted playsInline aria-hidden="true" className="intro-video" />
      </div>
    </>
  );
}
