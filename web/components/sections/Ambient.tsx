import { Motion } from "../motion/Motion";

/** Slow colour behind a section. Put it first inside a `relative isolate` section. */
export function Ambient({ side = "left" }: { side?: "left" | "right" }) {
  const a = side === "left";
  return (
    <Motion className="pointer-events-none absolute inset-0 -z-10 overflow-hidden">
      <span
        aria-hidden="true"
        data-parallax="-0.12"
        className={`aurora ambient top-[8%] size-[560px] [--glow:rgba(126,112,255,0.2)] ${a ? "-left-[220px] [--dx:120px]" : "-right-[220px] [--dx:-120px]"}`}
      />
      <span
        aria-hidden="true"
        data-parallax="0.1"
        className={`aurora ambient bottom-[6%] size-[480px] [--glow:rgba(120,170,255,0.2)] [--dy:-60px] ${a ? "-right-[200px] [--dx:-90px]" : "-left-[200px] [--dx:90px]"}`}
      />
    </Motion>
  );
}
