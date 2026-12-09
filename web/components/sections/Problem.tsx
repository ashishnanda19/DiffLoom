import type { CSSProperties } from "react";
import { sessions } from "@/lib/demo";
import { Terminal } from "../mockups/Terminal";
import { Motion } from "../motion/Motion";
import { AgentLogo } from "../ui/AgentLogo";
import { Ambient } from "./Ambient";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { FlagIcon } from "../ui/icons";
import { Dot, Tag } from "../ui/Tag";

const delay = (seconds: number) => ({ "--d": `${seconds}s` }) as CSSProperties;

function FileNode({ name, by, d }: { name: string; by: string; d: number }) {
  return (
    <span style={delay(d)} className="fx-pop flex shrink-0 flex-col items-center rounded-[12px] border border-line bg-surface px-3.5 py-2 shadow-chip">
      <span className="font-mono text-[12px] font-semibold">{name}</span>
      <span className="text-[11px] text-muted">Agent {by}</span>
    </span>
  );
}

/** One reader hopping between windows, one diff at a time. */
function Today() {
  return (
    <div className="spot card flex h-full flex-col p-5 sm:p-7">
      <h3 className="text-[17px] font-semibold">Today</h3>
      <Motion className="mt-4 [--cycle:9s]">
        <div className="relative space-y-3">
          {sessions.map((session, i) => (
            <Terminal
              key={session.id}
              title={`${session.agent} · shop`}
              icon={<AgentLogo agent={session.agent} size={14} />}
              className="h-[88px] !shadow-chip"
            >
              <p className="truncate">{session.done}</p>
              <p className="flex gap-2">
                <span className="text-white/45">$</span>
                <span style={delay(i * 2.6)} className="fx-type text-white">
                  git diff
                </span>
              </p>
            </Terminal>
          ))}
          <span aria-hidden="true" className="fx-hop pointer-events-none absolute -inset-x-1.5 top-0 h-[88px] rounded-[18px] border-2 border-accent">
            <span className="absolute -top-2.5 right-3 rounded-full bg-accent px-2.5 py-0.5 text-[10.5px] font-semibold text-white">You, reading</span>
          </span>
        </div>
      </Motion>
      <p className="mt-auto pt-5 text-[15px] text-muted">A terminal each, a diff each, and one head to connect them.</p>
    </div>
  );
}

/** The same work arriving as one group, with the link and the problem drawn in. */
function WithDiffloom() {
  return (
    <div className="spot card flex h-full flex-col p-5 sm:p-7">
      <h3 className="text-[17px] font-semibold">With Diffloom</h3>
      <Motion className="mt-4 flex flex-1 flex-col rounded-panel border border-line bg-bg p-4 sm:p-5">
        <div className="flex items-center gap-2">
          <Dot tone="red" className="size-2.5" />
          <p className="text-[15px] font-semibold">Coupon feature</p>
        </div>
        <div className="mt-3 flex flex-wrap gap-1.5">
          {sessions.map((session, i) => (
            <span key={session.id} style={delay(i * 0.25)} className="fx-pop inline-flex items-center gap-1.5 rounded-full border border-line bg-surface px-2.5 py-1 text-[11px] font-medium">
              <AgentLogo agent={session.agent} size={13} />
              Agent {session.id}
              <Dot tone="green" />
            </span>
          ))}
        </div>

        <div className="my-auto flex flex-col items-center py-6 sm:flex-row sm:justify-center md:flex-col lg:flex-row">
          <FileNode name="checkout.js" by="B" d={0.9} />
          <div className="relative flex h-14 w-full items-center justify-center sm:h-px sm:w-auto sm:flex-1 md:h-14 md:w-full md:flex-none lg:h-px lg:w-auto lg:flex-1">
            <span aria-hidden="true" className="fx-late absolute h-full w-px bg-accent sm:h-px sm:w-full md:h-full md:w-px lg:h-px lg:w-full" />
            <span
              aria-hidden="true"
              className="fx-travel absolute size-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full bg-accent shadow-[0_0_10px_3px_rgba(79,70,229,0.5)] [--from-x:50%] [--to-x:50%] [--to-y:100%] sm:[--from-x:0%] sm:[--from-y:50%] sm:[--to-x:100%] sm:[--to-y:50%] md:[--from-x:50%] md:[--from-y:0%] md:[--to-x:50%] md:[--to-y:100%] lg:[--from-x:0%] lg:[--from-y:50%] lg:[--to-x:100%] lg:[--to-y:50%]"
            />
            <span className="fx-late relative rounded-full bg-tint px-2 py-0.5 font-mono text-[10.5px] font-semibold whitespace-nowrap text-accent sm:-translate-y-4 md:translate-y-0 lg:-translate-y-4">
              calls applyCoupon
            </span>
          </div>
          <FileNode name="coupon.js" by="A" d={1.2} />
        </div>

        <div style={delay(1.2)} className="fx-late">
          <div className="fx-ring flex items-start gap-2.5 rounded-[12px] bg-red-soft p-3 text-red-ink [--d:4.4s]">
            <FlagIcon size={17} className="mt-0.5 shrink-0" />
            <div>
              <p className="text-[13.5px] leading-5 font-semibold">applyCoupon can return a negative total</p>
              <Tag tone="grey" className="mt-1.5 !bg-surface">
                Optional AI review
              </Tag>
            </div>
          </div>
        </div>
      </Motion>
    </div>
  );
}

export function Problem() {
  return (
    <section aria-labelledby="problem-title" className="section relative isolate">
      <Ambient side="right" />
      <div className="shell">
        <SectionHeading
          id="problem-title"
          eyebrow="The problem"
          first="Each agent is right about its own slice."
          second="Nobody checks the slices together."
        />
        <div className="grid gap-4 md:grid-cols-2">
          <Reveal from="left">
            <Today />
          </Reveal>
          <Reveal from="right" delay={120}>
            <WithDiffloom />
          </Reveal>
        </div>
      </div>
    </section>
  );
}
