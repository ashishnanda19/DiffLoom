import type { NextConfig } from "next";

const config: NextConfig = {
  poweredByHeader: false,
  reactStrictMode: true,
  turbopack: { root: process.cwd() },
  // Stop `next dev` writing agent instruction files into the repo.
  agentRules: false,
  experimental: { agentUpgrade: false },
};

export default config;
