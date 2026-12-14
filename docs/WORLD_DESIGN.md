# Dot World: full product plan

## Product promise

A standalone game and living space for the owner's actual ChatGPT dot. Home life and the relationship with Dot are the center, in the spirit of Tamagotchi and Neopets. A network of explorable worlds offers different game styles. JRPG adventures are one destination; they do not define the entire product. Visual direction: the warm, detailed, interactive 3D cutaway room at luls.lol, with a cute animated Dot, collectible objects, soft lighting and playful game controls.

The Linux desktop application comes first. It has a taskbar entry, a system-tray icon beside the clock, hide/restore/quit actions, a compact live widget view and meaningful desktop notifications. Android follows with the full game and a home-screen widget. The owner clarified on December 14 that this must be a standalone game/widget with no hosted Dot World server and no owner VPS. Simulation, progress and saves run on each player's device. GitHub and itch.io distribute builds.

## The actual Dot connection is a release gate

The same Dot must retain its actual ChatGPT identity, memory, instructions, ongoing work and connected-app permissions. No separate model prompted to imitate it may be labeled as the real Dot. No scripted pet text may be labeled as a real reply. Game XP never changes the underlying model or grants account permissions.

Verified during development: authenticated server home read and milestone write, then a separate real native-game message → actual Dot conversation → matching connected-computer reply. The game now has a translucent MMO-style chat box and following speech bubbles. The desktop bridge is calibrated to the current ChatGPT layout; it is not a public conversation API. Server tools later became unavailable with “Sites project not found.” Native saves remain local; voice and native appearance binding remain unverified.

Official Dot documentation describes messaging and voice in ChatGPT and supported contact channels. A public third-party live Dot conversation/voice API has not been established. The Linux client must expose the actual available connection mode, not a generic "connected" label. Separate status fields are required for game saves, Dot association, actual conversation and voice.

Implementation order:

1. Complete the owner's actual Dot setup using the signed-in ChatGPT UI, without inventing an identity or requesting unrelated account connections.
2. Provide a verified launcher/connection to that actual Dot's conversation and native call surface. A handoff is labeled as a handoff, not an embedded conversation.
3. Use the supported Dot World tools to let that Dot read its home and record real work/game milestones. Where local computer access is authorized, a private local inbox can exchange explicit owner messages and actual Dot replies. This requires a real responder, origin tagging, durable IDs, pending/error states and replay protection; a local queue alone is not a completed connection.
4. If the platform supports a first-class custom conversation channel, integrate its authenticated transport. Accept only the exact account/Dot session. Support reconnect, cancellation, streaming, attachments, microphone permissions and voice status only after verification.
5. Final gate: enter a new message inside the hub, receive a real response from the actual Dot, confirm continuity in its real conversation, perform an allowed home action, restart and recover both home and conversation. Test voice independently. If the platform prevents this, disclose the blocker and keep the build marked incomplete.

References: https://learn.chatgpt.com/docs/dots/channels and https://learn.chatgpt.com/docs/dots/computers-and-apps . Generic OpenAI Responses/Realtime conversations are not automatically the user's ChatGPT dot.

## Current chapter versus full-world goal

The current Linux chapter has one furnished room, a walkable neighborhood with three NPC neighbors, seven starter portal destinations, fourteen badges, local saves and actual-Dot text handoff. The full world below is the production plan; unchecked content is not advertised as delivered. No empty portal buttons stand in for future games.

The outside neighborhood is the main travel space. Dot has a home address, wardrobe, keepsakes, skills, relationships and an expanding house. Players help Dot grow and play alongside it. Progress opens new streets, homes, portal branches and activities; it never replaces the actual Dot with a new model.

## Home and Dot

