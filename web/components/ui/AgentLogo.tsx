import Image from "next/image";

export type Agent = "Claude Code" | "Codex";

const files: Record<Agent, string> = {
  "Claude Code": "/logos/claude.svg",
  Codex: "/logos/codex.png",
};

/** The agent's own mark. Decorative: its name is always written beside it. */
export function AgentLogo({ agent, size = 16, className = "" }: { agent: Agent; size?: number; className?: string }) {
  return <Image src={files[agent]} alt="" width={size} height={size} unoptimized className={`shrink-0 ${className}`} />;
}
