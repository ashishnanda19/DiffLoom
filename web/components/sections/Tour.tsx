import Image from "next/image";
import type { CSSProperties } from "react";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tabs, type TabItem } from "../ui/Tabs";

/**
 * Real screenshots of the Mac app, taken from the "showcase" simulator scenario
 * (tools/sim/scenarios/showcase.json), so every flag shown is one the rules raised.
 * While the tabs turn, each picture drifts slowly towards `focus`.
 */
const shots = [
  {
    id: "groups",
    label: "Groups",
    caption: "Related changes from every session in one list, each with its risk and the reason.",
    alt: "The Groups page: four groups on the left, the red “Point the app at the staging API” group open with two critical flags, a changed .env file and a git push.",
    focus: "55% 35%",
  },
  {
    id: "diff",
    label: "Diff",
    caption: "Open any file to read its diff with the flags beside it, then approve or revert it.",
    alt: "The coupon group open with checkout.js beside it as a diff: lines removed in red, lines added in green, and a money-related flag above.",
    focus: "85% 35%",
  },
  {
    id: "risk",
    label: "Risk",
    caption: "Ten rules check every change, and show how many flags each one raised.",
    alt: "The Risk rules page: rules R1 to R10 with their severity. Sensitive file and Publishing command each raised one flag, Money-sensitive raised three.",
    focus: "45% 30%",
  },
  {
    id: "sessions",
    label: "Sessions",
    caption: "Who is working, who is waiting for you and who is done.",
    alt: "The Sessions board: a Codex session working, a Claude Code session waiting for you, and five finished sessions.",
    focus: "50% 25%",
  },
] as const;

const items: TabItem[] = shots.map(({ id, label, caption, alt, focus }, i) => ({
  id,
  label,
  caption,
  panel: (
    <div className="shot-frame overflow-hidden rounded-[14px] border border-line shadow-soft sm:rounded-[18px]">
      <Image
        src={`/tour/${id}.webp`}
        alt={alt}
        width={2640}
        height={1680}
        quality={90}
        priority={i === 0}
        sizes="(min-width: 1220px) 1120px, 96vw"
        className="shot block h-auto w-full"
        style={{ "--focus": focus } as CSSProperties}
      />
    </div>
  ),
}));

export function Tour() {
  return (
    <section id="review" aria-labelledby="review-title" className="section">
      <div className="shell">
        <SectionHeading id="review-title" eyebrow="A look inside" first="A review window" second="for the whole change." />
        <Reveal>
          <div data-scrub className="scrub">
            <Tabs items={items} label="Parts of the review window" />
          </div>
        </Reveal>
      </div>
    </section>
  );
}
