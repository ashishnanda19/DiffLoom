import { aiFindings, sendBackPrompt } from "@/lib/demo";
import { CheckIcon, FlagIcon } from "../../ui/icons";
import { Tag } from "../../ui/Tag";

/* Controls inside mockups are pictures, so they are spans, not buttons. */
const pill = "inline-flex items-center rounded-full px-3 py-1 text-[11.5px] font-semibold";

export function RevertMock() {
  return (
    <div className="flex h-full flex-col justify-center gap-3 px-4">
      <div className="overflow-hidden rounded-[12px] border border-line bg-surface font-mono text-[11px] leading-6 shadow-chip">
        <div className="flex items-center justify-between border-b border-line px-3 py-1.5">
          <span className="font-semibold">cart.js</span>
          <span className={`${pill} border border-line font-sans`}>Revert</span>
        </div>
        <p className="bg-red-soft px-3 text-red-ink">- total = sum(items);</p>
        <p className="bg-green-soft px-3 text-green-ink">+ total = sum(items) - off;</p>
      </div>
      <div className="mx-auto flex items-center gap-2 rounded-full bg-ink py-1.5 pr-4 pl-3 text-[12px] font-medium text-white shadow-chip">
        <CheckIcon size={14} />
        Backup saved
        <span className="ml-1 font-semibold underline">Undo</span>
      </div>
    </div>
  );
}

export function SendBackMock() {
  return (
    <div className="flex h-full flex-col justify-center gap-2.5 px-4">
      <div className="rounded-[12px] border border-line bg-surface p-3 text-[12px] leading-[1.6] shadow-chip">{sendBackPrompt}</div>
      <div className="flex flex-wrap justify-end gap-2">
        <span className={`${pill} border border-line bg-surface`}>Copy</span>
        <span className={`${pill} bg-ink text-white`}>Resume in Terminal</span>
      </div>
    </div>
  );
}

export function AiReviewMock() {
  return (
    <div className="flex h-full flex-col justify-center gap-2.5 px-4 sm:px-8">
      {aiFindings.map((finding, i) => (
        <div key={finding.title} className="flex items-start gap-2.5 rounded-[12px] border border-line bg-surface p-3 shadow-chip">
          <FlagIcon size={16} className={`mt-0.5 shrink-0 ${i === 0 ? "text-red" : "text-amber"}`} />
          <div className="min-w-0">
            <p className="text-[13px] leading-5 font-semibold">{finding.title}</p>
            <p className="mt-0.5 flex flex-wrap items-center gap-2 text-[11px] text-muted">
              <span className="font-mono">{finding.file}</span>
              <Tag tone="grey">AI suggestion, verify yourself</Tag>
            </p>
          </div>
        </div>
      ))}
      <p className="text-center text-[12px] text-muted">Runs through your own Claude Code login. Off by default.</p>
    </div>
  );
}
