import { site } from "@/lib/site.config";
import { DownloadButton } from "../ui/DownloadButton";
import { Reveal } from "../ui/Reveal";

/** Closing dark band. Three faint threads and one weft repeat the logo's idea. */
export function FinalCta() {
  return (
    <section aria-labelledby="cta-title" className="pt-6 pb-[72px] md:pb-[120px]">
      <div className="shell">
        <Reveal>
          <div className="on-dark relative overflow-hidden rounded-card bg-dark px-6 py-[72px] text-center text-white md:rounded-[32px] md:py-[104px]">
            <svg aria-hidden="true" className="absolute inset-0 hidden h-full w-full [mask-image:linear-gradient(90deg,#000_6%,transparent_26%,transparent_74%,#000_94%)] md:block" viewBox="0 0 1120 360" preserveAspectRatio="none" fill="none">
              <path d="M-10 60C260 60 300 180 560 180S860 60 1130 60M-10 180H1130M-10 300C260 300 300 180 560 180S860 300 1130 300" stroke="#4f46e5" strokeOpacity="0.75" strokeWidth="1.5" vectorEffect="non-scaling-stroke" />
            </svg>
            <div className="relative">
              <h2 id="cta-title" className="display text-[clamp(38px,6vw,68px)]">
                Review the work, <span className="serif-line">not the terminals.</span>
              </h2>
              <div className="mt-9">
                <DownloadButton variant="light" />
              </div>
              <p className="mt-4 text-[13px] text-white/70">
                {site.requirement} · {site.buildStatus}
              </p>
            </div>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
