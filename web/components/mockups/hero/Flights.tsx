import { sessions } from "@/lib/demo";
import { doneAt, flight } from "./timeline";

/** From each terminal into the popover. Matches the fixed wide layout: 130 by 524. */
const paths = {
  A: "M0 104 C 65 104, 65 232, 130 232",
  B: "M0 262 C 65 262, 65 250, 130 250",
  C: "M0 420 C 65 420, 65 268, 130 268",
};

const chip = "rounded-full bg-surface px-2.5 py-1 font-mono text-[11px] font-semibold whitespace-nowrap shadow-chip";

type Props = { beat: number; loop: number; jumped: boolean };

/** Threads between terminals and Diffloom, and the files that travel along them. */
export function Flights({ beat, loop, jumped }: Props) {
  const landing = jumped ? undefined : sessions.find((session) => doneAt[session.id] === beat);

  return (
    <>
      <div className="relative z-20 hidden lg:block">
        <svg width="130" height="524" viewBox="0 0 130 524" className="absolute inset-0">
          {sessions.map((session) => {
            const done = beat >= doneAt[session.id];
            return (
              <path
                key={session.id}
                d={paths[session.id]}
                fill="none"
                stroke="#ffffff"
                strokeWidth={done ? 2.5 : 2}
                strokeLinecap="round"
                className={done ? "" : "demo-flow"}
              />
            );
          })}
          <circle cx="127" cy="250" r="4" fill="#ffffff" />
        </svg>
        {landing?.files.map((file, i) => (
          <span
            key={`${loop}-${file}`}
            style={{
              offsetPath: `path("${paths[landing.id]}")`,
              animationDelay: `${i * flight.gap}ms`,
              // Fan the files out so one session's chips never sit on each other.
              translate: `0 ${(i - (landing.files.length - 1) / 2) * 27}px`,
            }}
            className={`demo-fly ${chip}`}
          >
            {file}
          </span>
        ))}
      </div>

      <div className="relative z-20 flex h-10 justify-center lg:hidden">
        <span className="h-full w-0.5 bg-white" />
        {landing ? (
          <span key={`${loop}-${landing.id}`} className={`demo-drop absolute top-1 ${chip}`}>
            {landing.files.length} files from Agent {landing.id}
          </span>
        ) : null}
      </div>
    </>
  );
}
