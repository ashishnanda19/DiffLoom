import { site } from "@/lib/site.config";

export function Announcement() {
  return (
    <div className="announce on-dark px-4 py-2 text-center text-[13px] leading-5 text-white/90">
      <span aria-hidden="true" className="live-dot mr-2.5 inline-block size-1.5 rounded-full bg-[#a5b4fc] align-middle" />
      {site.announcement.text}{" "}
      <a href={site.announcement.href} className="font-semibold whitespace-nowrap text-white underline">
        {site.announcement.linkLabel}
      </a>
    </div>
  );
}
