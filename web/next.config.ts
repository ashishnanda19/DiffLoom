import type { NextConfig } from "next";

const config: NextConfig = {
  poweredByHeader: false,
  reactStrictMode: true,
  // The review tour screenshots are mostly text, so they get a higher quality.
  images: { qualities: [75, 90] },
  turbopack: { root: process.cwd() },
  // Stop `next dev` writing agent instruction files into the repo.
  agentRules: false,
  experimental: { agentUpgrade: false },
};

export default config;
