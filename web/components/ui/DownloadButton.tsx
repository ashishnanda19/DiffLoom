import Link from "next/link";

/** Always goes to /download, which only links a file when one really exists. */
export function DownloadButton({ size = "regular", className = "" }: { size?: "regular" | "small"; className?: string }) {
  const icon = size === "small" ? 17 : 21;

  return (
    <Link href="/download" className={`dl ${size === "small" ? "dl-small" : ""} ${className}`}>
      <span aria-hidden="true" className="dl-halo" />
      <span className="dl-body">
        <span aria-hidden="true" className="dl-chip">
          <svg width={icon} height={icon} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
            <path className="dl-arrow" d="M12 4v10.5M7.500 10.500 12 15l4.500-4.500" />
            <path className="dl-tray" d="M5.500 19.500h13" />
          </svg>
        </span>
        Download
      </span>
    </Link>
  );
}
