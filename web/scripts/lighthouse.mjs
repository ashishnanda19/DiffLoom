/* Lighthouse against the production build: `npm run build && npm run lighthouse`. */
import { launch } from "chrome-launcher";
import lighthouse from "lighthouse";
import desktopConfig from "lighthouse/core/config/desktop-config.js";
import { serve } from "./serve.mjs";

const targets = { performance: 90, accessibility: 95, "best-practices": 95, seo: 95 };
const profiles = { mobile: undefined, desktop: desktopConfig };

const server = await serve(3126);
const chrome = await launch({ chromeFlags: ["--headless=new"] });
let failed = false;
try {
  for (const path of ["/", "/download"]) {
    for (const [profile, config] of Object.entries(profiles)) {
      const { lhr } = await lighthouse(server.url + path, { port: chrome.port, output: "json", logLevel: "error" }, config);
      const scores = Object.keys(targets).map((key) => {
        const score = Math.round(lhr.categories[key].score * 100);
        if (score < targets[key]) failed = true;
        return `${key} ${score}`;
      });
      console.log(`${path} ${profile}: ${scores.join(", ")}`);
      const metrics = ["first-contentful-paint", "largest-contentful-paint", "total-blocking-time", "cumulative-layout-shift"];
      console.log("   " + metrics.map((id) => `${id.replace(/-(\w)\w*/g, "-$1")} ${lhr.audits[id].displayValue}`).join(" | "));
      for (const key of Object.keys(targets)) {
        for (const ref of lhr.categories[key].auditRefs) {
          const audit = lhr.audits[ref.id];
          if (ref.weight > 0 && audit.score !== null && audit.score < 0.9) {
            console.log(`   - ${key}: ${audit.id} (${audit.score}) ${audit.displayValue ?? ""}`);
            for (const item of (audit.details?.items ?? []).slice(0, 4)) {
              if (item.node) console.log(`       ${item.node.snippet.slice(0, 140)}`);
            }
          }
        }
      }
    }
  }
} finally {
  await chrome.kill();
  server.stop();
}
process.exitCode = failed ? 1 : 0;
