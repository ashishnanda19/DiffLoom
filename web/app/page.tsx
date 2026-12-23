import type { Metadata } from "next";
import { Connector } from "@/components/ui/Connector";
import { Intro } from "@/components/ui/Intro";
import { VideoPeek } from "@/components/ui/VideoPeek";
import { Comparison } from "@/components/sections/Comparison";
import { Faq } from "@/components/sections/Faq";
import { Features } from "@/components/sections/Features";
import { FinalCta } from "@/components/sections/FinalCta";
import { Hero } from "@/components/sections/Hero";
import { HowItWorks } from "@/components/sections/HowItWorks";
import { Pricing } from "@/components/sections/Pricing";
import { PrivacyBlock } from "@/components/sections/PrivacyBlock";
import { Problem } from "@/components/sections/Problem";
import { Tour } from "@/components/sections/Tour";
import { site, siteUrl } from "@/lib/site.config";

export const metadata: Metadata = { alternates: { canonical: "/" } };

const jsonLd = {
  "@context": "https://schema.org",
  "@type": "SoftwareApplication",
  name: site.name,
  description: site.description,
  url: siteUrl,
  applicationCategory: "DeveloperApplication",
  operatingSystem: "macOS 14 or later",
  author: { "@type": "Person", name: site.owner },
  offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
};

export default function Home() {
  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd).replace(/</g, "\\u003c") }} />
      <Intro />
      <Hero />
      <Connector className="mt-0!" />
      <Problem />
      <Connector />
      <Features />
      <Connector />
      <Tour />
      <Connector />
      <Comparison />
      <Connector />
      <HowItWorks />
      <Connector />
      <PrivacyBlock />
      <Connector />
      <Pricing />
      <Connector />
      <Faq />
      <FinalCta />
      <VideoPeek />
    </>
  );
}
