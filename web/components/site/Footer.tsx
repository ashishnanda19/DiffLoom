import Link from "next/link";
import { navLinks, site } from "@/lib/site.config";
import { MotionToggle } from "../motion/MotionToggle";
import { GitHubIcon, LinkedInIcon, XIcon } from "../ui/icons";
import { LogoLockup } from "../ui/Logo";
import { MadeWith } from "./MadeWith";

type Column = { title: string; links: readonly { label: string; href: string }[] };

const columns: Column[] = [
  { title: "Product", links: [...navLinks, { label: "Download", href: "/download" }] },
  {
    title: "Why Diffloom",
    links: [
      { label: "The problem", href: "/#problem-title" },
      { label: "Why not git diff", href: "/#compare-title" },
      { label: "What stays on your Mac", href: "/#privacy-title" },
    ],
  },
  {
    title: "Legal",
    links: [
      { label: "Privacy", href: "/privacy" },
      { label: "Terms", href: "/terms" },
      { label: "Contact", href: `mailto:${site.contactEmail}` },
    ],
  },
];

const profiles = [
  { label: "LinkedIn", href: site.links.linkedin, Icon: LinkedInIcon },
  { label: "GitHub", href: site.links.github, Icon: GitHubIcon },
  { label: "X", href: site.links.x, Icon: XIcon },
];

const linkClass = "inline-block py-1.5 text-[15px] text-muted hover:text-ink hover:underline";

export function Footer() {
  return (
    <footer className="overflow-hidden border-t border-line">
      <div className="shell grid grid-cols-2 gap-x-6 gap-y-10 pt-16 pb-10 md:grid-cols-[1.6fr_1fr_1fr_1fr]">
        <div className="col-span-2 md:col-span-1">
          <LogoLockup height={30} />
          <p className="mt-4 max-w-[32ch] text-[15px] leading-7 text-muted">{site.footerLine}</p>
          <ul className="mt-4 flex gap-1">
            {profiles.map(({ label, href, Icon }) => (
              <li key={label}>
                <a href={href} rel="me noopener" aria-label={label} title={label} className="grid size-11 place-items-center rounded-full text-muted hover:bg-line hover:text-ink">
                  <Icon size={19} />
                </a>
              </li>
            ))}
          </ul>
        </div>
        {columns.map((column) => (
          <nav key={column.title} aria-label={column.title}>
            <h2 className="mb-3 text-[14px] font-semibold">{column.title}</h2>
            <ul>
              {column.links.map((link) => (
                <li key={link.href}>
                  <Link href={link.href} className={linkClass}>
                    {link.label}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>
        ))}
      </div>

      <div className="shell">
        {/* External badges, as each directory supplies them. */}
        {/* eslint-disable @next/next/no-img-element */}
        <div className="flex flex-wrap items-center gap-2 pb-12 xl:flex-nowrap [&_img]:h-[54px] [&_img]:w-auto xl:[&_img]:h-11">
          <a
            href="https://www.producthunt.com/products/diffloom?embed=true&utm_source=badge-featured&utm_medium=badge&utm_campaign=badge-diffloom"
            target="_blank"
            rel="noopener noreferrer"
          >
            <img
              alt="Diffloom - review what your coding agents changed, once | Product Hunt"
              width={250}
              height={54}
              src="https://api.producthunt.com/widgets/embed-image/v1/featured.svg?post_id=1379532&theme=light&t=1798058181242"
            />
          </a>
          <a href="https://macbase.app/apps/diffloom?ref=badge" target="_blank" rel="noopener">
            <img
              src="https://macbase.app/badge/featured-on-macbase.svg"
              alt="Diffloom is featured on MacBase"
              width={169}
              height={54}
            />
          </a>
          <a href="https://pickmacapps.store/apps/diffloom?ref=badge" target="_blank" rel="noopener">
            <img
              src="https://pickmacapps.store/badge/featured-on-pickmacapps.svg"
              alt="Diffloom is featured on PickMacApps"
              height={54}
            />
          </a>
          <a href="https://macapp.directory/apps/diffloom?ref=badge" target="_blank" rel="noopener">
            <img
              src="https://macapp.directory/badge/listed-light.svg"
              alt="Listed on macapp.directory"
              width={208}
              height={54}
            />
          </a>
          <a href="https://www.trymacapps.com" target="_blank" rel="noopener">
            <img
              src="https://www.trymacapps.com/badge.png"
              alt="Featured on TryMacApps"
              width={200}
              height={67}
            />
          </a>
          <a href="https://builtbyindies.com/products/diffloom?utm_source=badge&utm_medium=embed&utm_campaign=live" target="_blank" rel="noopener">
            <img
              src="https://builtbyindies.com/badge/7f99d6a7-e7ff-4623-aad3-2371c6415123.svg"
              alt="BuiltByIndies"
              width={225}
              height={54}
            />
          </a>
        </div>
        {/* eslint-enable @next/next/no-img-element */}
        <div className="flex flex-wrap justify-between gap-x-8 gap-y-2 border-t border-line pt-7 text-[13.5px] text-muted">
          <MotionToggle />
          <p>Made for people who run more agents than they can watch.</p>
        </div>
        <MadeWith />
      </div>

      <div aria-hidden="true" data-name={site.name} className="wordmark mt-4 text-center" />
    </footer>
  );
}
