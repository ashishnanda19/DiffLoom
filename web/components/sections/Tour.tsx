import { DiffView, GroupsView, RiskView, SessionsView } from "../mockups/tour/Panels";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { Tabs, type TabItem } from "../ui/Tabs";

const items: TabItem[] = [
  { id: "groups", label: "Groups", caption: "Related changes from every session, in one list with the reason.", panel: <GroupsView /> },
  { id: "diff", label: "Diff", caption: "A unified diff with the flagged line marked where you read it.", panel: <DiffView /> },
  { id: "risk", label: "Risk", caption: "The worst problems first, each with the file and the session.", panel: <RiskView /> },
  { id: "sessions", label: "Sessions", caption: "Who is working, who is waiting for you and who is done.", panel: <SessionsView /> },
];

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
