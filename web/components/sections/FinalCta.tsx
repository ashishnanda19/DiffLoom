import { site } from "@/lib/site.config";
import { Motion } from "../motion/Motion";
import { DownloadButton } from "../ui/DownloadButton";
import { Reveal } from "../ui/Reveal";
import { LoomStage } from "./LoomStage";

/** The closing stage: the agents' threads weave into Diffloom, above the last call. */
export function FinalCta() {
  return (
    <section aria-labelledby="cta-title" className="pt-6 pb-[72px] md:pb-[120px]">
      <div className="shell">
        <Reveal from="scale">
          <Motion className="cta-stage relative isolate overflow-hidden rounded-card border border-line px-5 py-12 text-center shadow-soft md:rounded-[32px] md:px-8 md:py-16">
            <span aria-hidden="true" className="aurora -top-40 left-[8%] -z-10 size-[560px] [--dx:140px] [--glow:rgba(99,102,241,0.14)]" />
            <span aria-hidden="true" className="aurora -right-24 -bottom-60 -z-10 size-[620px] [--dx:-160px] [--dy:-60px] [--glow:rgba(56,189,248,0.13)]" />
            <span aria-hidden="true" className="loom-grid absolute inset-0 -z-10" />

            <LoomStage />

            <h2 id="cta-title" className="display mt-14 text-[clamp(38px,6.4vw,76px)] md:mt-10">
              Review the work,{" "}
              <span className="serif-line">
                not the{" "}
                <span className="relative inline-block text-muted/70">
                  terminals.
                  <svg aria-hidden="true" viewBox="0 0 200 12" preserveAspectRatio="none" className="absolute top-[54%] -left-[2%] h-[0.18em] w-[101%]" fill="none">
                    <path className="strike" pathLength={1} d="M2 8C60 3 130 9 198 4" stroke="#4f46e5" strokeWidth="4" strokeLinecap="round" />
                  </svg>
                </span>
              </span>
            </h2>
            <div className="mt-9 flex flex-wrap items-center justify-center gap-3">
              <DownloadButton />
              <a href="#how" className="btn btn-secondary btn-tall">
                See how it works
              </a>
            </div>
            <p className="mt-4 text-[13px] text-muted">
              {site.requirement} · {site.buildStatus} · Codex support coming soon
            </p>
          </Motion>
        </Reveal>
      </div>
    </section>
  );
}
