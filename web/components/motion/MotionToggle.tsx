"use client";

import { PauseIcon, PlayIcon } from "../ui/icons";
import { setMotion, useMotion, useReducedMotion } from "./motionStore";

const styles = {
  /** A quiet text button in the footer, so nothing floats over the page. */
  footer: "inline-flex items-center gap-1.5 text-[13.5px] text-muted hover:text-ink hover:underline",
  /** Phones: a row in the menu, so nothing floats over the content. */
  menu: "flex w-full items-center gap-3 rounded-panel border-t border-line px-4 py-3 text-left text-[16px] font-semibold hover:bg-tint sm:hidden",
};

/** Moving content needs a way to stop it. Hidden when the system already asks for less. */
export function MotionToggle({ variant = "footer" }: { variant?: keyof typeof styles }) {
  const on = useMotion();
  const reduced = useReducedMotion();
  if (reduced) return null;
  const label = on ? "Pause animations" : "Play animations";

  return (
    <button type="button" onClick={() => setMotion(!on)} aria-label={label} title={label} className={`cursor-pointer ${styles[variant]}`}>
      {on ? <PauseIcon size={variant === "menu" ? 18 : 14} /> : <PlayIcon size={variant === "menu" ? 18 : 14} />}
      {label}
    </button>
  );
}
