import { sessionList } from "@/lib/demo";
import { Dot, Tag } from "../../ui/Tag";

const chip = "rounded-[10px] border border-line bg-surface px-3 py-1.5 font-mono text-[11.5px] font-semibold shadow-chip";

export function GroupedMock() {
  return (
    <div className="flex h-full items-center justify-center p-4">
      <div className="relative w-full max-w-[420px] rounded-panel border border-dashed border-accent/45 bg-surface/60 px-3 pt-8 pb-4">
        <span className="absolute -top-3 left-4 rounded-full bg-accent px-3 py-1 text-[11px] font-semibold text-white">Coupon feature</span>
        <div className="flex justify-center">
          <span className={chip}>coupon.js</span>
        </div>
        <svg viewBox="0 0 300 40" preserveAspectRatio="none" className="mx-auto block h-10 w-[70%]">
          <path d="M150 0 C150 22 8 16 8 40M150 0 C150 22 292 16 292 40" fill="none" stroke="#4f46e5" strokeWidth="1.5" vectorEffect="non-scaling-stroke" />
        </svg>
        <div className="flex justify-between gap-2">
          <span className={chip}>checkout.js</span>
          <span className={chip}>coupon.test.js</span>
        </div>
      </div>
    </div>
  );
}

export function RiskMock() {
  const rows = [
    { text: ".env touched", tone: "red" },
    { text: "Test skipped", tone: "red" },
    { text: "git push ran", tone: "red" },
    { text: "New dependency", tone: "amber" },
  ] as const;
  return (
    <ul className="flex h-full flex-col items-center justify-center gap-2.5 p-4">
      {rows.map((row, i) => (
        <li
          key={row.text}
          className={`flex w-[200px] items-center gap-2.5 rounded-full border border-line bg-surface px-3.5 py-2 text-[13px] font-semibold shadow-chip ${i % 2 ? "translate-x-3" : "-translate-x-3"}`}
        >
          <Dot tone={row.tone} />
          {row.text}
        </li>
      ))}
    </ul>
  );
}

export function SessionsMock() {
  const columns = [
    { title: "Working", tone: "accent" },
    { title: "Needs you", tone: "amber" },
    { title: "Done", tone: "green" },
  ] as const;
  return (
    <div className="grid h-full grid-cols-3 gap-2 p-3">
      {columns.map((column) => (
        <div key={column.title} className="min-w-0">
          <p className="mb-2 flex items-center gap-1.5 text-[11px] font-semibold whitespace-nowrap">
            <Dot tone={column.tone} />
            {column.title}
          </p>
          <ul className="space-y-1.5">
            {sessionList
              .filter((session) => session.state === column.title)
              .slice(0, 3)
              .map((session) => (
                <li key={session.name} className="rounded-[10px] border border-line bg-surface px-2 py-1.5 shadow-chip">
                  <p className="truncate text-[11px] font-semibold">{session.name.replace(/^Agent \w: /, "")}</p>
                  <p className="truncate text-[10.5px] text-muted">{session.task}</p>
                </li>
              ))}
          </ul>
        </div>
      ))}
    </div>
  );
}

export function OverlapMock() {
  const rows = [
    { who: "A", range: "lines 14 to 22", left: "12%", width: "52%" },
    { who: "B", range: "lines 18 to 27", left: "40%", width: "52%" },
  ];
  return (
    <div className="flex h-full flex-col justify-center gap-3 px-5">
      <p className="flex items-center justify-between font-mono text-[12px] font-semibold">
        cart.js
        <Tag tone="red">18 to 22 overlap</Tag>
      </p>
      <div className="relative space-y-3 rounded-[12px] border border-line bg-surface p-3">
        <span aria-hidden="true" className="absolute inset-y-0 left-[calc(12px+(100%-24px)*0.4)] w-[calc((100%-24px)*0.24)] border-x border-dashed border-red bg-red-soft/80" />
        {rows.map((row) => (
          <div key={row.who} className="relative flex items-center gap-2.5">
            <span className="grid size-6 shrink-0 place-items-center rounded-full bg-ink text-[11px] font-bold text-white">{row.who}</span>
            <span className="relative block h-6 flex-1">
              <span className="absolute inset-y-1 rounded-full bg-accent" style={{ left: row.left, width: row.width }} />
            </span>
          </div>
        ))}
      </div>
      <p className="text-center text-[11.5px] text-muted">A wrote lines 14 to 22. B wrote 18 to 27.</p>
    </div>
  );
}
