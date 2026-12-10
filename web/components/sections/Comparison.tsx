import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { CheckIcon, CrossIcon } from "../ui/icons";
import { Tag } from "../ui/Tag";

/** What you get after downloading, next to plain git diff. Only what the app does today. */
const rows: { label: string; git: boolean }[] = [
  { label: "Every agent's changes in one window", git: false },
  { label: "Related changes grouped, with the reason", git: false },
  { label: "Risky changes and overlapping edits flagged", git: false },
  { label: "Revert with an automatic backup", git: false },
  { label: "Stays on your Mac", git: true },
];

function Mark({ yes, ours }: { yes: boolean; ours?: boolean }) {
  const Icon = yes ? CheckIcon : CrossIcon;
  const style = !yes ? "text-muted ring-1 ring-line" : ours ? "bg-accent text-white" : "bg-ink text-white";
  return (
    <span className={`mx-auto grid size-6 place-items-center rounded-full ${style}`}>
      <Icon size={14} className={ours ? "tick" : undefined} />
      <span className="sr-only">{yes ? "Yes" : "No"}</span>
    </span>
  );
}

export function Comparison() {
  return (
    <section aria-labelledby="compare-title" className="section">
      <div className="shell">
        <SectionHeading id="compare-title" eyebrow="Don't I already have this?" first="Isn't this just" second="git diff?" />
        <Reveal from="scale">
          <div className="glow card mx-auto max-w-[760px] overflow-hidden">
            <table className="w-full table-fixed">
              <caption className="sr-only">git diff and Diffloom compared</caption>
              <thead>
                <tr className="border-b border-line">
                  <th scope="col" className="px-5 py-4 text-left sm:px-6">
                    <span className="sr-only">Feature</span>
                  </th>
                  <th scope="col" className="w-16 px-1 py-4 text-center text-[13px] font-semibold sm:w-32 sm:px-2">
                    git diff
                  </th>
                  <th scope="col" className="w-[104px] bg-tint px-1 py-4 text-center text-[13px] font-semibold sm:w-36 sm:px-2">
                    Diffloom
                    <Tag className="mx-auto mt-1 !flex w-fit !bg-surface !text-[10.5px]">In development</Tag>
                  </th>
                </tr>
              </thead>
              <tbody>
                {rows.map((row, n) => (
                  <tr key={row.label} style={{ transitionDelay: `${n * 90}ms` }} className="cmp-row border-b border-line last:border-0">
                    <th scope="row" className="px-4 py-3.5 text-left text-[14px] leading-5 font-medium sm:px-6">
                      {row.label}
                    </th>
                    <td className="px-2 py-3.5 text-center">
                      <Mark yes={row.git} />
                    </td>
                    <td className="bg-tint px-2 py-3.5 text-center">
                      <Mark yes ours />
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="mt-4 text-center text-[13px] text-muted">Works with Claude Code and Codex.</p>
        </Reveal>
      </div>
    </section>
  );
}
