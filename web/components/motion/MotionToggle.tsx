"use client";

import { PauseIcon, PlayIcon } from "../ui/icons";
import { setMotion, useMotion, useReducedMotion } from "./motionStore";

const styles = {
  /** Bottom corner, from tablet width up. */
  floating:
    "fixed right-5 bottom-5 z-40 hidden size-11 place-items-center rounded-full border border-line bg-white/90 text-ink shadow-chip backdrop-blur transition-transform hover:scale-105 sm:grid",
  /** Phones: a row in the menu, so nothing floats over the content. */
  menu: "flex w-full items-center gap-3 rounded-panel border-t border-line px-4 py-3 text-left text-[16px] font-semibold hover:bg-tint sm:hidden",
};

/** Moving content needs a way to stop it. Hidden when the system already asks for less. */
export function MotionToggle({ variant = "floating" }: { variant?: keyof typeof styles }) {
  const on = useMotion();
  const reduced = useReducedMotion();
  if (reduced) return null;
  const label = on ? "Pause animations" : "Play animations";

  return (
    <button type="button" onClick={() => setMotion(!on)} aria-label={label} title={label} className={`cursor-pointer ${styles[variant]}`}>
      {on ? <PauseIcon size={18} /> : <PlayIcon size={18} />}
      {variant === "menu" ? label : null}
    </button>
  );
}
