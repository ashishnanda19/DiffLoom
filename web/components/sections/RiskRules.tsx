import type { CSSProperties } from "react";
import { levels } from "@/lib/rules";
import { Motion } from "../motion/Motion";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Dot, Tag } from "../ui/Tag";

export function RiskRules() {
  return (
    <section aria-labelledby="rules-title" className="section">
      <div className="shell">
        <SectionHeading id="rules-title" eyebrow="Risk rules" first="Caught before" second="you read a line." />
        <Reveal>
          <Motion className="glow card relative mx-auto max-w-[1040px] overflow-hidden">
            <span aria-hidden="true" className="risk-scan" />
            <div className="grid md:grid-cols-2 md:divide-x md:divide-line">
              {levels.map((level) => (
                <div key={level.name} className="border-line max-md:not-first:border-t">
                  <h3 className="flex items-center justify-between gap-3 border-b border-line bg-bg/60 px-5 py-4 sm:px-7">
                    <Tag tone={level.tone} className="!px-2.5 !py-1 !text-[12px]">
                      {level.name}
                    </Tag>
                    <span className="text-[13px] font-medium text-muted">{level.effect}</span>
                  </h3>
                  <ul className="divide-y divide-line">
                    {level.rules.map((rule, r) => (
                      <li key={rule.name} style={{ "--r": r } as CSSProperties} className="rule-row px-5 py-4 sm:px-7">
                        <p className="flex items-center gap-2.5 text-[15px] font-semibold tracking-[-0.01em]">
                          <Dot tone={level.tone} />
                          {rule.name}
                        </p>
                        <p className="mt-1 pl-[18px] font-mono text-[12px] leading-5 text-muted">{rule.look}</p>
                      </li>
                    ))}
                  </ul>
                </div>
              ))}
            </div>
            <p className="border-t border-line bg-bg/60 px-5 py-4 text-center text-[13.5px] leading-6 text-muted sm:px-7">
              Payment, billing, price, discount, coupon and checkout code is also marked <strong className="font-semibold text-ink">Review carefully</strong>.
            </p>
          </Motion>
        </Reveal>
      </div>
    </section>
  );
}
