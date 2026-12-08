import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tag } from "../ui/Tag";

/* The rules Diffloom is specified to run: docs/SPEC.md, "Overlap detection" and "Risk rules". */
const levels = [
  {
    name: "Critical",
    tone: "red",
    effect: "Turns the group red",
    rules: [
      { name: "Overlapping edits", look: "Two sessions on the same lines" },
      { name: "Sensitive files", look: ".env, *.pem, id_rsa, credentials" },
      { name: "Secrets added", look: "AKIA…, sk-…, BEGIN PRIVATE KEY" },
      { name: "Weakened tests", look: ".skip, xit, removed assertions" },
      { name: "Push and publish", look: "git push, npm publish, terraform apply" },
    ],
  },
  {
    name: "Warning",
    tone: "amber",
    effect: "Turns the group yellow",
    rules: [
      { name: "CI and infrastructure", look: ".github/workflows, Dockerfile, Terraform" },
      { name: "Dependencies", look: "package.json, requirements.txt, Package.swift" },
      { name: "Migrations", look: "Migration and schema files" },
      { name: "Destructive commands", look: "rm -rf, DROP TABLE, chmod 777" },
      { name: "Large deletions", look: "Over 200 lines or 40% of a file" },
    ],
  },
] as const;

export function RiskRules() {
  return (
    <section aria-labelledby="rules-title" className="section">
      <div className="shell">
        <SectionHeading id="rules-title" eyebrow="Risk rules" first="Caught before" second="you read a line." />
        <Reveal>
          <div className="card mx-auto max-w-[1040px] overflow-hidden">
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
                    {level.rules.map((rule) => (
                      <li key={rule.name} className="rule-row px-5 py-4 sm:px-7">
                        <p className="text-[15px] font-semibold tracking-[-0.01em]">{rule.name}</p>
                        <p className="mt-1 font-mono text-[12px] leading-5 text-muted">{rule.look}</p>
                      </li>
                    ))}
                  </ul>
                </div>
              ))}
            </div>
            <p className="border-t border-line bg-bg/60 px-5 py-4 text-center text-[13.5px] leading-6 text-muted sm:px-7">
              Payment, billing, price, discount, coupon and checkout code is also marked <strong className="font-semibold text-ink">Review carefully</strong>.
            </p>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
