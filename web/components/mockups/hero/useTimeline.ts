"use client";

import { useEffect, useRef, useState, type RefObject } from "react";
import { setMotion, useInView, useMotion } from "../../motion/motionStore";
import { at, beats, stepRest, stepStart } from "./timeline";

/**
 * Plays the beats in a loop. It waits while the demo is off screen or the tab is hidden,
 * and does not start by itself for visitors who prefer reduced motion.
 */
export function useTimeline(stage: RefObject<HTMLElement | null>) {
  const [state, setState] = useState({ beat: 0, loop: 0, jumped: false });
  const [wanted, setWanted] = useState(false);
  const motionOn = useMotion();
  const onScreen = useInView(stage) ?? false;
  const left = useRef<{ key: string; ms: number } | null>(null);
  // The demo's own button and the page-wide switch both have to agree.
  const playing = wanted && motionOn;
  const running = playing && onScreen;

  useEffect(() => {
    // Read once on mount: the server cannot know the visitor's motion preference.
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const frame = requestAnimationFrame(() => {
      if (reduced) setState({ beat: at.flagged, loop: 0, jumped: true });
      else setWanted(true);
    });
    return () => cancelAnimationFrame(frame);
  }, []);

  useEffect(() => {
    if (!running) return;
    const key = `${state.loop}:${state.beat}`;
    const ms = left.current?.key === key ? left.current.ms : beats[state.beat].ms;
    const started = performance.now();
    const timer = window.setTimeout(() => {
      setState(({ beat, loop }) =>
        beat + 1 < beats.length ? { beat: beat + 1, loop, jumped: false } : { beat: 0, loop: loop + 1, jumped: false },
      );
    }, ms);
    return () => {
      window.clearTimeout(timer);
      // Remember what is left of this beat, so Pause and Play carry on where they were.
      left.current = { key, ms: Math.max(0, ms - (performance.now() - started)) };
    };
  }, [running, state.beat, state.loop]);

  function jump(step: number) {
    left.current = null;
    setState(({ loop }) => ({ beat: playing ? stepStart[step] : stepRest[step], loop: loop + 1, jumped: !playing }));
  }

  function toggle() {
    if (motionOn) return setWanted((value) => !value);
    setMotion(true);
    setWanted(true);
  }

  return { ...state, playing, running, jump, toggle };
}
