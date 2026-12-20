// Where the site is published. It lives under a path on the MCP hub, which
// proxies mcp.mattoddie.dev/bluelink/* to this Pages project, so the built files
// stay at the root of dist/ and only the links carry the path. Astro adds BASE
// to the links it makes; scripts/sync-docs.mjs adds it to links between docs.
export const SITE = "https://mcp.mattoddie.dev";
export const BASE = "/bluelink";
