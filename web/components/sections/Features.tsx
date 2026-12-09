import type { ComponentType } from "react";
import { AiReviewMock, RevertMock, SendBackMock } from "../mockups/bento/Actions";
import { GroupedMock, OverlapMock, RiskMock, SessionsMock } from "../mockups/bento/Overview";
import { Motion } from "../motion/Motion";
import { Spotlight } from "../motion/Spotlight";
import { Ambient } from "./Ambient";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tag } from "../ui/Tag";

type Card = { title: string; body: string; Mock: ComponentType; span: string; optional?: boolean; grows?: boolean };

const cards: Card[] = [
  {
    title: "Grouped by what belongs together",
    body: "Files that call each other, test each other or came from one prompt land in one review, with the reason written out.",
    Mock: GroupedMock,
    span: "md:col-span-2 lg:col-span-8",
  },
  {
    title: "Risk, flagged",
    body: "Secrets, skipped tests, pushes and new dependencies are called out before you read a line.",
    Mock: RiskMock,
    span: "lg:col-span-4",
  },
  {
    title: "Every session at a glance",
    body: "See which agents are working, which are waiting on you and which are done.",
    Mock: SessionsMock,
    span: "lg:col-span-4",
  },
  {
    title: "Overlaps caught",
    body: "Two sessions on the same lines are marked red before one quietly overwrites the other.",
    Mock: OverlapMock,
    span: "lg:col-span-4",
  },
  {
    title: "Revert with a safety net",
    body: "Undo a file or a single hunk. A backup is saved first, so you can take the revert back.",
    Mock: RevertMock,
    span: "lg:col-span-4",
  },
  {
    title: "Send it back in one click",
    body: "Turn flags into a ready-made prompt, copy it, or resume that Claude Code session.",
    Mock: SendBackMock,
    span: "md:col-span-2 lg:col-span-4",
  },
  {
    title: "AI review, only when you ask",
    body: "A second pass for logic that rules cannot see, across the files of one group.",
    Mock: AiReviewMock,
    span: "md:col-span-2 lg:col-span-8",
    optional: true,
    grows: true,
  },
];

export function Features() {
  return (
    <section id="features" aria-labelledby="features-title" className="section relative isolate">
      <Ambient side="left" />
      <div className="shell">
        <SectionHeading id="features-title" eyebrow="Features" first="Know what your agents changed." second="Without opening every terminal." />
        <Spotlight className="grid gap-3 md:grid-cols-2 lg:grid-cols-12">
          {cards.map(({ title, body, Mock, span, optional, grows }, i) => (
            <Reveal key={title} className={span} from="scale" delay={i * 80}>
              <article className="spot card flex h-full flex-col p-2">
                <div role="presentation" aria-hidden="true" className={`overflow-hidden rounded-panel bg-bg ${grows ? "min-h-[232px] py-4 sm:h-[232px] sm:py-0" : "h-[232px]"}`}>
                  <Motion className="h-full">
                    <Mock />
                  </Motion>
                </div>
                <div className="px-3.5 pt-4 pb-3">
                  <h3 className="flex flex-wrap items-center gap-2 text-[17px] font-semibold tracking-[-0.01em]">
                    {title}
                    {optional ? <Tag>Optional</Tag> : null}
                  </h3>
                  <p className="mt-1.5 text-[14.5px] leading-6 text-pretty text-muted">{body}</p>
                </div>
              </article>
            </Reveal>
          ))}
        </Spotlight>
      </div>
    </section>
  );
}
