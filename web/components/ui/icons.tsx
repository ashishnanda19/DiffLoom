import type { ReactNode, SVGProps } from "react";

type Props = SVGProps<SVGSVGElement> & { size?: number };

/** Hand-drawn icon set: 24px grid, 1.75 stroke, round caps. */
function icon(paths: ReactNode) {
  return function Icon({ size = 18, ...props }: Props) {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        strokeWidth={1.75}
        strokeLinecap="round"
        strokeLinejoin="round"
        aria-hidden="true"
        focusable="false"
        {...props}
      >
        {paths}
      </svg>
    );
  };
}

export const DownloadIcon = icon(<path d="M12 4v11m0 0-4.5-4.5M12 15l4.5-4.5M5 20h14" />);
export const CheckIcon = icon(<path d="m5 12.5 4.5 4.5L19 7.5" />);
export const CrossIcon = icon(<path d="m7 7 10 10M17 7 7 17" />);
export const DashIcon = icon(<path d="M6 12h12" />);
export const PlusIcon = icon(<path d="M12 5v14M5 12h14" />);
export const ArrowRightIcon = icon(<path d="M4 12h15m0 0-5-5m5 5-5 5" />);
export const LaptopIcon = icon(<path d="M5 16V6.5A1.5 1.5 0 0 1 6.5 5h11A1.5 1.5 0 0 1 19 6.5V16M3 19h18" />);
export const NoAccountIcon = icon(
  <>
    <circle cx="12" cy="8.5" r="3.5" />
    <path d="M5.5 20c.9-3.6 3.4-5.4 6.500-5.4s5.6 1.8 6.500 5.4M4 4l16 16" />
  </>,
);
export const NoSignalIcon = icon(
  <path d="M4 4l16 16M8.2 15.2a5.4 5.4 0 0 1 5-1.2M4.8 11.4a10 10 0 0 1 3.6-2.2M12 6.3a10 10 0 0 1 7.2 3.1M12 19h.01" />,
);
export const FlagIcon = icon(<path d="M6 21V4.5m0 0h11l-2.2 3.8L17 12H6" />);
export const GroupsIcon = icon(<path d="M5 5h6v6H5zM13 5h6v6h-6zM5 13h6v6H5zM13 13h6v6h-6z" />);
export const DiffIcon = icon(<path d="M12 4v8M8 8h8M8 18h8" />);
export const SessionsIcon = icon(<path d="M4 7h16M4 12h16M4 17h10" />);
export const WifiIcon = icon(<path d="M4.5 10a11 11 0 0 1 15 0M8 13.7a6 6 0 0 1 8 0M12 17.5h.01" />);
export const BatteryIcon = icon(<path d="M3 8.500h15v7H3zM21 10.500v3M5.500 11h8v2h-8z" />);
export const MenuIcon = icon(<path d="M4 8h16M4 16h16" />);
export const PauseIcon = icon(<path d="M9 6v12M15 6v12" />);
export const PlayIcon = icon(<path d="M8 5.5v13l10.5-6.5z" />);
export const FileIcon =icon(<path d="M7 3.500h7l4 4v13H7zM14 3.500v4h4" />);

/* Solid marks belonging to others, used only to label a download or a profile link. */
const solid = (box: string, d: string) =>
  function SolidIcon({ size = 18 }: { size?: number }) {
    return (
      <svg width={size} height={size} viewBox={box} fill="currentColor" aria-hidden="true" focusable="false">
        <path d={d} />
      </svg>
    );
  };

export const AppleIcon = solid(
  "0 0 24 24",
  "M12.152 6.896c-.948 0-2.415-1.078-3.96-1.04-2.04.027-3.91 1.183-4.961 3.014-2.117 3.675-.546 9.103 1.519 12.09 1.013 1.454 2.208 3.09 3.792 3.039 1.52-.065 2.09-.987 3.935-.987 1.831 0 2.35.987 3.96.948 1.637-.026 2.676-1.48 3.676-2.948 1.156-1.688 1.636-3.325 1.662-3.415-.039-.013-3.182-1.221-3.22-4.857-.026-3.04 2.48-4.494 2.597-4.559-1.429-2.09-3.623-2.324-4.39-2.376-2-.156-3.675 1.09-4.61 1.09zM15.53 3.83c.843-1.012 1.4-2.427 1.245-3.83-1.207.052-2.662.805-3.532 1.818-.78.896-1.454 2.338-1.273 3.714 1.338.104 2.715-.688 3.559-1.701",
);
export const GitHubIcon = solid(
  "0 0 16 16",
  "M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27s1.36.09 2 .27c1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.01 8.01 0 0 0 16 8c0-4.42-3.58-8-8-8z",
);
export const XIcon = solid(
  "0 0 24 24",
  "M18.244 2.25h3.308l-7.227 8.26 8.502 11.24H16.17l-5.214-6.817L4.99 21.75H1.68l7.73-8.835L1.254 2.25H8.08l4.713 6.231zm-1.161 17.52h1.833L7.084 4.126H5.117z",
);
export const LinkedInIcon = solid(
  "0 0 24 24",
  "M20.447 20.452h-3.554v-5.569c0-1.328-.027-3.037-1.852-3.037-1.853 0-2.136 1.445-2.136 2.939v5.667H9.351V9h3.414v1.561h.046c.477-.9 1.637-1.85 3.37-1.85 3.601 0 4.267 2.37 4.267 5.455v6.286zM5.337 7.433a2.062 2.062 0 0 1-2.063-2.065 2.064 2.064 0 1 1 2.063 2.065zm1.782 13.019H3.555V9h3.564v11.452zM22.225 0H1.771C.792 0 0 .774 0 1.729v20.542C0 23.227.792 24 1.771 24h20.451C23.2 24 24 23.227 24 22.271V1.729C24 .774 23.2 0 22.222 0h.003z",
);