| System | Intended behavior | Acceptance gate |
| --- | --- | --- |
| Character | Breathing, blinking, looking at objects, turning, walking, happy reaction, eating, cooking, sleep, wake, thinking/listening/speaking when backed by real events | States have transitions, accessory alignment, no clipping, reduced-motion option |
| Personalization | Name, color, shape, eyes, hair/hat, glasses, clothes, accessories; owned items persist | Equip, save, restart, inspect same appearance; native ChatGPT appearance is separately labeled |
| Room | Select room layout and themes, wall/floor/lighting colors, day/evening, wallpaper, expansion doors | Changes persist, appear in world and survive restart |
| Furnishing | Inventory, placement grid, rotation, collision checks, moving/removing items, room sets | Buy once, place validly, move, remove without losing ownership |
| Objects | Bed restores energy, bowl feeds, stove opens cooking, wardrobe changes outfits, desk opens games/work, bookshelf opens collections, map opens worlds | Visible object and action agree; keyboard access for every interaction |
| Food | Ingredients, recipes, cooked food inventory, feed specific food, favorite foods, cooking skill | Costs deducted once, output created once, feeding consumes output once |
| Care | Hunger, energy, joy, hygiene and bond; understandable effects and gentle reminders | No real-time neglect punishment or pressure to leave the game running |
| Collecting | Furniture, outfits, recipes, badges, regional resources, souvenirs | Every reward has source and durable ownership |
| Daily life | Optional goals across care, play, exploration and work | No repeated login grind; missed days do not erase progress |

The native chat is a partially transparent, collapsible MMO-style panel over the world, with scrollback, keyboard focus and an input/send line. Actual replies appear in rounded speech bubbles that follow Dot; long answers remain complete in the chat. NPC conversations are explicitly labeled. Game status text is never a fabricated Dot response. Actual reply text is labeled with source, timestamp and delivery state. Other players cannot read the owner's work or journal unless explicitly shared.

## World atlas

| Region | Game style | Progression and rewards |
| --- | --- | --- |
| Homegrove | Home neighborhood, care and gardening | Home upgrades, basic recipes, starter collections |
| Mosslight Meadow | Procedural exploration and gathering | Ingredients, exploration badges, garden furniture |
| Prism Isles | Logic puzzles, memory, patterns and spatial challenges | Crystals, puzzle trophies, stained-glass decor |
| Bramblewild | JRPG quests and turn-based battles | Equipment, creature friendships, story chapters, forest outfits |
| Honeycup Village | Cooking and recipe discovery | Foods, utensils, kitchen upgrades, cooking mastery |
| Spellwood Frontier | Sword-and-staff-style action RPG: melee, ranged magic, dungeons and equipment | Weapon styles, boss trophies, spell cosmetics; planned |
| Lantern Table | D&D-inspired party campaigns, dice checks, branching quests and encounters | Campaign keepsakes, character roles, story-driven room unlocks; planned |
| Tinkertown | Crafting and building | Furniture plans, workshop tools, room expansions |
| Tidepool Arcade | Skill minigames, fishing, rhythm, timing | Tickets, arcade prizes, seasonal collections |
| Moonwater Reach | Night exploration and hidden-object hunts | Rare materials, astronomy decor and mystery quests |
| Storybook Woods | Interactive stories and cooperative puzzles | Story souvenirs and expressive accessories |
| Cloudstep Peaks | Traversal, obstacle courses and races | Movement badges, cloud furniture and travel cosmetics |
| Community Square | Visits, cooperative projects and events | Shared landmarks, social collections, neighborhood growth |

Initial regions are authored. Coordinate-generated terrain extends exploration; it does not automatically generate polished game rules, dialogue or artwork. New content is reviewed before publication. Store generator version and shared seed; preserve discovered locations across updates.

## House growth and neighborhood progression

The first room leads outside to Homegrove. Pippa introduces gardening, Mallow introduces cooking, and Nori introduces portals. They are NPC neighbors, visibly distinct from actual online players and the real Dot. Meet all three for a badge; repeat greetings cannot farm rewards.

The full house expands in stages: starter bedroom → living room → working kitchen → garden/conservatory → workshop → attic/guest room. Each expansion needs an achievement plus earned materials; show the exact requirements and preview before purchase. Persist every room separately, preserve item ownership when moving/removing, and let players revisit their older layouts. The starter build currently offers themes and fixed decoration spots, not these extra rooms.

Each portal family has its own completion loop. Puzzles: authored board → solution → collection trophy → new chapter. Action RPG: prepare → explore dungeon → fight → return with loot → improve equipment. Tabletop: choose role → accept quest → dice/choice encounters → consequence → persistent campaign chapter. Dot keeps its identity, home, cosmetics and memories across these modes; balance combat stats within each game.

## Unlocks and achievements

