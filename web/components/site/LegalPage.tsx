import type { ReactNode } from "react";

export type LegalSection = { title: string; body: ReactNode };

export function LegalPage({ title, sections }: { title: string; sections: LegalSection[] }) {
  return (
    <article className="shell max-w-[760px] py-[72px] md:py-[104px]">
      <p className="inline-block rounded-full border border-line bg-surface px-3.5 py-1.5 text-[13px] font-semibold">
        Draft. Needs legal review.
      </p>
      <h1 className="display mt-5 text-[clamp(36px,5vw,56px)]">{title}</h1>
      <p className="mt-3 text-[14px] text-muted">Last updated December 2026.</p>
      {sections.map((section) => (
        <section key={section.title} data-seam className="mt-10">
          <h2 className="text-[20px] font-semibold tracking-[-0.015em]">{section.title}</h2>
          <div className="mt-3 max-w-[65ch] space-y-3 text-[16px] leading-7 text-muted">{section.body}</div>
        </section>
      ))}
    </article>
  );
}
