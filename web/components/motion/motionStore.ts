"use client";

import { useEffect, useState, useSyncExternalStore, type RefObject } from "react";

/** One page-wide switch for moving content. It is not stored: the site keeps nothing. */
let motionOn = true;
const listeners = new Set<() => void>();

export function setMotion(next: boolean) {
  motionOn = next;
  document.documentElement.dataset.motion = next ? "on" : "off";
  listeners.forEach((listener) => listener());
}

function subscribe(listener: () => void) {
  listeners.add(listener);
  return () => {
    listeners.delete(listener);
  };
}

export const useMotion = () =>
  useSyncExternalStore(
    subscribe,
    () => motionOn,
    () => true,
  );

const reducedQuery = "(prefers-reduced-motion: reduce)";

export const useReducedMotion = () =>
  useSyncExternalStore(
    (listener) => {
      const query = window.matchMedia(reducedQuery);
      query.addEventListener("change", listener);
      return () => query.removeEventListener("change", listener);
    },
    () => window.matchMedia(reducedQuery).matches,
    () => false,
  );

/** Set once the opening video has played in this tab; announced when it gives way to the page. */
export const INTRO_KEY = "diffloom-intro";
export const INTRO_DONE = "diffloom-intro-done";

/** True while the element is on screen, the tab is visible and no intro covers it. Undefined before mount. */
export function useInView(ref: RefObject<HTMLElement | null>, threshold = 0.15) {
  const [inView, setInView] = useState<boolean>();

  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    let visible = false;
    const update = () => setInView(visible && !document.hidden && document.documentElement.dataset.intro !== "playing");
    const observer = new IntersectionObserver(
      ([entry]) => {
        visible = entry.isIntersecting;
        update();
      },
      { threshold },
    );
    observer.observe(el);
    document.addEventListener("visibilitychange", update);
    window.addEventListener(INTRO_DONE, update);
    return () => {
      observer.disconnect();
      document.removeEventListener("visibilitychange", update);
      window.removeEventListener(INTRO_DONE, update);
    };
  }, [ref, threshold]);

  return inView;
}
