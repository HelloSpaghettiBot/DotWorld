# Dot World

A persistent living space that a real ChatGPT dot can use through a connected plugin. Care and home life are the center; portals lead to different game styles. This is a first playable chapter, not a completed large multiplayer game.

Implemented: account-scoped D1 saves, care, world outfits and decorations, recipes, coordinate-generated gathering regions, number puzzles, turn-based spirit battles, two small chance-based arcade activities, 11 achievements, gated regions, and an opt-in town directory with a shared contribution counter.

The MCP endpoint exposes `get_dot_home`, `associate_dot_home`, `record_dot_milestone`, and `dot_world_activity`. Site authentication supplies the caller identity. A Dot handle is an owner-provided association; there is no verified native Dot ID binding. Outside milestones are explicitly reported and rewarded once per UTC day. The plugin does not read all ChatGPT usage or change the native Dot appearance. Game customization applies to the world representation only.

## Development

Node 22 or newer; no dependencies to install. Keep local checks under the owner-approved CPU limit (currently up to half the PC's cores; a one-core quota is sufficient here).

```sh
node scripts/build.mjs
node --test tests/engine.test.mjs tests/server.test.mjs
node scripts/preview.mjs
```

The preview listens only on `127.0.0.1:4317`, injects a local test identity, and keeps its SQLite database in ignored `.data/`. Never expose that preview adapter as a public server. Production uses the Site identity headers and provisioned D1 binding. Tests use real SQLite as a D1 adapter; deployed D1 and live plugin behavior require separate verification.

## Hosting and portability

This initial private preview uses Sites to provision a Cloudflare Worker, D1 storage, and its associated private plugin. No external paid hosting plan was purchased. Sites billing/quotas have not been independently established as indefinitely free. The source is dependency-free Worker code, but its production identity headers are specific to Sites. Moving to an independently hosted free Cloudflare account requires implementing real authentication and publishing a new plugin endpoint; GitHub Pages and itch.io can serve a client, not this backend. Do not trust caller-supplied identity headers on a standalone public Worker.

`drizzle/` contains schema-only migrations. Runtime handlers never create tables. Updates use optimistic revisions and an event ledger so retries do not mint duplicate rewards. Private journals are excluded from town queries. The first preview is owner-private; another player needs Site access and plugin access before interacting.

See `docs/ROADMAP.md` for delivery status and gaps.
