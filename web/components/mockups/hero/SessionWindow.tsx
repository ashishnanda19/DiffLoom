import type { sessions } from "@/lib/demo";
import { AgentLogo } from "../../ui/AgentLogo";
import { CheckIcon } from "../../ui/icons";
import { Tag } from "../../ui/Tag";
import { at, doneAt } from "./timeline";

type Props = { session: (typeof sessions)[number]; beat: number; loop: number };

/** One agent's terminal. Wide screens show the whole log; narrow ones only the latest line. */
export function SessionWindow({ session, beat, loop }: Props) {
  const done = beat >= doneAt[session.id];
  const editing = beat >= at.edit;
  const line = "col-start-1 row-start-1 flex min-w-0 items-center gap-2 lg:col-auto lg:row-auto";

  return (
    <div className="overflow-hidden rounded-panel border border-white/10 bg-dark text-left shadow-float lg:h-[132px]">
      <div className="flex h-9 items-center gap-2 border-b border-white/10 px-3 text-[12px] text-white">
        <span className="hidden gap-1.5 sm:flex">
          <span className="size-2.5 rounded-full bg-white/20" />
          <span className="size-2.5 rounded-full bg-white/20" />
          <span className="size-2.5 rounded-full bg-white/20" />
        </span>
        <AgentLogo agent={session.agent} size={session.agent === "Codex" ? 18 : 15} className="sm:ml-2" />
        <span className="font-semibold whitespace-nowrap">{session.agent}</span>
        <span className="hidden truncate text-white/55 sm:inline">~/shop · Agent {session.id}</span>
        {session.soon ? <Tag>Soon</Tag> : null}
        <span className="ml-auto flex items-center gap-1.5 text-[11.5px] font-semibold whitespace-nowrap">
          {done ? (
            <>
              <CheckIcon size={14} className="text-green" />
              Done
            </>
          ) : (
            <>
              <span className="demo-spinner size-3 rounded-full border-2 border-white/20 border-t-white" />
              Working
            </>
          )}
        </span>
      </div>

      <div className="grid px-3.5 py-2.5 font-mono text-[11.5px] leading-[1.9] text-white/80 sm:text-[12.5px] lg:flex lg:flex-col">
        <p className={`${line} ${editing ? "max-lg:invisible" : ""}`}>
          <span className="text-white/45">&gt;</span>
          <span key={loop} className="demo-type truncate">
            {session.prompt}
          </span>
        </p>
        <p data-show={editing} className={`${line} ${done ? "max-lg:invisible" : ""}`}>
          <span className="size-1.5 shrink-0 rounded-full bg-[#8f89ff]" />
          <span className="truncate">{session.edit}</span>
          <span className="text-[#6fd3a3]">{session.lines}</span>
        </p>
        <p data-show={done} className={`${line} text-white`}>
          <CheckIcon size={13} className="shrink-0 text-green" />
          <span className="truncate">{session.done}</span>
        </p>
      </div>
    </div>
  );
}
