"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { useEffect, useRef, useState } from "react";
import { navLinks, site } from "@/lib/site.config";
import { DownloadButton } from "../ui/DownloadButton";
import { CrossIcon, MenuIcon } from "../ui/icons";
import { LogoMark } from "../ui/Logo";
import { MotionToggle } from "../motion/MotionToggle";

const idOf = (href: string) => href.split("#")[1] ?? "";

/** Which linked section is currently under the bar, and whether the page has moved. */
function useScrollSpy() {
  const [state, setState] = useState({ scrolled: false, active: "" });

  useEffect(() => {
    let frame = 0;
    const read = () => {
      frame = 0;
      let active = "";
      for (const link of navLinks) {
        const section = document.getElementById(idOf(link.href));
        if (section && section.getBoundingClientRect().top <= 180) active = section.id;
      }
      const scrolled = window.scrollY > 24;
      setState((now) => (now.active === active && now.scrolled === scrolled ? now : { active, scrolled }));
    };
    const queue = () => {
      frame ||= requestAnimationFrame(read);
    };
    queue();
    window.addEventListener("scroll", queue, { passive: true });
    return () => {
      window.removeEventListener("scroll", queue);
      cancelAnimationFrame(frame);
    };
  }, []);

  return state;
}

/** A floating glass bar: it tightens on scroll and a highlight follows you along it. */
export function Nav() {
  const { scrolled, active } = useScrollSpy();
  const [open, setOpen] = useState(false);
  const [hovered, setHovered] = useState("");
  const list = useRef<HTMLUListElement>(null);
  const glow = useRef<HTMLSpanElement>(null);
  const home = usePathname() === "/";
  const target = hovered || (home ? active : "");

  useEffect(() => {
    const link = list.current?.querySelector<HTMLElement>(`[data-id="${target}"]`);
    const pill = glow.current;
    if (!pill) return;
    pill.style.opacity = link ? "1" : "0";
    if (!link) return;
    pill.style.width = `${link.offsetWidth}px`;
    pill.style.transform = `translateX(${link.offsetLeft}px)`;
  }, [target, scrolled]);

  useEffect(() => {
    if (!open) return;
    const close = (event: KeyboardEvent) => event.key === "Escape" && setOpen(false);
    const wide = window.matchMedia("(min-width: 1024px)");
    const widen = () => wide.matches && setOpen(false);
    window.addEventListener("keydown", close);
    wide.addEventListener("change", widen);
    return () => {
      window.removeEventListener("keydown", close);
      wide.removeEventListener("change", widen);
    };
  }, [open]);

  return (
    <header className="pointer-events-none sticky top-0 z-50 h-0">
      <div className="px-3 pt-3">
        <nav
          aria-label="Main"
          className={`nav-bar pointer-events-auto relative mx-auto flex items-center justify-between gap-3 rounded-full pr-2 pl-3 ${scrolled || open ? "nav-tight h-[54px] max-w-[900px]" : "h-[62px] max-w-[1120px]"}`}
        >
          <span aria-hidden="true" className="absolute inset-0 overflow-hidden rounded-full">
            <span className="nav-progress absolute inset-x-6 bottom-0 h-0.5" />
          </span>

          <Link href="/" className="nav-logo relative flex min-h-11 items-center gap-2.5 rounded-full pr-2 text-[16px] font-bold tracking-[-0.025em]">
            <LogoMark size={30} />
            {site.name}
          </Link>

          <ul ref={list} onMouseLeave={() => setHovered("")} className="relative hidden items-center lg:flex">
            <span ref={glow} aria-hidden="true" className="nav-glow absolute top-0 left-0 h-full rounded-full opacity-0" />
            {navLinks.map((link) => {
              const id = idOf(link.href);
              const current = home && active === id;
              return (
                <li key={link.href} data-id={id}>
                  <a
                    href={link.href}
                    aria-current={current ? "location" : undefined}
                    onMouseEnter={() => setHovered(id)}
                    onFocus={() => setHovered(id)}
                    onBlur={() => setHovered("")}
                    className={`relative block rounded-full px-4 py-2 text-[14px] font-medium transition-colors ${current ? "text-accent" : "text-muted hover:text-ink"}`}
                  >
                    {link.label}
                  </a>
                </li>
              );
            })}
          </ul>

          <span className="relative flex items-center gap-1.5">
            <DownloadButton className="!min-h-10 !gap-2 !px-5 !text-[14px] max-[359px]:!px-3.5 max-[359px]:[&>svg]:hidden" />
            <button
              type="button"
              onClick={() => setOpen((value) => !value)}
              aria-expanded={open}
              aria-controls="nav-menu"
              aria-label={open ? "Close menu" : "Open menu"}
              className="grid size-10 cursor-pointer place-items-center rounded-full border border-line bg-surface lg:hidden"
            >
              {open ? <CrossIcon size={18} /> : <MenuIcon size={18} />}
            </button>
          </span>
        </nav>

        {open ? (
          <ul id="nav-menu" className="nav-menu pointer-events-auto mx-auto mt-2 max-w-[900px] rounded-card border border-line bg-surface p-2 shadow-float lg:hidden">
            {navLinks.map((link, i) => (
              <li key={link.href} style={{ animationDelay: `${i * 40}ms` }} className="nav-item">
                <a href={link.href} onClick={() => setOpen(false)} className="block rounded-panel px-4 py-3 text-[16px] font-semibold hover:bg-tint">
                  {link.label}
                </a>
              </li>
            ))}
            <li className="sm:hidden">
              <MotionToggle variant="menu" />
            </li>
          </ul>
        ) : null}
      </div>
    </header>
  );
}
