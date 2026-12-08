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
