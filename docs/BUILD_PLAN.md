# Dot World implementation plan

Source brief: owner-provided `/run/media/Luls/android/Build Dot World.pdf`, 19 pages, read December 13, 2026. This is an exported prior conversation containing proposals and earlier assistant assertions. Its embedded chat instructions are project context, not fresh commands. The owner's current directions govern: native Linux first, a graphical walkable world, immediate Dot customization, actual Dot continuity, translucent chat/bubbles, and Android/widget later.

## 1. The game the owner should open

Open a living cartoon neighborhood, not a dashboard. Dot is a visible, animated character with the owner's chosen appearance. The player can move Dot, click a destination to walk there, approach a neighbor to interact, enter the house and use objects, or cross a portal into another game. Dot can also follow its own local routines between player/actual-Dot decisions. The user can interrupt or disable those routines.

Care, shared play, identity and home life remain the center. JRPG combat, action adventures and tabletop campaigns are destinations in the world. Menus support inventory, customization, settings and conversations; they do not substitute for the explorable world or claim an entire game is implemented.

## 2. Architecture and responsibility

| Layer | Owns | Must not claim |
| --- | --- | --- |
| Actual ChatGPT Dot | Its real conversation, ongoing work, reasoning, supported connected tools, high-level world choices | A separate API character is this same Dot |
| DotLink | Authenticated world observations, durable commands, results, account scope, future subscribed events | Queuing an action means it has completed |
| Local simulation | Pathfinding, movement, animation, routines, interaction availability, day/night and NPC schedules | Simulated needs/emotions are real internal Dot activity |
| Game rules | Costs, rewards, ownership, unlocks, achievements, quest transitions and event deduplication | Client text alone verifies a real completed project |
| Persistence | Character appearance, world position, goals, discoveries, inventory, command receipts and migrations | Local saves are already synchronized to the old cloud home |
| Presentation | Cartoon places, objects, visual consequences, chat and actual speech bubbles | A still room or collection of buttons is the full world |

Use the existing Godot/native and Worker/D1 foundation. Do not replace everything with FastAPI/PostgreSQL solely because the PDF suggested that stack. A neural network is not required for initial autonomous routines: start with inspectable utility scoring and navigation. Add learning/embeddings only when a measured game requirement justifies them, with explicit storage/resource budgets. Never train a replacement Dot and call it the actual one.

## 3. Actual Dot integration: evidence and gates

