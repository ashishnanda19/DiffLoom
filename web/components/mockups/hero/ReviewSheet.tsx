import { cartClash } from "@/lib/demo";
import { CheckIcon } from "../../ui/icons";
import { Tag } from "../../ui/Tag";
import { at } from "./timeline";

const rows = { ctx: "", add: "bg-green-soft", del: "bg-red-soft" };
const signs = { ctx: " ", add: "+", del: "-" };

/** The review window that slides over the terminals in the last step. */
export function ReviewSheet({ beat }: { beat: number }) {
  const open = beat >= at.review && beat < at.sent;
  const sent = beat >= at.sent;

  return (
    <div
      data-show={open}
      // Stay a moment after the click, so the result of pressing it can be seen.
      style={{ transitionDelay: sent ? "1100ms" : "0ms" }}
      className="demo-review absolute inset-x-3 bottom-3 z-30 overflow-hidden rounded-panel border border-line bg-surface text-left shadow-float sm:inset-x-5 lg:top-[92px] lg:right-[446px] lg:bottom-auto lg:left-7"
    >
      <div className="flex flex-wrap items-center gap-x-2.5 gap-y-1 border-b border-line px-4 py-3">
        <span className="font-mono text-[13px] font-semibold">cart.js</span>
        <Tag tone="red">Overlap, lines 18 to 22</Tag>
        <span className="ml-auto text-[11.5px] text-muted">Agent A, then Agent B</span>
      </div>
      <div className="py-2 font-mono text-[10.5px] leading-[2] sm:text-[12px]">
        {cartClash.map((row, i) => (
          <div key={i} className={`flex items-start gap-2 px-3 ${rows[row.kind]}`}>
            <span className="w-5 shrink-0 text-right text-muted">{row.line}</span>
            <span className="w-2 shrink-0">{signs[row.kind]}</span>
            <span className="min-w-0 flex-1 break-words whitespace-pre-wrap">{row.text}</span>
            <span className="w-3 shrink-0 text-right font-semibold">{row.by}</span>
          </div>
        ))}
      </div>
      <p className="mx-3 rounded-[10px] bg-amber-soft px-3 py-2 text-[12px] leading-5 text-amber-ink">
        Both sessions changed this line. Agent B&apos;s version replaced Agent A&apos;s.
      </p>
      <div className="flex justify-end gap-2 p-3">
        <span className="rounded-full border border-line px-3 py-2 text-[12.5px] font-semibold whitespace-nowrap sm:px-4">Mark reviewed</span>
        <span className="relative">
          <span
            className={`flex items-center gap-1.5 rounded-full bg-ink px-3 py-2 text-[12.5px] sm:px-4 font-semibold whitespace-nowrap text-white transition-transform duration-150 ${sent ? "scale-95" : ""}`}
          >
            {sent ? <CheckIcon size={14} /> : null}
            {sent ? "Prompt sent" : "Send back to Agent A"}
          </span>
          <svg
            width="20"
            height="22"
            viewBox="0 0 20 22"
            className={`absolute top-1/2 left-1/2 drop-shadow-md transition-transform duration-700 ease-out ${beat >= at.point ? "translate-x-0 translate-y-0" : "-translate-x-28 translate-y-12"}`}
          >
            <path d="M3 2v15l4.2-3.6 2.6 6 3.1-1.4-2.6-5.8H16z" fill="#ffffff" stroke="#0e1220" strokeWidth="1.5" strokeLinejoin="round" />
          </svg>
        </span>
      </div>
    </div>
  );
}
