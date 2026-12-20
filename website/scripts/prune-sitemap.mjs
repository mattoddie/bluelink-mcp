/**
 * Removes the NOINDEX docs pages (see site.config.mjs) from the sitemap Starlight
 * writes, so the sitemap only lists pages meant for search results. Runs after
 * `astro build`, and fails if it doesn't find every page it expects to remove.
 */
import { readFileSync, readdirSync, writeFileSync } from "node:fs";
import { BASE, NOINDEX } from "../site.config.mjs";

const dist = new URL("../dist/", import.meta.url);
const drop = new Set(NOINDEX.map((slug) => `${BASE}/docs/${slug}/`));
let removed = 0;

for (const file of readdirSync(dist).filter((f) => /^sitemap-\d+\.xml$/.test(f))) {
  const path = new URL(file, dist);
  const xml = readFileSync(path, "utf8").replace(/<url><loc>([^<]+)<\/loc>.*?<\/url>/g, (entry, loc) => {
    if (!drop.has(new URL(loc).pathname)) return entry;
    removed++;
    return "";
  });
  writeFileSync(path, xml);
}

if (removed !== drop.size) throw new Error(`prune-sitemap: removed ${removed} of ${drop.size} pages; has the sitemap format changed?`);
console.log(`prune-sitemap: left ${removed} noindex pages out of the sitemap`);
