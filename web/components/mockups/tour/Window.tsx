import type { ReactNode } from "react";
import { coupon, docsGroup } from "@/lib/demo";
import { DiffIcon, FlagIcon, GroupsIcon, SessionsIcon } from "../../ui/icons";
import { LogoGlyph } from "../../ui/Logo";
import { Dot } from "../../ui/Tag";

export const views = [
  { id: "groups", label: "Groups", Icon: GroupsIcon },
  { id: "diff", label: "Diff", Icon: DiffIcon },
  { id: "risk", label: "Risk", Icon: FlagIcon },
  { id: "sessions", label: "Sessions", Icon: SessionsIcon },
] as const;

export type ViewId = (typeof views)[number]["id"];

type Props = { active: ViewId; title: string; sub: string; children: ReactNode };

/** A mock macOS window: window buttons, sidebar, inset content panel. */
export function Window({ active, title, sub, children }: Props) {
  return (
    <div className="flex h-full flex-col rounded-card border border-line bg-[#e9ebf3] p-2 text-left shadow-soft">
      <div className="flex items-center gap-2 px-2.5 py-2">
        {[0, 1, 2].map((i) => (
          <span key={i} className="size-3 rounded-full bg-[#c3c7d5]" />
        ))}
      </div>
      <div className="grid flex-1 gap-2 md:grid-cols-[196px_1fr]">
        <div className="hidden px-2 pb-3 md:block">
          <p className="flex items-center gap-2 px-2 text-[15px] font-bold tracking-[-0.02em]">
            <LogoGlyph height={14} />
            Diffloom
          </p>
          <ul className="mt-4 space-y-1">
            {views.map(({ id, label, Icon }) => (
              <li key={id} className={`flex items-center gap-2.5 rounded-[10px] px-2.5 py-2 text-[13px] font-medium ${id === active ? "bg-surface shadow-chip" : "text-muted"}`}>
                <Icon size={16} />
                {label}
              </li>
            ))}
          </ul>
          <p className="mt-5 px-2.5 text-[12px] font-semibold text-muted">Groups</p>
          <ul className="mt-1.5 space-y-1.5 px-2.5 text-[12.5px]">
            <li className="flex items-center gap-2">
              <Dot tone="red" />
              {coupon.name}
            </li>
            <li className="flex items-center gap-2 text-muted">
              <Dot tone="green" />
              {docsGroup.name}
            </li>
          </ul>
        </div>
        <div className="min-w-0 rounded-panel bg-surface p-4 md:p-6">
          <p className="text-[20px] font-bold tracking-[-0.02em] md:text-[22px]">{title}</p>
          <p className="mt-0.5 text-[13px] text-muted">{sub}</p>
          <div className="mt-5">{children}</div>
        </div>
      </div>
    </div>
  );
}
