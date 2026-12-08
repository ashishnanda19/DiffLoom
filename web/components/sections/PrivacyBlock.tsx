import { CheckIcon } from "../ui/icons";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tag } from "../ui/Tag";

const local = ["Your code and diffs", "Your prompts", "Session history", "Everything the app stores"];

export function PrivacyBlock() {
  return (
    <section aria-labelledby="privacy-title" className="section">
      <div className="shell max-w-[960px]">
        <SectionHeading id="privacy-title" eyebrow="Private by design" first="Your code never leaves" second="your Mac." />
        <Reveal>
          <div className="grid gap-3 md:grid-cols-2">
            <div className="card p-6 sm:p-8">
              <h3 className="text-[19px] font-semibold tracking-[-0.015em]">Stays on your Mac</h3>
              <ul className="mt-5 space-y-3.5 text-[15.5px]">
                {local.map((item) => (
                  <li key={item} className="flex items-center gap-3">
                    <span className="grid size-6 shrink-0 place-items-center rounded-full bg-ink text-white">
                      <CheckIcon size={14} />
                    </span>
                    {item}
                  </li>
                ))}
              </ul>
            </div>
            <div className="rounded-card border border-accent/20 bg-tint p-6 sm:p-8">
              <h3 className="flex flex-wrap items-center gap-2.5 text-[19px] font-semibold tracking-[-0.015em]">
                Only if you choose <Tag className="!bg-surface">Optional</Tag>
              </h3>
              <p className="mt-5 text-[15.5px] leading-7">
                AI review sends one group&apos;s diff through your own Claude Code login, when you click.
              </p>
              <p className="mt-4 text-[14px] text-muted">Off by default.</p>
            </div>
          </div>
        </Reveal>
      </div>
    </section>
  );
}
