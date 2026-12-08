import Link from "next/link";
import { navLinks, site } from "@/lib/site.config";
import { LogoMark } from "../ui/Logo";

const legal = [
  { label: "Privacy", href: "/privacy" },
  { label: "Terms", href: "/terms" },
];

const linkClass = "inline-block py-1 text-[14px] text-muted hover:text-ink hover:underline";

export function Footer() {
  return (
    <footer className="overflow-hidden border-t border-line bg-surface">
      <div className="shell grid gap-10 py-14 sm:grid-cols-[1fr_auto_auto] sm:gap-16">
        <div>
          <p className="flex items-center gap-2.5 font-semibold">
            <LogoMark size={24} />
            {site.name}
          </p>
          <p className="mt-3 max-w-[34ch] text-[14px] leading-6 text-muted">{site.footerLine}</p>
        </div>
        <nav aria-label="Product">
          <h2 className="mb-3 text-[13px] font-semibold">Product</h2>
          <ul>
            {navLinks.map((link) => (
              <li key={link.href}>
                <a href={link.href} className={linkClass}>
                  {link.label}
                </a>
              </li>
            ))}
          </ul>
        </nav>
        <nav aria-label="Legal">
          <h2 className="mb-3 text-[13px] font-semibold">Legal</h2>
          <ul>
            {legal.map((link) => (
              <li key={link.href}>
                <Link href={link.href} className={linkClass}>
                  {link.label}
                </Link>
              </li>
            ))}
          </ul>
        </nav>
      </div>
      <div className="shell">
        <div className="border-t border-line py-6 text-[13px] text-muted">
          Built by {site.owner}
          <span aria-hidden="true"> · </span>
          <a href={site.links.linkedin} rel="me noopener" className="inline-block py-1 font-medium text-ink underline">
            LinkedIn
          </a>
          <span aria-hidden="true"> · </span>
          <a href={site.links.github} rel="me noopener" className="inline-block py-1 font-medium text-ink underline">
            GitHub
          </a>
          <p className="mt-3 text-[12.5px] leading-5">
            Claude and Claude Code are trademarks of Anthropic. Codex is a trademark of OpenAI. {site.name} is independent and is not
            affiliated with or endorsed by either company.
          </p>
        </div>
      </div>
      <p aria-hidden="true" className="wordmark mt-2 pb-6 text-center">
        {site.name}
      </p>
    </footer>
  );
}