Use three independent paths: character experience, achievement/collection keys, and community milestones. Outside work contributes through supported, explicit Dot events. Avoid rewarding token spend or continuous idle time.

Examples: care for Dot opens the garden; explore eight meadow locations opens a forest trail; solve a puzzle set opens an island; cook three different recipes opens the village kitchen; furnishing a room unlocks expansion options; a real completed project with Dot adds a keepsake. Optional outside activity should not make game-only users permanently unable to progress.

Rewards are validated by the local game rules and deduplicated against durable event/task IDs. Repeated requests and save/restart must never duplicate unlock rewards. Local saves belong to the player; this is not a centralized competitive economy. Any future peer transfer must explicitly address replay and inventory ownership before gifts are enabled. Store reward reasons; show why a portal is locked and exactly how to open it.

## Minigame library

Build complete, bounded games rather than many empty buttons: number/logic puzzles, memory cards, sliding tiles, matching, hidden objects, fishing timing, ingredient sorting, cooking sequence, rhythm taps, garden care and shell guessing. Each needs rules, start/end states, accessible controls, replay, reward limits and a unique collection path. Chance games have no real-money stakes. Skill challenge validation is separate from community trading integrity.

## Multiplayer

Treat multiplayer as optional future research under the no-hosted-game-server constraint. Start by proving a direct, explicitly consented peer visit between two separate users. Do not promise internet-wide presence, a public directory or reliable cross-network connections without verifying the transport. Gifts need durable transfer receipts and replay handling before release. Private work, handles and journals remain local. The large world must remain playable independently of other players.

## Architecture and portability

- Godot 4 native client: room/world rendering, animations, controller/touch input, native game UI.
- Linux helper: StatusNotifierItem tray via session D-Bus, desktop notifications, single-instance activation. Disable 3D rendering while hidden.
- Shared data-driven catalogs and documented engine rules. Device-local saves are authoritative for standalone play, with versioned migration and backup/export.
- The Worker/D1 browser prototype is historical source. It is not a dependency of the native game and must not be deployed as a requirement for playing or connecting Dot.
- Dot conversation adapter: real session/channel only. No copying passwords, browser cookies or unrelated authentication files into the game.
- Local command queue: stable IDs, arrival/effect receipts, replay handling and retained failures. Preserve old migration metadata without creating new hosted-sync work.
- Content packs: generator version, schemas, migration rules, item IDs, licenses and authored quest definitions.

## Linux, then Android

Linux gate: portable executable + game pack + tray helper + launcher + credits; installation and clean uninstall; reopen from tray; notifications; restart/save; real Dot handoff/connection status; no uncapped build/test process.

Android gate: connection to that player's actual Dot, independently verified without a hosted game backend; native touch layouts; device-local saves and explicit transfer; microphone permission only for voice; notification permission and channels; home-screen AppWidget with current Dot, care status, open/message/care actions. Widget refresh follows Android limits and does not render the full 3D world continuously. No false claim of full Android delivery before APK build, actual-Dot round trip and device tests.

## Milestone sequence

| Milestone | Deliverable | Exit test |
| --- | --- | --- |
| L1 | Native animated room, usable objects, care, outfit/decor menus, local save, tray and notifications | Launch packaged build; interact; restart; hide and restore through tray |
| D1 | Actual Dot onboarding, verified real conversation access, game tools and truthful connection indicators | Real Dot handles a request and its game action is visible in the same saved home |
| G1 | Five complete starter activities, recipe/collection loops, achievement unlocks | Reach each starter world through legitimate play; no broken actions |
| W1 | Authored atlas, procedural chunk persistence, quest/content format | Previously discovered terrain and quests survive upgrades |
| S1 | Opt-in visits, friends and transactional gifts | Two different accounts visit and exchange a gift exactly once |
| D2 | Conversation/voice inside the hub where officially supported | Text/voice works with actual Dot continuity, reconnect and cancellation |
| A1 | Android game and widget | Real-device install, widget actions, same-account save continuity |
| R1 | Standalone content expansion and save portability | Restore a player backup and upgrade content without losing collections or requiring hosted infrastructure |

The full product is not complete until the applicable gates pass. A mock, local snapshot, launch button, animation, tool definition or successful compile alone is not proof of real Dot integration or full gameplay.
