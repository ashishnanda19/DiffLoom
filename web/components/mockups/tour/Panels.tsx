import { aiFindings, checkoutDiff, coupon, flaggedLine, flags, sessionList, type Tone } from "@/lib/demo";
import { Dot, Tag } from "../../ui/Tag";
import { Window } from "./Window";

/** Position in the entrance order of a panel's rows. */
const step = (index: number) => ({ animationDelay: `${index * 70}ms` });

export function GroupsView() {
  return (
    <Window active="groups" title={coupon.name} sub="3 sessions · 7 files · ready for review">
      <div className="grid gap-4 lg:grid-cols-[1.1fr_1fr]">
        <ul className="divide-y divide-line rounded-[12px] border border-line">
          {coupon.files.map((file, i) => (
            <li key={file.path} style={step(i)} className="row-in flex items-center gap-3 px-3 py-2 text-[12px]">
              <span className={`min-w-0 flex-1 truncate font-mono ${file.by.length > 1 ? "font-semibold text-red-ink" : ""}`}>{file.path}</span>
              {file.by.length > 1 ? <Tag tone="red">Overlap</Tag> : null}
              <span className="w-10 text-muted">{file.by.join(" + ")}</span>
              <span className="w-14 text-right tabular-nums">
                <span className="text-green-ink">+{file.add}</span> <span className="text-red-ink">-{file.del}</span>
              </span>
            </li>
          ))}
        </ul>
        <div className="rounded-[12px] bg-bg p-4">
          <p className="text-[13px] font-semibold">Why these files are grouped</p>
          <ul className="mt-3 space-y-3 text-[12.5px] leading-5">
            {coupon.reasons.map((reason, i) => (
              <li key={reason} style={step(i * 3 + 4)} className="row-in flex gap-2.5">
                <Dot tone="accent" className="mt-1.5" />
                {reason}
              </li>
            ))}
          </ul>
        </div>
      </div>
    </Window>
  );
}

export function DiffView() {
  const row = { add: "bg-green-soft", del: "bg-red-soft", ctx: "" };
  const sign = { add: "+", del: "-", ctx: " " };
  return (
    <Window active="diff" title="checkout.js" sub="Changed by session B · unified diff">
      <div className="grid gap-3 lg:grid-cols-[1fr_190px]">
        <div className="overflow-hidden rounded-[12px] border border-line font-mono text-[11px] leading-[1.9] md:text-[12px]">
          <p className="bg-tint px-3 text-accent">@@ -12,5 +12,6 @@</p>
          {checkoutDiff.map((line, i) => (
            <div key={i} style={step(i)} className={`row-in flex ${row[line.kind]} ${i === flaggedLine ? "flag-line outline-2 -outline-offset-2 outline-amber" : ""}`}>
              <span className="w-8 shrink-0 pr-1 text-right text-muted tabular-nums">{line.old ?? ""}</span>
              <span className="w-8 shrink-0 pr-2 text-right text-muted tabular-nums">{line.new ?? ""}</span>
              <span className="w-3 shrink-0">{sign[line.kind]}</span>
              <span className="min-w-0 flex-1 pr-2 break-words whitespace-pre-wrap">{line.text}</span>
            </div>
          ))}
        </div>
        <div style={step(11)} className="row-in self-start rounded-[12px] bg-amber-soft p-3 text-[12px] leading-5 text-amber-ink lg:mt-[92px]">
          <p className="font-semibold">Review carefully</p>
          <p>Rule R10: this line changes what the customer pays.</p>
        </div>
      </div>
    </Window>
  );
}

export function RiskView() {
  return (
    <Window active="risk" title="Flags" sub="Sorted by severity · every flag says why">
      <ul className="space-y-2">
        {flags.map((flag, i) => (
          <li key={flag.where} style={step(i * 2)} className="row-in flex flex-wrap items-center gap-x-3 gap-y-1 rounded-[12px] border border-line px-3.5 py-2.5">
            <Dot tone={flag.tone} className="size-2.5" />
            <span className="text-[13px] font-semibold">{flag.title}</span>
            <span className="font-mono text-[11.5px] text-muted">{flag.where}</span>
            <Tag tone={flag.tone} className="ml-auto">
              {flag.level}
            </Tag>
          </li>
        ))}
      </ul>
      <div style={step(9)} className="row-in mt-3 flex flex-wrap items-center gap-x-3 gap-y-1 rounded-[12px] border border-dashed border-accent/40 bg-tint/50 px-3.5 py-2.5">
        <Tag>Optional AI review</Tag>
        <span className="text-[13px] font-semibold">{aiFindings[0].title}</span>
        <span className="text-[11.5px] text-muted">Suggestion, verify yourself</span>
      </div>
    </Window>
  );
}

const stateTone: Record<(typeof sessionList)[number]["state"], Tone> = {
  Working: "accent",
  "Needs you": "amber",
  Done: "green",
  Stale: "grey",
};

export function SessionsView() {
  return (
    <Window active="sessions" title="Sessions" sub="Live state from each agent's hooks">
      <ul className="grid gap-2 lg:grid-cols-2">
        {sessionList.map((session, i) => (
          <li key={session.name} style={step(i)} className="row-in flex items-center gap-3 rounded-[12px] border border-line px-3.5 py-3">
            <Dot tone={stateTone[session.state]} className={`size-2.5 ${session.state === "Working" ? "live-dot" : ""}`} />
            <span className="min-w-0 flex-1">
              <span className="block truncate text-[13px] font-semibold">{session.name}</span>
              <span className="block truncate text-[11.5px] text-muted">
                Claude Code · {session.task} · {session.when}
              </span>
            </span>
            <Tag tone={stateTone[session.state]}>{session.state}</Tag>
          </li>
        ))}
      </ul>
    </Window>
  );
}
