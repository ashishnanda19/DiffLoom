import Link from "next/link";
import { DownloadIcon } from "./icons";

/** Always goes to /download, which only links a file when one really exists. */
export function DownloadButton({ variant = "primary", className = "" }: { variant?: "primary" | "light"; className?: string }) {
  return (
    <Link href="/download" className={`btn btn-${variant} ${className}`}>
      <DownloadIcon size={17} />
      Download
    </Link>
  );
}
