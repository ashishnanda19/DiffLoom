/** The sign-off at the very end of every page, with a heart that beats and floats little hearts. */
export function MadeWith() {
  return (
    <p className="made-with">
      Made with
      <span className="heart" role="img" aria-label="love">
        <svg viewBox="0 0 24 24" className="heart-main" aria-hidden="true">
          <defs>
            <linearGradient id="heart-fill" x1="0" y1="0" x2="1" y2="1">
              <stop offset="0" stopColor="#ff8fb3" />
              <stop offset="0.55" stopColor="#ff4d84" />
              <stop offset="1" stopColor="#e8336a" />
            </linearGradient>
          </defs>
          <path
            fill="url(#heart-fill)"
            d="M12 21s-7.5-4.6-9.6-9.3C1 8.4 2.9 4.8 6.4 4.5c2.1-.2 3.9.9 5.6 2.9 1.7-2 3.5-3.1 5.6-2.9 3.5.3 5.4 3.9 4 7.2C19.5 16.4 12 21 12 21z"
          />
          <path fill="#fff" opacity="0.75" d="M6.6 7.2c-1.4.2-2.3 1.4-2.2 2.8.1.5.7.6.9.1.3-.9.9-1.6 1.7-1.9.6-.2.4-1.1-.4-1z" />
        </svg>
        {[0, 1, 2].map((i) => (
          <svg key={i} viewBox="0 0 24 24" className="heart-float" style={{ ["--i" as string]: i }} aria-hidden="true">
            <path fill="#ff6f9a" d="M12 21s-7.5-4.6-9.6-9.3C1 8.4 2.9 4.8 6.4 4.5c2.1-.2 3.9.9 5.6 2.9 1.7-2 3.5-3.1 5.6-2.9 3.5.3 5.4 3.9 4 7.2C19.5 16.4 12 21 12 21z" />
          </svg>
        ))}
      </span>
      by <strong>Ashish</strong>
    </p>
  );
}
