import { faq } from "@/lib/faq";
import { PlusIcon } from "../ui/icons";
import { PixelBot } from "../mascot/PixelBot";
import { Reveal } from "../ui/Reveal";
import { SectionHeading } from "../ui/SectionHeading";

export function Faq() {
  return (
    <section id="faq" aria-labelledby="faq-title" className="section">
      <div className="shell relative max-w-[808px]">
        <div className="absolute top-[330px] left-[calc(100%+40px)] z-10 hidden xl:block">
          <PixelBot size={92} bubble="top" accessory="question" lines={["Ask away!", "Open any question.", "Still stuck? Write to us."]} />
        </div>
        <SectionHeading id="faq-title" eyebrow="FAQ" first="Questions," second="answered." />
        <Reveal>
          <div className="glow card divide-y divide-line px-5 sm:px-7">
            {faq.map((item) => (
              <details key={item.q} className="faq group">
                <summary className="flex min-h-16 cursor-pointer items-center justify-between gap-4 py-4 text-[16px] font-semibold transition-colors hover:text-accent">
                  {item.q}
                  <PlusIcon className="shrink-0 text-muted transition-transform duration-300 group-open:rotate-45 group-open:text-accent" />
                </summary>
                <p className="max-w-[62ch] pb-5 text-[15px] leading-7 text-muted">{item.a}</p>
              </details>
            ))}
          </div>
        </Reveal>
      </div>
    </section>
  );
}
