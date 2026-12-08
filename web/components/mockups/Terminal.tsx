import type { ReactNode } from "react";

type Props = { title: string; icon?: ReactNode; badge?: ReactNode; children: ReactNode; className?: string };

/** A dark terminal window. Window buttons stay grey: colour is kept for status. */
export function Terminal({ title, icon, badge, children, className = "" }: Props) {
  return (
    <div className={`overflow-hidden rounded-panel border border-white/10 bg-dark text-left shadow-float ${className}`}>
      <div className="flex items-center gap-1.5 border-b border-white/10 px-3 py-2">
        <span className="size-2.5 rounded-full bg-white/20" />
        <span className="size-2.5 rounded-full bg-white/20" />
        <span className="size-2.5 rounded-full bg-white/20" />
        <span className="ml-2 flex min-w-0 items-center gap-1.5 text-[11px] font-medium text-white/70">
          {icon}
          <span className="truncate">{title}</span>
        </span>
        {badge}
      </div>
      <div className="px-3.5 py-3 font-mono text-[11.5px] leading-[1.75] text-white/78">{children}</div>
    </div>
  );
}
