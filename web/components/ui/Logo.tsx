import { useId } from "react";
import { lettering, mark, markInLockup } from "./logoPaths";

type Tone = "ink" | "light";

/* Gradient stops for each stroke: deep blue into black, or into white on dark grounds. */
const paint = {
  left: { from: [272, 204], to: [520, 390], ink: ["#1511d0", "#0b0a7e", "#060540", "#03040f"], light: ["#7c83ff", "#a5b4fc", "#c7d2fe", "#e0e7ff"] },
  middle: { from: [-90, 43], to: [594, -284], ink: ["#1514d4", "#0e0c95", "#07074e", "#040510"], light: ["#6366f1", "#818cf8", "#c7d2fe", "#eef0ff"] },
  bowl: { from: [527, 0], to: [960, 0], ink: ["#1210cc", "#0c0b92", "#06043b", "#030305"], light: ["#6366f1", "#a5b4fc", "#e0e7ff", "#ffffff"] },
} as const;

const strokes = ["left", "middle", "bowl"] as const;
const stops = [0, 0.32, 0.71, 1];

/** The three strokes of the mark, in the mark's own units. */
function Strokes({ tone }: { tone: Tone }) {
  const id = useId();
  return strokes.map((name) => {
    const { from, to, ...colors } = paint[name];
    return (
      <g key={name}>
        <linearGradient id={`${id}${name}`} gradientUnits="userSpaceOnUse" x1={from[0]} y1={from[1]} x2={to[0]} y2={to[1]}>
          {colors[tone].map((color, i) => (
            <stop key={color} offset={stops[i]} stopColor={color} />
          ))}
        </linearGradient>
        <path className={`logo-${name}`} d={mark[name]} fill={`url(#${id}${name})`} />
      </g>
    );
  });
}

/** Mark and name together, as supplied. */
export function LogoLockup({ height = 28, tone = "ink" }: { height?: number; tone?: Tone }) {
  return (
    <svg width={(height * 939) / 199} height={height} viewBox="297.5 284.5 939 199" role="img" aria-label="Diffloom">
      <g transform={markInLockup}>
        <Strokes tone={tone} />
      </g>
      <path d={lettering} fill={tone === "ink" ? "#05060d" : "#ffffff"} fillRule="evenodd" />
    </svg>
  );
}

/** The mark alone. */
export function LogoGlyph({ height = 16, tone = "ink" }: { height?: number; tone?: Tone }) {
  return (
    <svg width={(height * 1186) / 793} height={height} viewBox="38 59 1186 793" aria-hidden="true" focusable="false">
      <Strokes tone={tone} />
    </svg>
  );
}

/** The app icon: the mark on a white tile. */
export function LogoMark({ size = 40 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 1000 1000" aria-hidden="true" focusable="false">
      <rect x="8" y="8" width="984" height="984" rx="224" fill="#ffffff" stroke="#e4e7ef" strokeWidth="16" />
      <g transform="translate(138 239) scale(0.573)">
        <Strokes tone="ink" />
      </g>
    </svg>
  );
}

/** One colour, as a Mac menu bar shows it. */
export function LogoMono({ height = 14 }: { height?: number }) {
  return (
    <svg width={(height * 1186) / 793} height={height} viewBox="38 59 1186 793" fill="currentColor" aria-hidden="true" focusable="false">
      {strokes.map((name) => (
        <path key={name} d={mark[name]} />
      ))}
    </svg>
  );
}
