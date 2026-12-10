import type { CSSProperties } from "react";

/**
 * Tiny pixel sparks that drift and twinkle behind the whole site, kept mostly to the side
 * gutters so they fill empty space without crossing text. They sit still while the page
 * scrolls and lean gently away from the pointer. Decorative only.
 */
type Spark = { x: number; y: number; kind: "dot" | "plus" | "star"; size: number; color: string; dur: number; delay: number };

const colors = ["#4f46e5", "#a78bfa", "#ff7eb6", "#5cc8ff"];

// A fixed seed, so the server and the browser draw the same sky.
function sparks(count: number): Spark[] {
  let seed = 7;
  const rand = () => {
    seed = (seed * 16807) % 2147483647;
    return (seed - 1) / 2147483646;
  };
  return Array.from({ length: count }, (_, i) => {
    const side = rand();
    const gutter = side < 0.42 ? 1 + rand() * 15 : side < 0.84 ? 84 + rand() * 15 : 18 + rand() * 64;
    const pick = rand();
    return {
      x: Number(gutter.toFixed(2)),
      y: Number((2 + rand() * 94).toFixed(2)),
      kind: pick < 0.5 ? "dot" : pick < 0.82 ? "plus" : "star",
      size: [4, 5, 6, 8][Math.floor(rand() * 4)],
      color: colors[i % colors.length],
      dur: Number((7 + rand() * 9).toFixed(1)),
      delay: Number((-rand() * 12).toFixed(1)),
    };
  });
}

const sky = sparks(38);
const plus = ".X.|XXX|.X.";
const star = "..X..|..X..|XXXXX|..X..|..X..";

function Shape({ kind, color }: { kind: Spark["kind"]; color: string }) {
  if (kind === "dot") return <span className="size-full" style={{ background: color }} />;
  const rows = (kind === "plus" ? plus : star).split("|");
  return (
    <svg viewBox={`0 0 ${rows.length} ${rows.length}`} shapeRendering="crispEdges" className="size-full" fill={color}>
      {rows.flatMap((row, y) => [...row].map((c, x) => (c === "X" ? <rect key={`${x}-${y}`} x={x} y={y} width="1" height="1" /> : null)))}
    </svg>
  );
}

export function PixelSky() {
  return (
    <div aria-hidden="true" className="pixel-sky">
      {[0, 1].map((layer) => (
        <div key={layer} className="pixel-layer" style={{ "--depth": layer ? -0.035 : -0.018 } as CSSProperties}>
          {sky
            .filter((_, i) => i % 2 === layer)
            .map((s, i) => (
              <span
                key={i}
                className={`spark spark-${s.kind}`}
                style={
                  {
                    left: `${s.x}%`,
                    top: `${s.y}%`,
                    width: s.kind === "dot" ? s.size : s.size * (s.kind === "star" ? 2.5 : 2),
                    height: s.kind === "dot" ? s.size : s.size * (s.kind === "star" ? 2.5 : 2),
                    "--dur": `${s.dur}s`,
                    "--delay": `${s.delay}s`,
                  } as CSSProperties
                }
              >
                <Shape kind={s.kind} color={s.color} />
              </span>
            ))}
        </div>
      ))}
    </div>
  );
}
