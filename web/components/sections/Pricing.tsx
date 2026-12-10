import { site } from "@/lib/site.config";
import { DownloadButton } from "../ui/DownloadButton";
import { CheckIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";
import { Ambient } from "./Ambient";
import { PixelBot } from "../mascot/PixelBot";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";

export function Pricing() {
  const { plan, price, line, features } = site.pricing;
  return (
    <section id="pricing" aria-labelledby="pricing-title" className="section relative isolate">
      <Ambient side="left" />
      <div className="shell relative">
        <div className="absolute top-[340px] left-[max(24px,calc(50%-420px))] z-10 hidden xl:block">
          <PixelBot size={92} bubble="left" accessory="heart" lines={["It\u2019s free right now.", "No account needed.", "Your code stays on your Mac."]} />
        </div>
        <SectionHeading id="pricing-title" eyebrow="Pricing" first="One plan." second="Simple." />
        <Reveal from="scale" className="mx-auto max-w-[420px]">
          <div className="price-ring" data-tilt>
          <div className="glow card relative overflow-hidden">
            <div className="border-b border-line bg-[linear-gradient(170deg,#e3f1ff_0%,#e6e8ff_55%,#eef0ff_100%)] px-7 pt-7 pb-6">
              <div className="flex items-center gap-3">
                <LogoMark size={40} />
                <h3 className="text-[17px] font-semibold">{plan}</h3>
              </div>
              <p className="mt-5 text-[52px] leading-none font-bold tracking-[-0.035em]">{price}</p>
              <p className="mt-3 text-[14px] leading-6 text-muted">{line}</p>
            </div>
            <div className="px-7 pt-6 pb-7">
              <ul className="space-y-3 text-[14.5px]">
                {features.map((feature, i) => (
                  <li key={feature} style={{ transitionDelay: `${300 + i * 90}ms` }} className="price-row flex items-start gap-3">
                    <CheckIcon size={17} className="mt-0.5 shrink-0 text-accent" />
                    {feature}
                  </li>
                ))}
              </ul>
              <DownloadButton className="mt-7 w-full" />
              <p className="mt-3 text-center text-[12.5px] text-muted">
                {site.requirement} · {site.buildStatus}
              </p>
            </div>
          </div>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
