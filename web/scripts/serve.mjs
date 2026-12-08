import { spawn } from "node:child_process";

/** Starts the production server on `port` and resolves once it answers. Needs `npm run build`. */
export async function serve(port) {
  const url = `http://localhost:${port}`;
  const server = spawn("node_modules/.bin/next", ["start", "-p", String(port)], { stdio: "ignore" });
  for (let i = 0; i < 100; i += 1) {
    if (server.exitCode !== null) break;
    try {
      if ((await fetch(url)).ok) return { url, stop: () => server.kill() };
    } catch {
      await new Promise((resolve) => setTimeout(resolve, 200));
    }
  }
  server.kill();
  throw new Error(`Server did not start on port ${port}. Is the port free, and has the site been built?`);
}
