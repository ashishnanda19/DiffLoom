import { terminals } from "@/lib/demo";
import { BatteryIcon, WifiIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";
import { Tag } from "../ui/Tag";
import { Popover } from "./Popover";
import { Terminal } from "./Terminal";

const places = [
  "left-[4%] top-[88px] w-[430px]",
  "left-[9%] top-[260px] w-[430px]",
  "left-[3%] top-[432px] w-[430px]",
];

/** Threads from each terminal into the popover. Drawn for the 1120px scene only. */
function Threads() {
  const paths = [
    "M474 154 C 590 154, 580 232, 676 232",
    "M530 326 C 610 326, 590 244, 676 244",
    "M464 498 C 600 498, 560 256, 676 256",
  ];
  return (
    <svg className="absolute inset-0 hidden h-full w-full min-[1200px]:block" viewBox="0 0 1120 640" preserveAspectRatio="none">
      {paths.map((d) => (
        <path key={d} d={d} className="hero-thread" pathLength={1} fill="none" stroke="#ffffff" strokeWidth="2.5" strokeLinecap="round" />
      ))}
      <circle cx="676" cy="244" r="5" fill="#ffffff" />
    </svg>
  );
}

function MenuBar() {
  return (
    <div className="relative z-10 flex h-9 items-center justify-between bg-white/62 px-4 text-[12px] font-medium text-ink backdrop-blur-md">
      <div className="flex gap-4">
        <span className="font-bold">Finder</span>
        <span className="hidden sm:inline">File</span>
        <span className="hidden sm:inline">Edit</span>
        <span className="hidden sm:inline">View</span>
        <span className="hidden md:inline">Window</span>
      </div>
      <div className="flex items-center gap-4">
        <span className="relative flex items-center">
          <LogoMark size={18} />
          <span className="absolute -top-1.5 -right-2.5 grid size-4 place-items-center rounded-full bg-ink text-[10px] font-bold text-white">
            <span className="hero-badge-zero col-start-1 row-start-1">0</span>
            <span className="hero-badge-one col-start-1 row-start-1">1</span>
          </span>
        </span>
        <WifiIcon size={15} />
        <BatteryIcon size={17} />
        <span className="tabular-nums">Wed 9:41</span>
      </div>
    </div>
  );
}

export function DesktopScene() {
  return (
    <div
      role="img"
      aria-label="A Mac desktop. The Diffloom menu bar icon shows 1. Its popover lists a red group, Coupon feature, with 3 sessions, 7 files, an overlap and a review carefully tag, and a reviewed group, Docs cleanup. Three terminal windows run behind it."
      className="relative overflow-hidden rounded-[28px] border border-white/60 shadow-soft"
      style={{
        background:
          "radial-gradient(90% 70% at 18% 8%, rgba(255,255,255,0.85), transparent 62%), linear-gradient(168deg, #cfe9ff 0%, #b9d2ff 34%, #9aa0f6 68%, #5a51e8 100%)",
      }}
    >
      <div aria-hidden="true" className="relative min-h-[600px] md:h-[640px]">
        <MenuBar />
        <Threads />
        {terminals.map((term, i) => (
          <Terminal
            key={term.prompt}
            title={`${term.agent} · shop`}
            badge={term.soon ? <Tag>Soon</Tag> : null}
            className={`absolute hidden opacity-95 blur-[1.2px] md:block ${places[i]}`}
          >
            <p>
              <span className="text-white/45">&gt; </span>
              {term.prompt}
            </p>
            <p className="text-white">{term.done}</p>
            <p className="text-white/55">edited {term.file}</p>
            <p>
              <span className="text-white/45">$ </span>
              <span className="inline-block h-3 w-1.5 translate-y-0.5 bg-white/60" />
            </p>
          </Terminal>
        ))}
        <div className="hero-popover relative mx-3 mt-3 max-w-[420px] z-10 sm:mx-auto md:absolute md:top-[48px] md:right-6 md:m-0 md:w-[420px]">
          <span className="absolute -top-1.5 right-[190px] hidden size-3 rotate-45 bg-surface md:block" />
          <Popover />
        </div>
        <div className="relative mx-auto -mt-3 max-w-[420px] px-6 pb-5 md:hidden">
          {terminals.map((term, i) => (
            <Terminal
              key={term.prompt}
              title={`${term.agent} · shop`}
              badge={term.soon ? <Tag className="ml-auto">Soon</Tag> : null}
              className={`relative blur-[0.4px] ${i ? "-mt-2" : ""} ${i === 1 ? "translate-x-2" : "-translate-x-2"}`}
            >
              <p className="truncate">{term.done}</p>
            </Terminal>
          ))}
        </div>
      </div>
    </div>
  );
}
