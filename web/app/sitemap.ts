import type { MetadataRoute } from "next";
import { siteUrl } from "@/lib/site.config";

export default function sitemap(): MetadataRoute.Sitemap {
  return ["/", "/download", "/privacy", "/terms"].map((path) => ({ url: new URL(path, siteUrl).toString() }));
}
