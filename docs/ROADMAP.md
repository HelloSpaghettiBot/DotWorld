# Dot World roadmap

Dot is the player's companion and its own continuing character. Home life, personalizing Dot, collecting, and helping it grow anchor the game. The outside neighborhood connects separate game styles through portals. Linux comes first, Android and a home-screen widget follow.

## Platform builds — 0.4.0

- [x] Windows x64 executable and macOS Intel/Apple Silicon bundle export presets.
- [x] Signed Android ARM64/x86-64 APK, landscape touch movement, interaction and camera buttons.
- [x] Android fullscreen landscape expansion, safe-area HUD, translucent analog stick, Use/Hop actions, swipe/pinch camera, compact menu/chat and saved opacity/size/spacing/sensitivity/left-handed preferences.
- [x] Writable device-local saves and save-on-pause; Linux portable saves preserved.
- [x] Windows/macOS native status icon code; accessible Settings & quit.
- [x] Native tunnel/event connection shared by all platforms; actual existing-Dot reply/action verified on Linux and independent Android.
- [ ] Native Windows/Mac execution and physical Android checks.
- [x] Actual-Dot replies/actions entirely inside Dot World after private pairing: Linux and Android real message/reply/action receipts verified with ChatGPT closed.
- [x] Independent Android game → existing actual Dot → in-game reply/action; no ChatGPT app, Linux helper, hosted Dot World backend or owner VPS.
- [x] Android Keystore force-stop/relaunch continuity, second actual round trip and native regression suites.
- [x] Remove email setup from the normal connection screen; preserve earlier experiments behind an explicit development flag.
- [x] Native Android instrumentation: official ChatGPT signer and `/dots` resolution, protected service, consent/expiry and bounded parser checks; actual Android game chat/action/save/cancel checks with synthetic replies.
- [ ] Physical Android: initial private pairing, background event delivery, actual Dot reply/action and restart continuity with ChatGPT closed.
- [ ] Android widget, notification channels and player-controlled cross-device save transfer.

## Native Linux foundation

- [x] Standalone Godot release runtime, rebuilt CC0 cottage room, footless animated customizable Dot.
- [x] Walkable neighborhood, enterable home, three NPC neighbors, seven portal entrances.
- [x] Consistent avatar/outfit model between room, neighborhood and gathering worlds.
- [x] Care, cooking, gathering, number puzzles, turn-based battle, chance arcade activities, memory boards, berry gardening.
- [x] Nineteen badges; level/achievement gates; local saves; outside milestone journal.
- [x] Real actual-Dot desktop request/reply round trip, matching IDs and durable transcript.
- [x] Translucent chat overlay, scrollback, Enter/send, focus handling and following speech bubbles.
- [x] Linux StatusNotifierItem tray, hide/restore and notification settings.
- [x] Native gameplay and protocol tests; headless menu/save checks.
- [ ] Public release quality: configurable bridge layout, stable supported channel, full accessibility and controller support.

## World graphics and scale — current priority

- [x] Replace primitive outdoor buildings, trees and props with free CC0 itch.io model packs; retain licenses and source hashes.
- [x] Continuous roughly 1 km² first region, streamed fine terrain and foliage, distant hills, roads, river and bridge crossings.
- [x] Perspective follow/orbit/zoom camera, running/jumping, terrain-following movement and camera obstruction checks.
- [x] Outdoor gathering uses the same landscape and visible plant interactions.
- [x] First authored trail branches, six landmarks, three neighbor request loops, unlockable camp rest and physical lantern puzzle.
- [ ] Expand authored quests/services across the rest of the full region.
- [ ] Distinct biomes, generator-version migration, resource regeneration and persistent discovered chunks.
- [ ] Detailed animated character/outfit art matching the environment, visual action and puzzle regions.

## Live activity and desktop polish

- [x] Unreleased desktop widget view of the same running world/chat/save: compact controls, follow camera, pin toggle, care actions, expand, tray command and saved preference.
- [x] Remove hosted cloud client from native runtime; new gameplay commits locally without a hosted-sync queue.
- [x] Actual-Dot activity reporting with work/wait/finish states, sequence validation, expiring heartbeats, concurrent reports and durable receipts.
- [x] Reading, typing/building, writing and waiting visuals; category workstations; local trail exploration between tasks.
- [x] Rebuilt bedroom matching the outdoor art, floor movement, furniture interactions and cutaway wall camera.
- [x] Right/middle-drag rotation; menus preserve the current scene; duplicate top chat button removed.
- [x] Tray supplies bitmap icon data; desktop shortcut installation.
- [x] Live actual-Dot working/completed reports in the installed release; matching reply, unchanged rewards and visible work pose.
- [x] Verified public GitHub, itch.io and luls Linux 0.2.0 downloads.
- [ ] Persistent outside-game reporting instruction (Dot notes were read-only).

## Full house and neighborhood

- [ ] Expand the starter room into a house: living room, bedroom, kitchen, garden and unlockable workshop/attic.
- [ ] Furniture placement grid, rotation, color variants, wallpaper, door links and persistent room layouts.
- [ ] Neighbors with schedules, affinity, multi-step quests and unlockable cottages.
- [ ] Companion preferences, expressive emotes, care routines and shared album.
- [ ] Authored neighborhood expansions unlocked by exploration, collection and achievements.

## Portal game families

- [x] Starter logic puzzles and memory matching.
- [x] Starter JRPG woodland battle rules.
- [ ] Sword-and-staff-style action adventure: movement, melee, ranged magic, equipment, enemy telegraphs, dungeon rooms, bosses and drops.
- [ ] D&D-inspired campaign world: character sheet, party roles, dice checks, branching quests, NPC relationships, combat encounters and campaign journal. Use an original setting and a documented ruleset.
- [x] First original physical switch-puzzle chapter: three Prism courts, bridges, hints, resets and final treasure, with its own KayKit art.
- [ ] Sliding/spatial puzzles, matching, hidden objects and further authored chapters.
- [ ] Skill fishing, rhythm, cooking sequences, obstacle courses and crafting.
- [ ] Versioned procedural chunks, quests, resource regeneration and discovery persistence across content updates.

## Standalone real Dot and Android

- [ ] First-class supported actual-Dot transport, streaming/reconnect/cancellation, independently verified voice.
- [ ] Own-account actual-Dot connection independently verified on each platform, without a hosted Dot World server or owner VPS.
- [x] Local authenticated DotLink queue, observations, movement/interactions, durable receipts and deduplicated explicit Dot reports.
- [x] Live actual Dot world inspection, home interaction, movement completion and matching native reply.
- [ ] Evaluate supported local/outbound actual-Dot transport, including how chat wakes Dot; no invented activity or token-spend rewards.
- [ ] Optional direct peer visits/co-op research, with explicit consent and account isolation; no centralized game server requirement.
- [ ] Player-controlled local backup/export and cross-device transfer, without hosted save infrastructure.
- [x] First Android touch gameplay client and signed APK.
- [ ] Android notification channels, same-account save sync and AppWidget; physical-device verification.

## Earlier server/browser work

The Worker/D1 prototype has five regions, eleven badges, account ownership, revisions, retry ledger, explicit milestones, an opt-in directory and a shared community counter. Twenty-six local engine/API/SQLite tests passed. A hosted home read and milestone write succeeded earlier. This does not establish current hosting availability, actual two-player interaction, or native save sync. Sites currently returns “Sites project not found”; preserve existing identity and data rather than creating a replacement without a migration.

Detailed feature definitions and acceptance gates: [WORLD_DESIGN.md](WORLD_DESIGN.md). Current evidence: [VERIFICATION.md](VERIFICATION.md).
