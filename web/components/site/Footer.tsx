import Link from "next/link";
import { navLinks, site } from "@/lib/site.config";
import { GitHubIcon, LinkedInIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";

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
];

const linkClass = "inline-block py-1.5 text-[15px] text-night-muted hover:text-white hover:underline";

export function Footer() {
  return (
    <footer className="footer-night on-dark overflow-hidden">
      <div className="shell grid grid-cols-2 gap-x-6 gap-y-10 pt-16 pb-14 md:grid-cols-[1.6fr_1fr_1fr_1fr]">
        <div className="col-span-2 md:col-span-1">
          <p className="flex items-center gap-3 text-[18px] font-bold tracking-[-0.025em]">
            <span className="grid rounded-[10px] ring-1 ring-white/15">
              <LogoMark size={34} />
            </span>
            {site.name}
          </p>
          <p className="mt-4 max-w-[32ch] text-[15px] leading-7 text-night-muted">{site.footerLine}</p>
          <ul className="mt-4 flex gap-1">
            {profiles.map(({ label, href, Icon }) => (
              <li key={label}>
                <a href={href} rel="me noopener" aria-label={label} title={label} className="grid size-11 place-items-center rounded-full text-night-muted hover:bg-white/10 hover:text-white">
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
        <div className="border-t border-white/10 pt-7 text-[13.5px] text-night-dim">
          <div className="flex flex-wrap justify-between gap-x-8 gap-y-2">
            <p>© 2026 · Built by {site.owner}</p>
            <p>Made for people who run more agents than they can watch.</p>
          </div>
          <p className="mt-4 text-[12.5px] leading-5">
            Claude and Claude Code are trademarks of Anthropic. Codex is a trademark of OpenAI. Apple, Mac and the Apple logo are trademarks of
            Apple Inc. {site.name} is independent and is not affiliated with or endorsed by any of these companies.
          </p>
        </div>
      </div>

      <div aria-hidden="true" data-name={site.name} className="wordmark mt-4 text-center" />
    </footer>
  );
}
