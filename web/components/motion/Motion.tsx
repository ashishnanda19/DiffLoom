"use client";

import { useRef, type ReactNode } from "react";
import { useInView } from "./motionStore";

type Props = { children: ReactNode; className?: string };

/** Animations inside run only while this is on screen. Without script they just run. */
export function Motion({ children, className = "" }: Props) {
  const ref = useRef<HTMLDivElement>(null);
  const live = useInView(ref);

  return (
    <div ref={ref} data-live={live} className={`fx ${className}`}>
      {children}
    </div>
  );
}