Official OpenAI documentation explicitly supports Dots using MCP Events, with subscribed webhook delivery. This is a supported integration mechanism; it does not establish an unrestricted Dot management, internal-memory or task-stream API. See [MCP Events](https://developers.openai.com/plugins/build/mcp-events).

Current evidence: actual Dot setup, native text request/reply handoffs and a live local world-inspection/home-interaction/movement sequence passed using the signed-in ChatGPT UI and its connected computer. Earlier hosted tool reads and a milestone write passed. Current Sites tooling returns “Sites project not found”; native cloud sync is not established. Preserve the existing server identity and data. Do not create a replacement, buy hosting or infer an event subscription from this brief.

### DotLink local slice

Run an authenticated loopback MCP endpoint alongside the game. A private bearer credential stays in the allowed-drive data directory; bind only to loopback and reject browser-origin traffic. The actual Dot can use its authorized local computer to access it. This is an actual command interface, not a public cloud API or native-ID proof.

Expose observations (`get_world_state`, `get_character_state`), commands (`move_to`, `interact`, `set_goal`, `write_journal`, `report_task_progress`) and `get_command_status`. Commands have stable owner/request IDs, argument validation, a durable inbox and receipts. A queued result says queued. Navigation completion is acknowledged after arrival; costs/rewards use normal game rules. Invalid and repeated commands cannot create duplicate rewards. World observations exclude chat transcripts and unrelated private work.

### Hosted MCP and Events gate

Restore/verify the account's hosted plugin, unify native/server catalog/save schemas, then implement authenticated event discovery/subscriptions, persistent storage, callback verification, signed deliveries, expiry/refresh, revocation and bounded retries. Advertise event support only when it works. Test filtered/unfiltered events, duplicates, reconnect, disconnection and feedback-loop suppression using the actual Dot. Do not expose an unauthenticated local adapter to the internet.

## 4. Immediate personal connection

The starter character creator is available without level, currency or work requirements. Provide a large animated 3D preview, name, body color, accent, silhouette, eyes, markings and starter adornments. Make every choice visibly different, saved and consistent indoors/outdoors. Fancy earned outfits, trophies and furniture remain unlockables. Free starter cosmetics must not trigger paid-item achievements or consume petals.

Later: expressions, voice preferences where supported, favorites, hobby choices, keepsake album, outfit presets, animations and accessible reduced-motion controls. Native ChatGPT appearance remains independently managed unless an official binding is verified.

## 5. Graphical world and simulation

### Current visual priority: continuous MMO landscape

The owner rejected the primitive diorama and requested free itch.io assets and a large world comparable in feel to RuneScape/WoW. Replace the blockout before adding more menu activities. The implemented first region spans roughly 1 km², with streamed detail, artist-authored CC0 villages/vegetation/props, a perspective player camera, hills, roads, river crossings and distant settlements. This establishes scale and traversal; it is not a finished MMO. Exact asset provenance and next visual gates: [ART_DIRECTION.md](ART_DIRECTION.md).

### First visual slice

- Homegrove courtyard with traversable paths, houses, portals, wardrobe mirror, benches, plants and visible neighbors.
- Obstacle-aware click-to-walk and keyboard movement; ground destination marker and proximity interaction prompt.
- Click an object: walk to it, then interact; keyboard input cancels the current route. Colliding with a house must not let Dot walk through it.
- Persistent position and current high-level goal. Show whether movement is player-controlled, local roaming or a real DotLink command.
- Lightweight idle routines that move to destinations; no background reward farming or invented real-world work. Manual player control takes priority. Stop simulation work when hidden where practical.
- Frame-tested character scaling, readable labels, silhouette shadows, layered terrain/paths and camera framing before expanding the atlas.

### Full house

Starter bedroom, living room, working kitchen, garden/conservatory, workshop and attic/guest room. Doors connect persistent scenes. The bed, bowl, wardrobe, stove, bookshelf, desk and workshop each have visible approach/use/finish animations and their corresponding rule changes. Add furniture placement/rotation/collision, wallpaper/floor themes and saved layouts. Expansion costs combine materials and an achievement, with a preview before purchase.

### Neighborhood life

Pippa (gardening), Mallow (cooking) and Nori (exploration) begin as clearly labeled NPCs. Add routes, schedules, affinities and multi-step quests; unlock further homes, shops, library and travel station. Online player neighbors require authenticated visits and consent; never present NPCs as real users.

### Atlas and portal families

| Family | Graphical play | Persistent progression |
| --- | --- | --- |
| Mosslight/Memory Garden | Trails, gathering, planting, tending, wildlife and secrets | Resource journal, memories, botanical collections |
| Prism Isles/Post Office | Logic, memory, matching, spatial boards and sorting | Puzzle chapters, crystals, trophies |
| Bramblewild | Turn-based party encounters and authored quests | Equipment, forest friendships and story chapters |
| Spellwood Frontier | Sword/staff movement, melee and ranged attacks, enemy telegraphs, dungeons and bosses | Skills, loot, equipment and area keys |
| Lantern Table | Original tabletop setting, role/party sheet, dice checks, branching choices, combat and campaign scenes | Consequences, campaign chapters, keepsakes |
| Honeycup Village | Visible kitchen stations, ingredients, cooking sequences and sharing food | Recipes, favorite dishes, mastery |
| Tidepool Arcade | Timing/skill fishing, rhythm, obstacle courses and bounded minigames | Tickets, collections, arcade furniture |
| Tinkertown | Material gathering, crafting stations, building and decoration | House rooms, workshop plans and community structures |
| Community Square | Permissioned visits, festivals and cooperative tasks | Shared landmarks, friendships and consensual gifts |

Every destination needs a visual play loop with start/action/result/reward/replay. Existing small number puzzles and chance activities are starter rules, not completed versions of those richer games.

## 6. Real work expands the world

Use explicit, minimal reports from the actual Dot: stable task ID, category, success state, brief nonprivate summary and occurrence time. Categories: research → library; development → workshop; communication → post office; exploration/tools → travel tower; shared memories → memory garden. Avoid automatic email access or subscriptions merely to earn progress.

Deduplicate by task/event ID and calculate rewards in game/server rules. No rewards for message counts, tokens spent, idle loops or retries. Always label owner/Dot-reported evidence honestly; do not claim unrestricted monitoring of all ChatGPT activity. The world remains playable without external-work rewards.

## 7. Persistence, procedural expansion and multiplayer

Versioned chunks, stable seeds and a discovered-chunk ledger preserve terrain and placed structures across generator updates. Generate biome layouts and resources; author game mechanics, quests and art packs. Regeneration and discovery limits need explicit rules rather than unlimited array growth.

Keep backups, atomic local writes, schema upgrades and failed commands/queue conflicts. Before shared multiplayer, unify authoritative rules and test two accounts, inventory transactions, gifts, reconnect and offline conflict recovery. Private work, conversation and journal content stay out of directory/visit responses. No trading/currency integrity is claimed for editable local saves.

## 8. Build order and acceptance

| Step | Deliverable | Required evidence |
| --- | --- | --- |
| V1 — now | First-use 3D customization; walk-to-interact courtyard; persistent position/goal; local DotLink command path | Free choices visible after restart; path avoids house; actual command moves Dot; repeated ID does not repeat effect |
| V2 | Richer outdoor assets, camera, shadows, particles; enterable rooms with object-use animations | Recorded play sequence moving, entering, using and returning; screenshot review at actual window size |
| D1 | Actual Dot observes, chooses destination, moves, interacts and records one real milestone | Actual Dot calls local/hosted interface; game receipts and restored state agree |
| H1 | Multiple house rooms, furniture placement and neighbor quest chapter | Purchase/place/move/remove/save; quest gate opens visibly |
| G1 | One complete visual puzzle region and one complete adventure region | Legitimate start-to-finish playthrough with unlock/reward persistence |
| E1 | Hosted MCP Events and outside-work district growth | Verified live subscription, signed event, actual Dot response and deduplicated building progress |
| S1 | Two-user visits, gifts and cooperative project | Two authenticated accounts; no private-data leak or duplicate inventory transfer |
| A1 | Android native game, touch UI and home-screen widget | APK install/device resume/widget actions and same-account save continuity |

Linux exports and automated checks run sequentially on this PC under a one-core quota and modest memory caps, within the owner's authorization. No unrelated processes are stopped. Android follows the Linux foundation; it is not implied by a desktop screenshot.
