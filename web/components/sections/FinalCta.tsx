import type { CSSProperties } from "react";
import { site } from "@/lib/site.config";
import { Motion } from "../motion/Motion";
import { DownloadButton } from "../ui/DownloadButton";
import { LogoGlyph } from "../ui/Logo";
import { Reveal } from "../ui/Reveal";

/* Threads from the edges, ending where the mark sits, with light running in. */
const threads = [
  { d: "M-20 480 C 260 480, 480 70, 720 70", run: "4.6s", delay: "0s" },
  { d: "M-20 300 C 240 300, 480 70, 720 70", run: "5.2s", delay: "1.1s" },
  { d: "M1460 480 C 1180 480, 960 70, 720 70", run: "4.8s", delay: "0.6s" },
  { d: "M1460 300 C 1200 300, 960 70, 720 70", run: "5.4s", delay: "1.7s" },
];

/** The last call, on the page's own background, running straight into the footer. */
export function FinalCta() {
  return (
    <section aria-labelledby="cta-title" className="relative isolate overflow-hidden">
      <Motion className="relative">
        <span aria-hidden="true" className="cta-glow -z-10" />
        <svg aria-hidden="true" viewBox="0 0 1440 560" preserveAspectRatio="xMidYMin slice" className="hero-mask pointer-events-none absolute inset-x-0 top-0 -z-10 h-[560px] w-full" fill="none">
          {threads.map((thread) => (
            <g key={thread.d}>
              <path d={thread.d} stroke="#4f46e5" strokeOpacity="0.14" strokeWidth="1.5" />
              <path
                d={thread.d}
                pathLength={100}
                stroke="#4f46e5"
                strokeOpacity="0.7"
                strokeWidth="2.5"
                strokeLinecap="round"
                className="thread-pulse"
                style={{ "--run": thread.run, "--d": thread.delay } as CSSProperties}
              />
            </g>
          ))}
        </svg>
        <div className="shell pt-16 pb-20 text-center md:pt-24 md:pb-28">
        <Reveal>
          <span className="mark-float relative inline-block">
            <LogoGlyph height={84} />
          </span>
          <h2 id="cta-title" className="display mt-8 text-[clamp(38px,6.8vw,84px)]">
            Review the work,{" "}
            <span className="serif-line">not the terminals.</span>
          </h2>
          <p className="mx-auto mt-6 max-w-[34rem] text-[17px] leading-7 text-balance text-muted md:text-[19px] md:leading-8">
            Let your agents run side by side. When they stop, Diffloom has their changes grouped and waiting.
          </p>
          <div className="mt-10">
            <DownloadButton className="!min-h-[52px] !px-8 !text-[16px]" />
          </div>
          <p className="mt-5 text-[13.5px] text-muted">
            {site.requirement} · {site.buildStatus}
          </p>
        </Reveal>
        </div>
      </Motion>
    </section>
  );
}
