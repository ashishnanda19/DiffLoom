import { Reveal } from "./Reveal";

/**
 * A thread dropped between two sections: it draws down, then a node closes it.
 * It overlaps the sections' own padding, so the page spacing does not change.
 */
export function Connector({ className = "" }: { className?: string }) {
  return (
    <Reveal className={`pointer-events-none relative z-10 -my-[52px] ${className}`}>
      <div aria-hidden="true" className="conn">
        <span className="conn-line" />
        <span className="conn-node" />
      </div>
    </Reveal>
  );
}
