import { site } from "@/lib/site.config";
import { DownloadButton } from "../ui/DownloadButton";
import { CheckIcon } from "../ui/icons";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tag } from "../ui/Tag";

type Plan = (typeof site.pricing.plans)[number];

export function Pricing() {
  const { plans, note } = site.pricing;
  return (
    <section id="pricing" aria-labelledby="pricing-title" className="section relative isolate">
      <div className="shell">
        <SectionHeading id="pricing-title" eyebrow="Pricing" first="Start free." second="Upgrade when you need more." />
        <div className="mx-auto grid max-w-[1080px] gap-5 md:grid-cols-3">
          {plans.map((plan, i) => (
            <Reveal key={plan.name} from="scale" delay={i * 90} className="h-full">
              <PlanCard plan={plan} />
            </Reveal>
          ))}
        </div>
        <p className="mx-auto mt-8 max-w-[560px] text-center text-[13.5px] leading-6 text-muted">{note}</p>
      </div>
    </section>
  );
}

function PlanCard({ plan }: { plan: Plan }) {
  return (
    <div className="price-ring h-full" data-tilt>
      <div className="glow card relative flex h-full flex-col overflow-hidden">
        <div className="price-head border-b border-line px-7 pt-7 pb-6">
          <div className="flex items-center justify-between gap-3">
            <h3 className="text-[17px] font-semibold">{plan.name}</h3>
            {plan.soon ? <Tag tone="grey">Coming soon</Tag> : <Tag>Available now</Tag>}
          </div>
          <p className="mt-5 flex items-baseline gap-2">
            <span className="text-[48px] leading-none font-bold tracking-[-0.035em]">{plan.price}</span>
            <span className="text-[14px] text-muted">{plan.period}</span>
          </p>
          <p className="mt-3 text-[14px] leading-6 text-muted">{plan.line}</p>
        </div>
        <div className="flex flex-1 flex-col px-7 pt-6 pb-7">
          {plan.lead && <p className="mb-3 text-[13px] font-semibold text-ink">{plan.lead}</p>}
          <ul className="space-y-3 text-[14.5px]">
            {plan.features.map((feature, i) => (
              <li key={feature} style={{ transitionDelay: `${300 + i * 90}ms` }} className="price-row flex items-start gap-3">
                <CheckIcon size={17} className="mt-0.5 shrink-0 text-accent" />
                {feature}
              </li>
            ))}
          </ul>
          <div className="mt-auto pt-7">
            {plan.soon ? (
              <p className="btn w-full cursor-default border border-line bg-bg text-muted" aria-label={`${plan.name} is coming soon`}>
                Coming soon
              </p>
            ) : (
              <>
                <DownloadButton className="w-full" />
                <p className="mt-3 text-center text-[12.5px] text-muted">
                  {site.requirement} · {site.buildStatus}
                </p>
              </>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
