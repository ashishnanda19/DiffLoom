/** Original mark: three threads (sessions) woven by one weft (the review). */
export function LogoMark({ size = 24 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden="true" focusable="false">
      <rect width="24" height="24" rx="6.5" fill="#4f46e5" />
      <g fill="none" strokeLinecap="round">
        <path d="M7 5v14M17 5v14" stroke="#fff" strokeWidth="2.2" />
        <path d="M4.5 12h15" stroke="#4f46e5" strokeWidth="4.600" />
        <path d="M4.5 12h15" stroke="#c7d2fe" strokeWidth="2.2" />
        <path d="M12 8.500v7" stroke="#4f46e5" strokeWidth="4.600" />
        <path d="M12 5v14" stroke="#fff" strokeWidth="2.2" />
      </g>
    </svg>
  );
}
