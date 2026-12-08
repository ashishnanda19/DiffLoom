import { sessions } from "@/lib/demo";
import { Terminal } from "../mockups/Terminal";
import { AgentLogo } from "../ui/AgentLogo";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { FlagIcon } from "../ui/icons";
import { Dot, Tag } from "../ui/Tag";

function FileNode({ name, by }: { name: string; by: string }) {
  return (
    <span className="flex shrink-0 flex-col items-center rounded-[12px] border border-line bg-surface px-3.5 py-2 shadow-chip">
      <span className="font-mono text-[12px] font-semibold">{name}</span>
      <span className="text-[11px] text-muted">Agent {by}</span>
    </span>
  );
}

function Today() {
  return (
    <div className="card flex h-full flex-col p-5 sm:p-7">
      <h3 className="text-[17px] font-semibold">Today</h3>
      <div className="mt-4 space-y-3">
        {sessions.map((session) => (
          <Terminal
            key={session.id}
            title={`${session.agent} · shop`}
            icon={<AgentLogo agent={session.agent} size={14} />}
            badge={session.soon ? <Tag className="ml-auto">Soon</Tag> : null}
            className="!shadow-chip"
          >
            <p className="truncate">{session.done}</p>
            <p>
              <span className="text-white/45">$ </span>
              <span className="text-white">git diff</span>
            </p>
          </Terminal>
        ))}
      </div>
      <p className="mt-auto pt-5 text-[15px] text-muted">A terminal each, a diff each, and one head to connect them.</p>
    </div>
  );
}

function WithDiffloom() {
  return (
    <div className="card flex h-full flex-col p-5 sm:p-7">
      <h3 className="text-[17px] font-semibold">With Diffloom</h3>
      <div className="mt-4 flex flex-1 flex-col rounded-panel border border-line bg-bg p-4 sm:p-5">
        <div className="flex items-center gap-2">
          <Dot tone="red" className="size-2.5" />
          <p className="text-[15px] font-semibold">Coupon feature</p>
        </div>
        <div className="mt-3 flex flex-wrap gap-1.5">
          {sessions.map((session) => (
            <span key={session.id} className="inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-2.5 py-1 text-[11px] font-medium">
              <AgentLogo agent={session.agent} size={13} />
              Agent {session.id}
              <Dot tone="green" />
            </span>
          ))}
        </div>

        <div className="my-auto flex flex-col items-center py-6 sm:flex-row sm:justify-center md:flex-col lg:flex-row">
          <FileNode name="checkout.js" by="B" />
          <div className="relative flex h-14 w-full items-center justify-center sm:h-px sm:w-auto sm:flex-1 md:h-14 md:w-full md:flex-none lg:h-px lg:w-auto lg:flex-1">
            <span aria-hidden="true" className="absolute h-full w-px bg-accent sm:h-px sm:w-full md:h-full md:w-px lg:h-px lg:w-full" />
            <span className="relative rounded-full bg-tint px-2 py-0.5 font-mono text-[10.5px] font-semibold whitespace-nowrap text-accent sm:-translate-y-4 md:translate-y-0 lg:-translate-y-4">
              calls applyCoupon
            </span>
          </div>
          <FileNode name="coupon.js" by="A" />
        </div>

        <div className="flex items-start gap-2.5 rounded-[12px] bg-red-soft p-3 text-red-ink">
          <FlagIcon size={17} className="mt-0.5 shrink-0" />
          <div>
            <p className="text-[13.5px] leading-5 font-semibold">applyCoupon can return a negative total</p>
            <Tag tone="grey" className="mt-1.5 !bg-surface">
              Optional AI review
            </Tag>
          </div>
        </div>
      </div>
    </div>
  );
}

export function Problem() {
  return (
    <section aria-labelledby="problem-title" className="section">
      <div className="shell">
        <SectionHeading
          id="problem-title"
          eyebrow="The problem"
          first="Each agent is right about its own slice."
          second="Nobody checks the slices together."
        />
        <div className="grid gap-4 md:grid-cols-2">
          <Reveal>
            <Today />
          </Reveal>
          <Reveal>
            <WithDiffloom />
          </Reveal>
        </div>
      </div>
    </section>
  );
}
