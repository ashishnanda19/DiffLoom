import Link from "next/link";
import { navLinks, site } from "@/lib/site.config";
import { DownloadButton } from "../ui/DownloadButton";
import { LogoMark } from "../ui/Logo";

export function Announcement() {
  return (
    <div className="on-dark bg-[#1c1a45] px-4 py-2 text-center text-[13px] leading-5 text-white/85">
      {site.announcement.text}{" "}
      <a href={site.announcement.href} className="font-semibold whitespace-nowrap text-white underline">
        {site.announcement.linkLabel}
      </a>
    </div>
  );
}

/** Dark pill attached to the top edge. On small screens: logo and Download only. */
export function Nav() {
  return (
    <header className="pointer-events-none sticky top-0 z-50 flex justify-center px-3">
      <nav
        aria-label="Main"
        className="on-dark pointer-events-auto flex w-full items-center justify-between gap-6 rounded-b-[22px] bg-dark py-2 pr-2 pl-4 text-white shadow-[0_14px_34px_rgba(11,14,23,0.22)] lg:w-auto"
      >
        <Link href="/" className="flex min-h-10 items-center gap-2.5 text-[15px] font-semibold tracking-[-0.01em]">
          <LogoMark size={24} />
          {site.name}
        </Link>
        <ul className="hidden items-center gap-1 lg:flex">
          {navLinks.map((link) => (
            <li key={link.href}>
              <a href={link.href} className="rounded-full px-3 py-2 text-[14px] text-white/72 transition-colors hover:bg-white/10 hover:text-white">
                {link.label}
              </a>
            </li>
          ))}
        </ul>
        <DownloadButton variant="light" className="!min-h-10 !px-4 !text-[14px]" />
      </nav>
    </header>
  );
}
