import { Motion } from "../motion/Motion";

const threads = [
  { d: "M-20 90 C 260 90, 360 300, 720 300", run: "4.2s", delay: "0s" },
  { d: "M-20 250 C 240 250, 420 300, 720 300", run: "5s", delay: "1.4s" },
  { d: "M-20 470 C 300 470, 380 300, 720 300", run: "4.6s", delay: "0.7s" },
  { d: "M1460 70 C 1180 70, 1080 300, 720 300", run: "4.8s", delay: "2s" },
  { d: "M1460 300 C 1200 300, 1000 300, 720 300", run: "4s", delay: "0.3s" },
  { d: "M1460 500 C 1140 500, 1060 300, 720 300", run: "5.4s", delay: "1s" },
];

/** Threads from both edges meeting behind the headline, with light running inwards. */
export function HeroBackdrop() {
  return (
    <Motion className="pointer-events-none absolute inset-x-0 -top-[130px] -z-10 h-[780px] overflow-hidden">
      <span aria-hidden="true" className="hero-grid absolute inset-x-0 top-[130px] h-[620px]" />
      <span aria-hidden="true" data-parallax="0.18" className="aurora top-[40px] left-[4%] size-[520px] [--dx:90px] [--glow:rgba(120,170,255,0.38)]" />
      <span aria-hidden="true" data-parallax="0.12" className="aurora top-[10px] right-[2%] size-[560px] [--dx:-80px] [--dy:70px] [--glow:rgba(126,112,255,0.3)]" />
      <span aria-hidden="true" className="cursor-glow" />
      <svg aria-hidden="true" viewBox="0 0 1440 600" preserveAspectRatio="xMidYMid slice" className="hero-mask absolute inset-x-0 top-[60px] h-[600px] w-full" fill="none">
        {threads.map((thread) => (
          <g key={thread.d}>
            <path d={thread.d} stroke="#4f46e5" strokeOpacity="0.16" strokeWidth="1.5" />
            <path
              d={thread.d}
              pathLength={100}
              stroke="#4f46e5"
              strokeOpacity="0.75"
              strokeWidth="2.5"
              strokeLinecap="round"
              className="thread-pulse"
              style={{ "--run": thread.run, "--d": thread.delay } as React.CSSProperties}
            />
          </g>
        ))}
      </svg>
    </Motion>
  );
}
