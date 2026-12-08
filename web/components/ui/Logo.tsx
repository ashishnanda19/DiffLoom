import { useId } from "react";

/* The owner's cloud mark, redrawn as vectors in the supplied artwork's own coordinates. */
const cloud =
  "M340 1083A108 108 0 0 1 232 975A108 108 0 0 1 313 870A87 87 0 0 1 429 776A149 149 0 0 1 711 776A87 87 0 0 1 827 870A108 108 0 0 1 908 975A108 108 0 0 1 800 1083Z";
const shade = "M233 959A108 108 0 0 0 340 1083H800A108 108 0 0 0 907 959A108 108 0 0 1 800 1049H340A108 108 0 0 1 233 959Z";
const tile = "M300 0H640C856 0 940 84 940 300V640C940 856 856 940 640 940H300C84 940 0 856 0 640V300C0 84 84 0 300 0Z";

const threads = [
  { color: "#e5484d", d: "M437 1070C440 1128 468 1148 515 1180C562 1210 587 1228 587 1262C587 1290 570 1310 556 1330C542 1350 534 1368 533 1390" },
  { color: "#f5a524", d: "M571 1070C572 1126 560 1143 546 1173C535 1196 531 1212 532 1228C533 1262 548 1288 558 1306C570 1327 561 1362 580 1405" },
  { color: "#30a46c", d: "M704 1070C697 1132 672 1152 636 1181C592 1216 565 1240 563 1280C561 1318 580 1352 613 1377" },
];
const knot = [
  { color: "#f5a524", d: "M548 1311Q565 1317 583 1306" },
  { color: "#e5484d", d: "M548 1325Q565 1331 583 1320" },
];

/** Threads need to be heavier as the mark gets smaller, or they disappear. */
const weight = (size: number) => (size >= 56 ? 15 : size >= 36 ? 22 : 32);
/** Small marks also fill more of the tile. */
const zoom = "translate(569.5 1040) scale(1.13) translate(-569.5 -1040)";

/** Threads, cloud and face. */
function Figure({ stroke }: { stroke: number }) {
  return (
    <>
      <g className="logo-threads" fill="none" strokeLinecap="round" strokeWidth={stroke}>
        {[...threads, ...knot].map((line) => (
          <path key={line.d} d={line.d} stroke={line.color} />
        ))}
      </g>
      <path d={cloud} transform="translate(0 16)" fill="#05070d" fillOpacity="0.28" />
      <path d={cloud} fill="#f4f5f9" />
      <path d={shade} fill="#d8dde7" />
      <g className="logo-eyes" fill="#192030">
        <ellipse cx="472" cy="906" rx="27" ry="35" />
        <ellipse cx="668" cy="906" rx="27" ry="35" />
        <ellipse cx="465" cy="894" rx="8.5" ry="10" fill="#fff" />
        <ellipse cx="661" cy="894" rx="8.5" ry="10" fill="#fff" />
      </g>
      <g fill="#4f46e5">
        <ellipse cx="427" cy="961" rx="29" ry="17" />
        <ellipse cx="713" cy="961" rx="29" ry="17" />
      </g>
      <path d="M533 947C548 969 591 969 606 947" fill="none" stroke="#192030" strokeWidth={Math.max(11, stroke * 0.8)} strokeLinecap="round" />
    </>
  );
}

/** The app icon: a cloud holding three threads tied into one. */
export function LogoMark({ size = 24 }: { size?: number }) {
  const night = useId();
  const stroke = weight(size);

  return (
    <svg width={size} height={size} viewBox="99.5 554 940 940" aria-hidden="true" focusable="false">
      <linearGradient id={night} x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stopColor="#222a3d" />
        <stop offset="1" stopColor="#0c0f1b" />
      </linearGradient>
      <path d={tile} transform="translate(99.5 554)" fill={`url(#${night})`} />
      <g transform={size < 36 ? zoom : undefined}>
        <Figure stroke={stroke} />
      </g>
    </svg>
  );
}

/** The cloud without its tile, for dark backgrounds. */
export function LogoCloud({ width = 128 }: { width?: number }) {
  return (
    <svg width={width} height={(width * 750) / 720} viewBox="210 665 720 750" aria-hidden="true" focusable="false">
      <Figure stroke={16} />
    </svg>
  );
}

/** The one-colour silhouette, as a Mac menu bar shows it. */
export function LogoMono({ size = 18 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="200 665 750 750" fill="currentColor" aria-hidden="true" focusable="false">
      <path d={cloud} />
      <g fill="none" stroke="currentColor" strokeWidth="38" strokeLinecap="round">
        {[...threads, ...knot].map((line) => (
          <path key={line.d} d={line.d} />
        ))}
      </g>
    </svg>
  );
}
