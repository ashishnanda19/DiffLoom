import type { Metadata, Viewport } from "next";
import { Instrument_Serif, Inter, JetBrains_Mono } from "next/font/google";
import type { ReactNode } from "react";
import { Footer } from "@/components/site/Footer";
import { ScrollFx } from "@/components/motion/ScrollFx";
import { MotionToggle } from "@/components/motion/MotionToggle";
import { PixelSky } from "@/components/mascot/PixelSky";
import { Announcement } from "@/components/site/Header";
import { Nav } from "@/components/site/Nav";
import { site, siteUrl } from "@/lib/site.config";
import "./globals.css";

const inter = Inter({ subsets: ["latin"], variable: "--font-inter", display: "swap" });
const instrument = Instrument_Serif({
  subsets: ["latin"],
  weight: "400",
  style: "italic",
  variable: "--font-instrument",
  display: "swap",
});
const mono = JetBrains_Mono({ subsets: ["latin"], variable: "--font-jetbrains", display: "swap", preload: false });

export const metadata: Metadata = {
  metadataBase: new URL(siteUrl),
  title: { default: site.title, template: `%s | ${site.name}` },
  description: site.description,
  openGraph: { title: site.title, description: site.description, siteName: site.name, type: "website" },
  twitter: { card: "summary_large_image" },
};

export const viewport: Viewport = { themeColor: "#0b0e17" };

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en" data-scroll-behavior="smooth" className={`${inter.variable} ${instrument.variable} ${mono.variable}`}>
      <body className="font-sans">
        <a href="#main" className="sr-only rounded-full bg-surface px-4 py-2 font-semibold focus:not-sr-only focus:fixed focus:top-3 focus:left-3 focus:z-[60]">
          Skip to content
        </a>
        <PixelSky />
        <Announcement />
        <Nav />
        <main id="main" className="overflow-x-clip pt-[84px]">
          {children}
        </main>
        <Footer />
        <MotionToggle />
        <ScrollFx />
      </body>
    </html>
  );
}
