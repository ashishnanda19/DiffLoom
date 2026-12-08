import type { CSSProperties } from "react";
import { sessionList } from "@/lib/demo";
import { Dot, Tag } from "../../ui/Tag";

const chip = "rounded-[10px] border border-line bg-surface px-3 py-1.5 font-mono text-[11.5px] font-semibold shadow-chip";
const vars = (values: Record<string, string>) => values as CSSProperties;

/** Loose files drift together, get threads drawn between them, then a group name. */
export function GroupedMock() {
  return (
    <div className="flex h-full items-center justify-center p-4">
      <div className="relative w-full max-w-[420px] px-3 pt-8 pb-4">
        <span aria-hidden="true" className="fx-late absolute inset-0 rounded-panel border border-dashed border-accent/45 bg-surface/60" />
        <span className="fx-late absolute -top-3 left-4 rounded-full bg-accent px-3 py-1 text-[11px] font-semibold text-white">Coupon feature</span>
        <div className="relative flex justify-center">
          <span className={`fx-gather ${chip}`} style={vars({ "--x": "-120px", "--y": "34px", "--r": "-9deg" })}>
            coupon.js
          </span>
        </div>
        <svg viewBox="0 0 300 40" preserveAspectRatio="none" className="relative mx-auto block h-10 w-[70%]" fill="none" stroke="#4f46e5" strokeWidth="2">
          <path className="fx-draw-late" pathLength={1} d="M150 0 C150 22 8 16 8 40" />
          <path className="fx-draw-late" pathLength={1} d="M150 0 C150 22 292 16 292 40" />
        </svg>
        <div className="relative flex justify-between gap-2">
          <span className={`fx-gather ${chip}`} style={vars({ "--x": "74px", "--y": "-58px", "--r": "8deg" })}>
            checkout.js
          </span>
          <span className={`fx-gather ${chip}`} style={vars({ "--x": "-30px", "--y": "-78px", "--r": "-6deg" })}>
            coupon.test.js
          </span>
        </div>
      </div>
    </div>
  );
}

/** A scan line passes and each problem is named as it goes by. */
export function RiskMock() {
  const rows = [
    { text: ".env touched", tone: "red" },
    { text: "Test skipped", tone: "red" },
    { text: "git push ran", tone: "red" },
    { text: "New dependency", tone: "amber" },
  ] as const;
  return (
    <div className="relative h-full">
      <span aria-hidden="true" className="fx-scan absolute inset-x-6 h-px bg-accent shadow-[0_0_14px_3px_rgba(79,70,229,0.45)]" />
      <ul className="flex h-full flex-col items-center justify-center gap-2.5 p-4">
        {rows.map((row, i) => (
          <li
            key={row.text}
            style={vars({ "--d": `${0.5 + i * 0.55}s` })}
            className={`fx-pop flex w-[200px] items-center gap-2.5 rounded-full border border-line bg-surface px-3.5 py-2 text-[13px] font-semibold shadow-chip ${i % 2 ? "translate-x-3" : "-translate-x-3"}`}
          >
            <Dot tone={row.tone} />
            {row.text}
          </li>
        ))}
      </ul>
    </div>
  );
}

/** One session walks across the board while the others wait where they are. */
export function SessionsMock() {
  const columns = [
    { title: "Working", tone: "accent" },
    { title: "Needs you", tone: "amber" },
    { title: "Done", tone: "green" },
  ] as const;
  const card = "rounded-[10px] border border-line bg-surface px-2 py-1.5 shadow-chip";
  const first = (state: string) => sessionList.find((session) => session.state === state);

  return (
    <div className="grid h-full grid-cols-3 gap-2 p-3">
      {columns.map((column, i) => {
        const session = first(column.title);
        return (
          <div key={column.title} className="min-w-0">
            <p className="mb-2 flex items-center gap-1.5 text-[11px] font-semibold whitespace-nowrap">
              <Dot tone={column.tone} />
              {column.title}
            </p>
            {session ? (
              <div className={card}>
                <p className="truncate text-[11px] font-semibold">{session.name.replace(/^Agent \w: /, "")}</p>
                <p className="truncate text-[10.5px] text-muted">{session.task}</p>
              </div>
            ) : null}
            {i === 0 ? (
              // Rests in the Done column; the animation starts it back under Working.
              <div className={`fx-march relative mt-1.5 translate-none border-accent/50 [transform:translateX(calc(200%+16px))] ${card}`}>
                <p className="truncate text-[11px] font-semibold">coupon tests</p>
                <p className="relative h-4 text-[10.5px] font-semibold">
                  <span className="fx-s1 absolute inset-0 text-accent">writing</span>
                  <span className="fx-s2 absolute inset-0 text-amber-ink">asking you</span>
                  <span className="fx-s3 absolute inset-0 text-green-ink">done</span>
                </p>
              </div>
            ) : null}
          </div>
        );
      })}
    </div>
  );
}

/** A writes its lines, B writes over some of them, and the shared stretch lights up. */
export function OverlapMock() {
  const rows = [
    { who: "A", left: "12%", width: "52%", motion: "fx-grow" },
    { who: "B", left: "40%", width: "52%", motion: "fx-grow-late" },
  ];
  return (
    <div className="flex h-full flex-col justify-center gap-3 px-5">
      <p className="flex items-center justify-between font-mono text-[12px] font-semibold">
        cart.js
        <span className="fx-late">
          <Tag tone="red">18 to 22 overlap</Tag>
        </span>
      </p>
      <div className="relative space-y-3 rounded-[12px] border border-line bg-surface p-3">
        <span aria-hidden="true" className="fx-late absolute inset-y-0 left-[calc(12px+(100%-24px)*0.4)] w-[calc((100%-24px)*0.24)] border-x border-dashed border-red bg-red-soft/80" />
        {rows.map((row) => (
          <div key={row.who} className="relative flex items-center gap-2.5">
            <span className="grid size-6 shrink-0 place-items-center rounded-full bg-ink text-[11px] font-bold text-white">{row.who}</span>
            <span className="relative block h-6 flex-1">
              <span className={`absolute inset-y-1 rounded-full bg-accent ${row.motion}`} style={{ left: row.left, width: row.width }} />
            </span>
          </div>
        ))}
      </div>
      <p className="text-center text-[11.5px] text-muted">A wrote lines 14 to 22. B wrote 18 to 27.</p>
    </div>
  );
}
