import { site } from "@/lib/site.config";
import { Motion } from "../motion/Motion";
import { DownloadButton } from "../ui/DownloadButton";
import { LogoGlyph } from "../ui/Logo";
import { Reveal } from "../ui/Reveal";

/** The last call, on the page's own background, running straight into the footer. */
export function FinalCta() {
  return (
    <section aria-labelledby="cta-title">
      <Motion className="shell pt-6 pb-20 text-center md:pt-8 md:pb-28">
        <Reveal>
          <span className="mark-float inline-block">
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
      </Motion>
    </section>
  );
}
