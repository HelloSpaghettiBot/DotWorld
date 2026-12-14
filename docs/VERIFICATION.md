# First chapter verification — December 13, 2026

Private preview: https://dot-world-luls.elatedturnip17.chatgpt.site

Local source: `/run/media/Luls/SURFACE_DATA/Projects/DotWorld`.

All local work used sequential commands and project process groups capped at CPUQuota=100%. Build and tests used a 1 GiB hard cap; owned headless browser checks used 2 GiB. The owner authorized this PC and up to half its cores; these checks needed less. No unrelated processes were stopped or reconfigured. Local preview and owned browser processes were stopped after checks.

`node scripts/build.mjs` succeeded. `node --test tests/engine.test.mjs tests/server.test.mjs` passed 26 checks. `node scripts/validate-artifact.mjs` validated the bundled Worker ESM. The test D1 adapter runs against real local SQLite, including the revision/conditional-insert transaction. This does not replace production concurrency/load testing.

`node scripts/browser-check.mjs` passed local care-save, travel, gathering, wardrobe, journal and desktop/mobile rendering checks with no JavaScript runtime exceptions. Screenshots are in ignored `screenshots/`; the local adapter used an isolated local test identity, never the owner's hosted account.

Sites deployment succeeded with MCP enabled. Hosted `/health` reports `ok: true` and `storage: true`. The native database inspector confirms the `DB` binding with `players` and `events` tables. The private plugin ID is `plugin_asdk_app_sites_308cec0f7c54819199085609d3a0523f`; the installation service reports already installed. Its tools have not appeared in this authoring chat, so an actual authenticated Dot round trip remains unverified. A service-token HTTP request to `/mcp` returned 401; this service access is not a substitute for user MCP OAuth.

No claim is made of automatic ChatGPT-wide usage tracking, native Dot appearance changes, verified Dot-ID binding, live avatar multiplayer, gifts, or a completed huge world. These are separate roadmap items. No paid hosting account was purchased; indefinite free Sites hosting was not verified.
