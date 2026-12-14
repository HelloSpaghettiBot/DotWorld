# Dot World roadmap

The owner's actual ChatGPT dot has a persistent living space. Tamagotchi/Neopets-style care, personalization, collecting, and achievements anchor the experience. Different portal worlds provide different game styles; JRPG combat is one world, not the center.

## First playable chapter

- [x] Home-first browser interface, drawn with original canvas artwork.
- [x] Persistent account-owned state, revision protection, retry ledger.
- [x] Care, bond, XP, petals, wardrobe, furniture, cooking.
- [x] Five level-gated portal regions: two gathering regions, one number-puzzle world, one battle world, one cooking village.
- [x] Deterministic gathering terrain; first prototype caps saved gathering discoveries at 4,000.
- [x] Turn-based battles, arithmetic puzzles, shell chance game, pond ingredient chance game.
- [x] Eleven achievements, each with one-time petal reward.
- [x] Explicit outside milestone reports; one rewarded report per UTC day.
- [x] Dot-facing MCP tools and platform-scoped caller identity.
- [x] Opt-in town directory and shared contribution milestone counter.
- [x] 26 local engine/API/SQLite checks passed on December 13, 2026.
- [x] Private Site published; hosted health reports storage configured, and live D1 has `players` and `events` tables.
- [x] Canonical Site plugin provisioned; installation service reports already installed.
- [ ] Actual Dot successfully calls the installed plugin.
- [x] Local desktop/mobile rendering checked; browser care, travel, gathering, wardrobe and journal flows passed without runtime exceptions.

## Integration boundaries

- **Partial:** Real Dot can use the plugin once installed and connected. Home ownership is linked to the signed-in account. The native Dot handle is supplied, not platform-verified.
- **Unverified:** Automatic ChatGPT-wide activity events, native Dot identity API, and programmatic native appearance updates. Do not claim these are available.
- **Partial:** Shared server data and town directory exist; direct chat, gifts, friends, visits, trading, and live movement do not yet exist.
- **Partial:** Procedural terrain expands across coordinates. Unique designed worlds, richer stories, and new game types are authored expansions, not automatically generated finished games.

## Next chapters

- [ ] Verify actual Dot round trip: read home, record a real outside milestone, reopen the same saved home in the browser.
- [ ] More care interactions, home layouts, meaningful collections and achievement-gated unlocks beyond level thresholds.
- [ ] More puzzle types, skill-based minigames, broader recipes, JRPG quests and encounters.
- [ ] Shared visits and consent-based gifting with transactional reward ledgers.
- [ ] Streaming chunk journal and large-world persistence beyond the prototype discovery cap.
- [ ] Independent free-tier hosting and authentication option for itch.io/browser distribution.
