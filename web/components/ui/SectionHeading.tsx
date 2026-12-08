import { Reveal } from "./Reveal";

type Props = { id: string; eyebrow: string; first: string; second: string; className?: string };

/** The repeated section header: label, heading, italic serif second line. */
export function SectionHeading({ id, eyebrow, first, second, className = "" }: Props) {
  return (
    <Reveal className={`mx-auto mb-10 max-w-[900px] text-center md:mb-14 ${className}`}>
      <p className="eyebrow eyebrow-pill mb-5">
        <span aria-hidden="true" className="live-dot size-1.5 rounded-full bg-accent" />
        {eyebrow}
      </p>
      <h2 id={id} className="display text-[clamp(34px,5vw,56px)]">
        {first} <span className="serif-line">{second}</span>
      </h2>
    </Reveal>
  );
}
