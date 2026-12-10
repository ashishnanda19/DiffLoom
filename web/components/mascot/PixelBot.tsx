"use client";

import { useEffect, useRef, useState, type CSSProperties } from "react";

type Props = {
  /** What the bubble says; each new hover shows the next line. */
  lines: readonly string[];
  /** Rendered width in pixels. One art pixel is width / 24. */
  size?: number;
  /** Which side of the robot the speech bubble opens on. */
  bubble?: "left" | "right" | "top";
  /** A little sign that floats above the head while idle. */
  accessory?: "none" | "question" | "heart";
  className?: string;
  style?: CSSProperties;
};

const ink = "#2b2566";
const shade = "#ddd7ff";
const screen = "#1e1b4b";
const glow = "#8be9ff";
const pink = "#ff7eb6";
const accent = "#4f46e5";

/** A 24 by 27 pixel robot. Eyes follow the pointer; hovering makes it smile, blush, wave and talk. */
export function PixelBot({ lines, size = 112, bubble = "left", accessory = "none", className = "", style }: Props) {
  const ref = useRef<HTMLDivElement>(null);
  const [line, setLine] = useState(0);
  const [happy, setHappy] = useState(false);

  useEffect(() => {
    const el = ref.current;
    if (!el || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    let frame = 0;
    let x = 0;
    let y = 0;
    const look = () => {
      frame = 0;
      if (document.documentElement.dataset.motion === "off") return;
      const box = el.getBoundingClientRect();
      const dx = x - (box.left + box.width / 2);
      const dy = y - (box.top + box.height * 0.4);
      const len = Math.hypot(dx, dy) || 1;
      const reach = Math.min(1, len / 260);
      el.style.setProperty("--ex", ((dx / len) * reach * 1.1).toFixed(2));
      el.style.setProperty("--ey", ((dy / len) * reach * 0.7).toFixed(2));
    };
    const move = (event: PointerEvent) => {
      x = event.clientX;
      y = event.clientY;
      if (!frame) frame = requestAnimationFrame(look);
    };
    window.addEventListener("pointermove", move, { passive: true });
    return () => {
      window.removeEventListener("pointermove", move);
      cancelAnimationFrame(frame);
    };
  }, []);

  // A tap on a touch screen plays the same greeting for a moment.
  useEffect(() => {
    if (!happy) return;
    const timer = window.setTimeout(() => setHappy(false), 1800);
    return () => window.clearTimeout(timer);
  }, [happy]);

  const next = () => setLine((n) => (n + 1) % lines.length);

  return (
    <div
      ref={ref}
      aria-hidden="true"
      data-happy={happy ? "" : undefined}
      onPointerEnter={(event) => event.pointerType !== "touch" && next()}
      onPointerDown={() => {
        next();
        setHappy(true);
      }}
      className={`bot ${className}`}
      style={{ width: size, ...style }}
    >
      <span className={`bot-bubble bot-bubble-${bubble}`}>{lines[line]}</span>
      {accessory !== "none" ? <Accessory kind={accessory} /> : null}
      <span className="bot-hearts">
        {[0, 1, 2].map((i) => (
          <svg key={i} viewBox="0 0 7 6" shapeRendering="crispEdges" className="bot-heart" style={{ "--i": i } as CSSProperties}>
            <Pixels rows={heart} fill={pink} />
          </svg>
        ))}
      </span>
      <div className="bot-float">
        <svg viewBox="0 0 24 27" shapeRendering="crispEdges" className="bot-art">
          <g className="bot-antenna">
            <rect x="11" y="3" width="2" height="3" fill={ink} />
            <rect x="10" y="0" width="4" height="4" fill={ink} />
            <rect className="bot-bulb" x="11" y="1" width="2" height="2" fill={pink} />
          </g>
          <rect x="1" y="10" width="2" height="5" fill={accent} />
          <rect x="21" y="10" width="2" height="5" fill={accent} />
          <rect x="4" y="6" width="16" height="12" fill={ink} />
          <rect x="3" y="7" width="18" height="10" fill={ink} />
          <rect x="4" y="7" width="16" height="10" fill="#fff" />
          <rect x="4" y="15" width="16" height="2" fill={shade} />
          <rect x="7" y="8" width="10" height="7" fill={screen} />
          <rect x="6" y="9" width="12" height="5" fill={screen} />
          <g className="bot-eyes">
            <g className="bot-eyes-open">
              <rect x="8" y="10" width="2" height="2" fill={glow} />
              <rect x="14" y="10" width="2" height="2" fill={glow} />
            </g>
            <g className="bot-eyes-happy" fill={glow}>
              <rect x="8" y="10" width="1" height="1" />
              <rect x="9" y="9" width="1" height="1" />
              <rect x="10" y="10" width="1" height="1" />
              <rect x="14" y="10" width="1" height="1" />
              <rect x="15" y="9" width="1" height="1" />
              <rect x="16" y="10" width="1" height="1" />
            </g>
          </g>
          <rect className="bot-mouth" x="11" y="13" width="2" height="1" fill={glow} />
          <g className="bot-smile" fill={glow}>
            <rect x="10" y="13" width="1" height="1" />
            <rect x="11" y="14" width="2" height="1" />
            <rect x="13" y="13" width="1" height="1" />
          </g>
          <g className="bot-blush" fill={pink}>
            <rect x="6" y="12" width="2" height="1" />
            <rect x="16" y="12" width="2" height="1" />
          </g>
          <rect x="10" y="18" width="4" height="1" fill={ink} />
          <rect x="6" y="19" width="12" height="6" fill={ink} />
          <rect x="7" y="20" width="10" height="4" fill="#fff" />
          <rect x="7" y="23" width="10" height="1" fill={shade} />
          <rect className="bot-light" x="8" y="21" width="1" height="1" fill={pink} />
          <rect className="bot-light" x="11" y="21" width="2" height="1" fill={accent} style={{ animationDelay: "0.6s" }} />
          <rect className="bot-light" x="15" y="21" width="1" height="1" fill={glow} style={{ animationDelay: "1.2s" }} />
          <g>
            <rect x="4" y="20" width="2" height="3" fill={accent} />
            <rect x="4" y="23" width="2" height="1" fill={ink} />
          </g>
          <g className="bot-arm">
            <rect x="18" y="20" width="2" height="3" fill={accent} />
            <rect x="18" y="23" width="2" height="1" fill={ink} />
          </g>
          {/* Two raised frames that alternate on hover: a pixel-art wave. */}
          <g className="bot-wave bot-wave-a">
            <rect x="18" y="19" width="2" height="2" fill={accent} />
            <rect x="20" y="17" width="2" height="2" fill={accent} />
            <rect x="22" y="15" width="2" height="2" fill={ink} />
          </g>
          <g className="bot-wave bot-wave-b">
            <rect x="18" y="19" width="2" height="2" fill={accent} />
            <rect x="20" y="18" width="2" height="2" fill={accent} />
            <rect x="22" y="17" width="2" height="2" fill={ink} />
          </g>
          <g className="bot-flame">
            <rect x="10" y="25" width="4" height="1" fill={pink} />
            <rect x="11" y="26" width="2" height="1" fill="#ffd6ec" />
          </g>
        </svg>
      </div>
      <span className="bot-shadow" />
    </div>
  );
}

const heart = [".XX.XX.", "XXXXXXX", "XXXXXXX", ".XXXXX.", "..XXX..", "...X..."];
const question = [".XXXXX.", "XX...XX", ".....XX", "....XX.", "...XX..", "...XX..", ".......", "...XX.."];

/** Draws a pixel grid: each X is one square. */
function Pixels({ rows, fill }: { rows: readonly string[]; fill: string }) {
  return (
    <g fill={fill}>
      {rows.flatMap((row, y) =>
        [...row].map((cell, x) => (cell === "X" ? <rect key={`${x}-${y}`} x={x} y={y} width="1" height="1" /> : null)),
      )}
    </g>
  );
}

function Accessory({ kind }: { kind: "question" | "heart" }) {
  const rows = kind === "question" ? question : heart;
  return (
    <svg viewBox={`0 0 7 ${rows.length}`} shapeRendering="crispEdges" className="bot-accessory">
      <Pixels rows={rows} fill={kind === "question" ? accent : pink} />
    </svg>
  );
}
