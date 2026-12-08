import { coupon, sessions } from "@/lib/demo";
import { AgentLogo } from "../../ui/AgentLogo";
import { ArrowRightIcon } from "../../ui/icons";
import { LogoGlyph } from "../../ui/Logo";
import { Dot, Tag } from "../../ui/Tag";
import { at, doneAt, flight } from "./timeline";

/** When a file first lands, and how long after that beat starts. */
function arrival(path: string) {
  for (const session of sessions) {
    const index = (session.files as readonly string[]).indexOf(path);
    if (index >= 0) return { beat: doneAt[session.id], delay: flight.ms + index * flight.gap - 150 };
  }
  return { beat: at.grouped, delay: 0 };
}

/** The line under the group name: what has landed so far. */
function tally(beat: number) {
  if (beat >= at.grouped) return `${coupon.sessions.length} sessions · ${coupon.files.length} files`;
  const landed = coupon.files.filter((file) => beat >= arrival(file.path).beat).length;
  return landed ? `${landed} files so far` : "Waiting for the first agent to finish";
}

function status(beat: number) {
  if (beat >= at.sent) return "Fix on the way";
  if (beat >= at.grouped) return "1 group ready";
  if (beat >= doneAt.A) return "Collecting";
  return `Watching ${sessions.length} sessions`;
}

/** The menu bar popover: it fills up as sessions finish, then groups and flags. */
export function Collector({ beat }: { beat: number }) {
  const grouped = beat >= at.grouped;
  const flagged = beat >= at.flagged;
  const sent = beat >= at.sent;

  return (
    <div className="rounded-[20px] border border-white/70 bg-surface p-3 text-left shadow-float">
      <div className="flex items-center justify-between px-1.5 pt-0.5">
        <span className="flex items-center gap-2 text-[13.5px] font-semibold">
          <LogoGlyph height={14} />
          Diffloom
        </span>
        <span className="text-[12px] text-muted">{status(beat)}</span>
      </div>

      <div className="mt-3 grid grid-cols-3 gap-1.5">
        {sessions.map((session) => (
          <span key={session.id} className="flex items-center justify-center gap-1.5 rounded-full border border-line py-1 text-[11.5px] font-medium">
            <AgentLogo agent={session.agent} size={session.agent === "Codex" ? 16 : 13} />
            <span className="whitespace-nowrap">Agent {session.id}</span>
            <Dot tone={beat >= doneAt[session.id] ? "green" : "accent"} className={beat >= doneAt[session.id] ? "" : "demo-pulse"} />
          </span>
        ))}
      </div>

      <div className="mt-3 rounded-panel border border-line bg-bg p-3">
        <div className="flex items-center gap-2">
          <Dot tone={sent ? "amber" : flagged ? "red" : grouped ? "accent" : "grey"} className="size-2.5" />
          <span className="text-[15px] font-semibold tracking-[-0.01em]">{grouped ? coupon.name : "Incoming changes"}</span>
        </div>
        <p className="mt-0.5 text-[12px] text-muted">{tally(beat)}</p>
        <div className="mt-2 grid h-5">
          <span data-show={flagged && !sent} className="col-start-1 row-start-1 flex gap-1.5">
            <Tag tone="red">Overlap</Tag>
            <Tag tone="amber">Review carefully</Tag>
          </span>
          <span data-show={sent} data-late className="col-start-1 row-start-1">
            <Tag tone="amber">Sent back to Agent A</Tag>
          </span>
        </div>

        <ul className="mt-2.5 border-t border-line pt-2 font-mono text-[11.5px]">
          {coupon.files.map((file) => {
            const land = arrival(file.path);
            const here = beat >= land.beat;
            const clash = file.by.length > 1;
            const by = clash && beat < doneAt.B ? ["A"] : file.by;
            return (
              <li key={file.path} className="relative h-[23px]">
                <span aria-hidden="true" className={`absolute top-[9px] left-1.5 h-1.5 w-24 rounded-full bg-line ${here ? "invisible" : ""}`} />
                <span
                  data-show={here}
                  style={{ transitionDelay: beat === land.beat ? `${land.delay}ms` : "0ms" }}
                  className={`flex h-full items-center justify-between gap-2 rounded-[7px] px-1.5 ${flagged && clash ? "bg-red-soft font-semibold text-red-ink" : ""}`}
                >
                  <span className="truncate">{file.path}</span>
                  <span className={`shrink-0 ${flagged && clash ? "" : "text-muted"}`}>{by.join(" + ")}</span>
                </span>
              </li>
            );
          })}
        </ul>

        <p data-show={grouped} className="mt-2 rounded-[10px] bg-surface px-2.5 py-2 text-[11.5px] leading-4 text-muted">
          <span className="font-semibold text-ink">Grouped because </span>
          {coupon.reasons[0]}
        </p>
      </div>

      <div
        className={`mt-2.5 flex items-center justify-between rounded-full px-4 py-2.5 text-[12.5px] font-semibold transition-colors ${grouped ? "bg-ink text-white" : "bg-line/60 text-muted"}`}
      >
        Open review window
        <ArrowRightIcon size={15} />
      </div>
    </div>
  );
}
