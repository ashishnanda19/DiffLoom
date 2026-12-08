import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";
import { PrivacyDiagram } from "./PrivacyDiagram";

export function PrivacyBlock() {
  return (
    <section aria-labelledby="privacy-title" className="section">
      <div className="shell max-w-[1040px]">
        <SectionHeading id="privacy-title" eyebrow="Private by design" first="Your code never leaves" second="your Mac." />
        <Reveal from="scale">
          <PrivacyDiagram />
        </Reveal>
      </div>
    </section>
  );
}
