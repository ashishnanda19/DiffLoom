import { coupon, docsGroup } from "@/lib/demo";
import { ArrowRightIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";
import { Dot, Tag } from "../ui/Tag";

/** The menu bar popover: session chips on top, review groups below. */
export function Popover() {
  return (
    <div className="rounded-[20px] border border-white/70 bg-surface p-3 text-left shadow-float">
      <div className="flex items-center justify-between px-1.5 pt-0.5">
        <span className="flex items-center gap-2 text-[13px] font-semibold">
          <LogoMark size={18} />
          Diffloom
        </span>
        <span className="text-[12px] text-muted">1 group ready</span>
      </div>

      <div className="mt-3 flex flex-wrap gap-1 px-0.5 sm:gap-1.5">
        {["Agent A", "Agent B", "Agent C", "Agent D"].map((name) => (
          <span key={name} className="inline-flex items-center gap-1 rounded-full border border-line px-1.5 py-1 text-[11px] font-medium sm:gap-1.5 sm:px-2.5">
            <Dot tone="green" />
            {name}
          </span>
        ))}
      </div>

      <div className="mt-3 rounded-panel border border-line bg-bg p-3.5">
        <div className="flex items-center gap-2">
          <Dot tone="red" className="size-2.5" />
          <span className="text-[15px] font-semibold tracking-[-0.01em]">{coupon.name}</span>
        </div>
        <p className="mt-1 text-[12px] text-muted">
          {coupon.sessions.length} sessions · {coupon.files.length} files
        </p>
        <div className="mt-2.5 flex flex-wrap gap-1.5">
          <Tag tone="red">Overlap</Tag>
          <Tag tone="amber">Review carefully</Tag>
        </div>
        <ul className="mt-3 space-y-1 border-t border-line pt-3 font-mono text-[11px] text-muted">
          {coupon.files.slice(0, 4).map((file) => (
            <li key={file.path} className="flex items-center justify-between gap-3">
              <span className={file.by.length > 1 ? "font-semibold text-red-ink" : "text-ink"}>{file.path}</span>
              <span>{file.by.join(" + ")}</span>
            </li>
          ))}
          <li>and {coupon.files.length - 4} more</li>
        </ul>
        <p className="mt-3 rounded-[10px] bg-surface px-2.5 py-2 text-[11.5px] leading-4 text-muted">
          <span className="font-semibold text-ink">Grouped because </span>
          {coupon.reasons[0]}
        </p>
      </div>

      <div className="mt-2 flex items-center gap-2 rounded-panel border border-line px-3.5 py-3">
        <Dot tone="green" className="size-2.5" />
        <span className="text-[14px] font-semibold">{docsGroup.name}</span>
        <span className="text-[12px] text-muted">{docsGroup.files} files</span>
        <Tag tone="grey" className="ml-auto">
          Reviewed
        </Tag>
      </div>

      <div className="mt-2.5 flex items-center justify-between rounded-full bg-ink px-4 py-2.5 text-[12.5px] font-semibold text-white">
        Open review window
        <ArrowRightIcon size={15} />
      </div>
    </div>
  );
}
