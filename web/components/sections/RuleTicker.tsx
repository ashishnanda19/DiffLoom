import { Motion } from "../motion/Motion";
import { Dot } from "../ui/Tag";

/** The rules Diffloom is specified to run (docs/SPEC.md, "Risk rules"), plus overlap. */
const rules = [
  { text: "Two agents on the same lines", tone: "red" },
  { text: ".env and key files", tone: "red" },
  { text: "Secret-looking text", tone: "red" },
  { text: "Skipped or deleted tests", tone: "red" },
  { text: "git push and npm publish", tone: "red" },
  { text: "CI and infrastructure files", tone: "amber" },
  { text: "New dependencies", tone: "amber" },
  { text: "Database migrations", tone: "amber" },
  { text: "rm -rf and DROP TABLE", tone: "amber" },
  { text: "Large deletions", tone: "amber" },
  { text: "Payment and pricing code", tone: "amber" },
] as const;

function Row({ copy = false }: { copy?: boolean }) {
  return (
    <ul aria-hidden={copy} className={`flex shrink-0 gap-3 pr-3 ${copy ? "ticker-copy" : "flex-wrap justify-center motion-safe:flex-nowrap"}`}>
      {rules.map((rule) => (
        <li key={rule.text} className="flex items-center gap-2 rounded-full border border-line bg-surface px-4 py-2 text-[13.5px] font-semibold whitespace-nowrap shadow-chip">
          <Dot tone={rule.tone} />
          {rule.text}
        </li>
      ))}
    </ul>
  );
}

export function RuleTicker() {
  return (
    <section aria-labelledby="rules-title" className="pt-14 md:pt-20">
      <h2 id="rules-title" className="shell text-center text-[14px] font-semibold text-muted">
        Built to catch these before you read a line
      </h2>
      <Motion className="ticker-wrap mt-5 py-3">
        <div className="ticker">
          <Row />
          <Row copy />
        </div>
      </Motion>
    </section>
  );
}
