import { readFile } from "node:fs/promises";
import { join } from "node:path";
import { ImageResponse } from "next/og";
import { site } from "@/lib/site.config";

export const alt = "Diffloom. Your agents wrote it. Review it once.";
export const size = { width: 1200, height: 630 };
export const contentType = "image/png";

const font = (path: string) => readFile(join(process.cwd(), "node_modules/@fontsource", path));

export default async function Image() {
  const [bold, serif, mark] = await Promise.all([
    font("inter/files/inter-latin-700-normal.woff"),
    font("instrument-serif/files/instrument-serif-latin-400-italic.woff"),
    readFile(join(process.cwd(), "public/brand/diffloom-icon.svg")),
  ]);
  const logo = `data:image/svg+xml;base64,${mark.toString("base64")}`;

  return new ImageResponse(
    (
      <div style={{ width: "100%", height: "100%", display: "flex", flexDirection: "column", alignItems: "center", justifyContent: "center", background: "#f5f6fa", color: "#0e1220", fontFamily: "Inter" }}>
        <div style={{ display: "flex", alignItems: "center", gap: 18, fontSize: 36 }}>
          <img src={logo} alt="" width={60} height={60} />
          {site.name}
        </div>
        <div style={{ marginTop: 48, fontSize: 92, letterSpacing: "-0.03em" }}>Your agents wrote it.</div>
        <div style={{ fontFamily: "Instrument Serif", fontSize: 108, lineHeight: 1.1 }}>Review it once.</div>
        <div style={{ marginTop: 40, fontSize: 26, color: "#5b6173" }}>A Mac menu bar app, in development</div>
      </div>
    ),
    {
      ...size,
      fonts: [
        { name: "Inter", data: bold, weight: 700, style: "normal" },
        { name: "Instrument Serif", data: serif, weight: 400, style: "normal" },
      ],
    },
  );
}
