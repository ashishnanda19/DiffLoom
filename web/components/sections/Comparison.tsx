import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { CheckIcon, CrossIcon, DashIcon } from "../ui/icons";
import { Tag } from "../ui/Tag";

type Mark = "yes" | "part" | "no";
type Cell = { mark: Mark; note?: string; soon?: boolean };
type Row = { label: string; cells: [Cell, Cell, Cell] };

const columns = ["git diff in each terminal", "Per-session diff views in agent tools", "Diffloom"] as const;

const rows: Row[] = [
  { label: "All agents' changes in one window", cells: [{ mark: "no", note: "One diff per terminal" }, { mark: "part", note: "Per session or per checkout" }, { mark: "yes" }] },
  { label: "Groups related changes across sessions", cells: [{ mark: "no" }, { mark: "no", note: "Not documented" }, { mark: "yes", note: "And says why" }] },
  { label: "Flags two agents editing the same file", cells: [{ mark: "no" }, { mark: "no", note: "Worktrees can separate them" }, { mark: "yes" }] },
  { label: "Risk rules for secrets, skipped tests and pushes", cells: [{ mark: "no" }, { mark: "part", note: "AI review and permission prompts" }, { mark: "yes" }] },
  { label: "Works across Claude Code and Codex", cells: [{ mark: "yes", note: "Any tool" }, { mark: "part", note: "Some tools, not vendor apps" }, { mark: "part", note: "Claude Code first, Codex", soon: true }] },
  { label: "Revert with an automatic backup", cells: [{ mark: "no", note: "Back up by hand" }, { mark: "part", note: "Checkpoints in some tools" }, { mark: "yes" }] },
  { label: "Stays on your Mac", cells: [{ mark: "yes" }, { mark: "part", note: "Varies by tool" }, { mark: "yes", note: "AI review is opt-in" }] },
];

/* Ink and indigo, not red and green: colour is kept for risk in the product. */
const marks = {
  yes: { Icon: CheckIcon, label: "Yes", style: "bg-ink text-white" },
  part: { Icon: DashIcon, label: "Partly", style: "bg-line text-ink" },
  no: { Icon: CrossIcon, label: "No", style: "text-muted ring-1 ring-line" },
};

function Value({ cell, ours }: { cell: Cell; ours: boolean }) {
  const { Icon, label, style } = marks[cell.mark];
  return (
    <>
      <span className={`mx-auto grid size-6 place-items-center rounded-full ${ours && cell.mark === "yes" ? "bg-accent text-white" : style}`}>
        <Icon size={14} className={ours ? "tick" : undefined} />
        <span className="sr-only">{label}</span>
      </span>
      {cell.note ? (
        <span className="mt-1.5 block text-[11.5px] leading-4 text-muted md:text-[12.5px]">
          {cell.note} {cell.soon ? <Tag className="!bg-surface">Soon</Tag> : null}
        </span>
      ) : null}
    </>
  );
}

export function Comparison() {
  return (
    <section aria-labelledby="compare-title" className="section">
      <div className="shell">
        <SectionHeading id="compare-title" eyebrow="Don't I already have this?" first="Isn't this just" second="git diff?" />
        <Reveal from="scale">
          <div className="card overflow-hidden">
            {/* On small screens each row stacks; explicit roles keep it a table. */}
            <table role="table" className="block w-full md:table md:table-fixed">
              <caption className="sr-only">git diff, agent tool diff views and Diffloom compared</caption>
              <thead role="rowgroup" className="sr-only md:not-sr-only md:table-header-group">
                <tr role="row" className="md:border-b md:border-line">
                  <th role="columnheader" scope="col" className="w-[31%] px-6 py-5 text-left">
                    <span className="sr-only">Feature</span>
                  </th>
                  {columns.map((column, i) => (
                    <th key={column} role="columnheader" scope="col" className={`px-4 py-5 text-center text-[13.5px] leading-5 font-semibold ${i === 2 ? "bg-tint" : ""}`}>
                      {column}
                      {i === 2 ? <Tag className="mx-auto mt-1.5 !flex w-fit !bg-surface">In development</Tag> : null}
                    </th>
                  ))}
                </tr>
              </thead>
              <tbody role="rowgroup" className="block md:table-row-group">
                {rows.map((row, n) => (
                  <tr key={row.label} role="row" style={{ transitionDelay: `${n * 110}ms` }} className="cmp-row grid grid-cols-3 border-b border-line last:border-0 md:table-row">
                    <th role="rowheader" scope="row" className="col-span-3 px-4 pt-4 pb-2 text-left text-[14px] font-semibold md:px-6 md:py-4">
                      {row.label}
                    </th>
                    {row.cells.map((cell, i) => (
                      <td key={columns[i]} role="cell" className={`px-2 pt-1 pb-4 text-center align-top md:px-4 md:py-4 ${i === 2 ? "bg-tint" : ""}`}>
                        <span aria-hidden="true" className="mb-2 block py-1 text-[11px] font-semibold text-muted md:hidden">
                          {["git diff", "Agent tools", "Diffloom"][i]}
                        </span>
                        <Value cell={cell} ours={i === 2} />
                      </td>
                    ))}
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="mt-4 text-center text-[12.5px] text-muted">Based on public documentation, December 2026.</p>
        </Reveal>
      </div>
    </section>
  );
}
