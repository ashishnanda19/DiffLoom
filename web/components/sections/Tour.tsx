"use client";

import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tabs, type TabItem } from "../ui/Tabs";
import { TourClip } from "./TourClip";

/**
 * Screen recordings of the Mac app while the "showcase" simulator scenario runs
 * (tools/sim/scenarios/showcase.json), so every change and flag shown is real.
 * Each tab stays as long as its clip.
 */
const clips = [
  {
    id: "groups",
    label: "Groups",
    caption: "As the agents work, related changes from every session gather into groups, each with its risk.",
    alt: "The Groups page filling in live: a coupon group turns yellow, a staging API group turns red, a README group is green and a search group is still in progress.",
    duration: 8000,
  },
  {
    id: "diff",
    label: "Diff",
    caption: "Open each file's diff beside its group, then approve it.",
    alt: "The coupon group open: coupon.js, checkout.js and coupon.test.js open one after another as diffs, and two of them are approved.",
    duration: 8600,
  },
  {
    id: "risk",
    label: "Risk",
    caption: "Ten rules check every change. The red group shows which file and session set them off.",
    alt: "The Risk rules table counting flags as they arrive: Sensitive file 1, Publishing command 1, Money-sensitive 3. Then the red group with its .env and git push flags.",
    duration: 8600,
  },
  {
    id: "sessions",
    label: "Sessions",
    caption: "Sessions move from Working to Needs you to Done as the agents go.",
    alt: "The Sessions board filling in live: cards appear under Working, one waits under Needs you, and finished sessions move to Done.",
    duration: 8200,
  },
] as const;

const items: TabItem[] = clips.map(({ id, label, caption, alt, duration }) => ({
  id,
  label,
  caption,
  duration,
  panel: (state) => <TourClip id={id} label={alt} {...state} />,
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
