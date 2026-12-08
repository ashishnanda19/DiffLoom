/** A pointer that arrives, clicks and leaves. Place inside the thing it clicks. */
export function Cursor() {
  return (
    <span aria-hidden="true" className="pointer-events-none absolute top-1/2 left-1/2 z-10">
      <svg width="20" height="22" viewBox="0 0 20 22" className="fx-cursor drop-shadow-md">
        <path d="M3 2v15l4.2-3.6 2.6 6 3.1-1.4-2.6-5.8H16z" fill="#ffffff" stroke="#0e1220" strokeWidth="1.5" strokeLinejoin="round" />
      </svg>
    </span>
  );
}
