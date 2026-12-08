import { site } from "@/lib/site.config";
import { Motion } from "../motion/Motion";
import { DownloadButton } from "../ui/DownloadButton";
import { LogoCloud } from "../ui/Logo";
import { Reveal } from "../ui/Reveal";

/** The last call: a full-width night section that runs straight into the footer. */
export function FinalCta() {
  return (
    <section aria-labelledby="cta-title" className="cta-night on-dark">
      <Motion className="shell py-24 text-center md:py-40">
        <Reveal>
          <span className="cloud-float inline-block">
            <LogoCloud width={132} />
          </span>
          <h2 id="cta-title" className="display mt-8 text-[clamp(38px,6.8vw,84px)]">
            Review the work,{" "}
            <span className="serif-line cta-accent">not the terminals.</span>
          </h2>
          <p className="mx-auto mt-6 max-w-[34rem] text-[17px] leading-7 text-balance text-night-muted md:text-[19px] md:leading-8">
            Let your agents run side by side. When they stop, Diffloom has their changes grouped and waiting.
          </p>
          <div className="mt-10">
            <DownloadButton variant="light" className="!min-h-[52px] !px-8 !text-[16px]" />
          </div>
          <p className="mt-5 text-[13.5px] text-night-dim">
            {site.requirement} · {site.buildStatus} · Codex support coming soon
          </p>
        </Reveal>
      </Motion>
    </section>
  );
}
