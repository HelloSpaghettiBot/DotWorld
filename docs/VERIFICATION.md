# First chapter verification — December 13, 2026

Private preview: https://dot-world-luls.elatedturnip17.chatgpt.site

Local source: `/run/media/Luls/SURFACE_DATA/Projects/DotWorld`.

All local work used sequential commands and project process groups capped at CPUQuota=100%. Build and tests used a 1 GiB hard cap; owned headless browser checks used 2 GiB. The owner authorized this PC and up to half its cores; these checks needed less. No unrelated processes were stopped or reconfigured. Local preview and owned browser processes were stopped after checks.

`node scripts/build.mjs` succeeded. `node --test tests/engine.test.mjs tests/server.test.mjs` passed 26 checks. `node scripts/validate-artifact.mjs` validated the bundled Worker ESM. The test D1 adapter runs against real local SQLite, including the revision/conditional-insert transaction. This does not replace production concurrency/load testing.

`node scripts/browser-check.mjs` passed local care-save, travel, gathering, wardrobe, journal and desktop/mobile rendering checks with no JavaScript runtime exceptions. Screenshots are in ignored `screenshots/`; the local adapter used an isolated local test identity, never the owner's hosted account.

Sites deployment succeeded with MCP enabled. Hosted `/health` reports `ok: true` and `storage: true`. The native database inspector confirms the `DB` binding with `players` and `events` tables. The private plugin ID is `plugin_asdk_app_sites_308cec0f7c54819199085609d3a0523f`; the installation service reports already installed. Its tools have not appeared in this authoring chat, so an actual authenticated Dot round trip remains unverified. A service-token HTTP request to `/mcp` returned 401; this service access is not a substitute for user MCP OAuth.

No claim is made of automatic ChatGPT-wide usage tracking, native Dot appearance changes, verified Dot-ID binding, live avatar multiplayer, gifts, or a completed huge world. These are separate roadmap items. No paid hosting account was purchased; indefinite free Sites hosting was not verified.

## Native Linux chapter and actual Dot — later December 13

The primary interface changed to a standalone Godot 4.6.3 Linux client. Node/backend source was not changed by this chapter. The earlier deployment statements above are historical: subsequent Sites calls returned “Sites project not found,” so current server availability and native cloud sync are not verified. No replacement Site was created.

- **49 native gameplay/protocol checks passed**: immutable transitions, care, purchase/equip ownership, ingredient costs, gather-once, puzzle answers, battle outcome, achievement-gated garden access, planting/tending/harvest resource accounting, no repeat harvest, memory mismatches/completion/no repeated rewards, neighbor badges/no greeting farming, explicit milestone source and daily reward limit, and matching/pending/source validation for actual-Dot replies.
- Headless native smoke passed for room, wardrobe, kitchen, badges, journal, connect/settings/talk, neighborhood and populated garden/memory/puzzle/battle screens; save write succeeded. Release executable smoke also passed. Assertions are checked in the editor/debug runtime; release smoke exercises scene and save execution.
- Linux release export succeeded using the official release template. The package includes the engine executable/game pack, Python helpers, launcher, icon and Questopia/Godot/third-party licenses. It runs without the Godot editor or a browser.
- Packaged runtime scope was inspected: CPUQuotaPerSecUSec=1s, MemoryMax=2147483648, MemorySwapMax=536870912. Builds/checks were sequential and capped. No desktop/browser limits were changed.
- Packaged tray registered through StatusNotifierItem. Hide yielded `IsUnMapped`; activation restored `IsViewable`. Notification daemon accepted a test earlier. The packaged icon path was corrected to the physical adjacent SVG and its existence was verified over D-Bus. A second launcher invocation restored the existing window with one game process remaining.
- Source and packaged native screenshots were viewed. Translucent history/input, real reply bubble, avatar and neighborhood/portal rendering were inspected. Portal labels received a readability/spacing correction after inspection.
- The owner's actual Dot was set up in the signed-in ChatGPT UI without connecting unrelated apps. The first game request returned “Hello, Dot World home, it’s your ChatGPT dot!” in a matching local response. A fresh message entered through the translucent overlay returned “I’d start with Mosslight Meadow so we can follow the trails and bring a few little treasures home.” Matching user/reply IDs and durable history were verified. These were real desktop handoffs, not fabricated test responders.
- Python bridge/tray syntax and shell launcher syntax checks passed. Conversation/request/snapshot files and screenshots remain ignored; no credentials were copied or committed.

The signed-in ChatGPT app and Dot's authorized connected computer are required for this text path. UI calibration is heuristic and currently requires 1920×1034 ChatGPT content geometry. The local source tag is not a cryptographic native Dot identity proof. No in-game streaming voice, native cloud-save migration, live two-player interaction, gift transfer, Android APK or AppWidget is claimed.

## Continuous landscape and local DotLink — latest December 13

The old primitive exterior and gathering boards were rejected by the owner. The replacement source renderer was visually reviewed in the actual Linux game: textured Quaternius CC0 cottages/props/nature and Voxel Core Lab terrain, continuous distant hills, streamed 32 m chunks, roads, river and bridges. Sources and archive hashes are in `native/assets/quaternius/SOURCES.json` and `native/assets/terrain/SOURCE.json`; included license text is bundled. This is roughly 1 km² of traversable first-region coordinates, not a completed MMO.

- 65 native gameplay/protocol/navigation/customization checks passed. New coverage includes building footprints, the large coordinate range, world boundary, blocked river and open bridge crossing. Immediate shape, eye/marking, accent and starter adornment choices preserve currency and earned-cosmetic rules.
- Eight Python DotLink checks passed: authentication and browser-origin rejection, schema bounds, durable event IDs, conflicting retries, receipt recovery and private-transcript exclusion.
- Real-engine DotLink end-to-end checks passed after the new renderer: movement arrival, rejected house destination, approach/use wardrobe, no repeated journal reward, restart position, durable receipts, portal travel and physical gathering with repeat/retry reward protection. These checks use an isolated home and call the real running engine. The subsequent live actual-Dot check is recorded below.
- Headless source smoke passed after the renderer upgrade for panels, scene transitions, chat bubble, character creator and atomic save. Gathering now selects the new landscape.
- The town and forest captures reported 30 FPS with 49 streamed chunks under CPUQuota=100%, MemoryMax=2 GiB and 512 MiB swap. This is a short static-view check on this PC, not a sustained traversal benchmark or Android performance result.
- Camera obstruction geometry was added for cottage walls and tree trunks. Houses retain navigation footprints; bridges provide a floor above water. More authored terrain/settlement interactions and visual character work remain.

Screenshots and isolated homes remain ignored. No private bearer credential, signed download link, transcript or owner save is included in source. The local DotLink endpoint is not a hosted MCP Events service; hosted restoration, live subscription, multiplayer and Android are still separate verification gates. Actual Dot tool choice was subsequently verified below.

The new landscape Linux export and packaged release smoke succeeded. The application-menu launcher was refreshed. A final interaction correction adds the visible gathering markers to DotLink interaction dispatch and waits through the normal action cooldown when a home-side plant first switches into the meadow; its real-engine portal/gather/retry checks passed.

### Installed application and actual Dot tool use

The new release launched with the owner's original appearance, XP, currency, inventory, owned items and achievements preserved (compared against a private pre-upgrade backup). Its private runtime snapshot reported the new Homegrove Frontier renderer active. The native translucent chat was used to send an explicit action request to the actual Dot, asking it to inspect the world, return home if needed and walk to x=0,z=10 without editing code or granting rewards.

The actual Dot submitted one movement command that was correctly rejected for the saved destination context, invoked `interact(home)` successfully, then retried as a new movement command. The second movement receipt completed at x=0,z=10. A matching actual-Dot response was saved as an assistant message with its source tag, the pending request cleared, and the reply appeared both in chat and in the visible speech bubble. The installed-app screenshot was inspected. This is a live actual-Dot action through the authenticated local computer interface; no separate responder or fabricated receipt was used. Hosted MCP Events, cryptographic native Dot-ID binding, voice and multiplayer remain unverified.

## Activity, rebuilt bedroom and desktop polish — December 14, 2026

79 native checks and 10 Python connection checks passed. Real-engine integration passed with home entry, wardrobe, portal/gather interactions and priority working/waiting/completed reports during a long navigation command. Replaying the earlier working command did not resurrect completed work; lifecycle reports awarded no XP or petals. Source and new packaged release smoke passed without runtime errors, including keeping the world behind menus and keeping the room behind menus when inside.

The actual Dot received a real request to review three project documents and recommend ambient behaviors. It reported research as working (sequence 1), reached the study nook, and displayed the research book/animation and reported summary. It later reported completed (sequence 2), and its matching answer reached chat. XP40 and petals64 remained unchanged. Dot could not save the requested ongoing instruction because its private notes were read-only; account-wide automatic reporting is not claimed.

The bedroom was rebuilt using the Quaternius art already used outdoors: walls/windows/floor modules, bed, desk, wardrobe, shelving, lanterns and props. Captures were inspected. Feet were removed from the shared avatar, and movement now bounces. A real right-button drag rotated the outdoor camera. Input release is handled even over UI; indoor orbit/pitch and cutaway walls use the same right/middle drag convention. An unreachable house marker was moved outside the navigation footprint and entry was checked in the engine.

The duplicate upper chat button was removed. A badges panel was visually verified over the same outdoor scene. The desktop launcher symlink was installed and points to the physical allowed-drive package. The tray now exports six ARGB bitmap sizes, including exactly4096bytes for32×32. Its actual Dot icon was visible beside the KDE clock both before and after hiding the game. Hide produced IsUnMapped; tray activation restored IsViewable. Private desktop crops and matching reply/receipts remain in ignored local data.

## Trails, Prism Isles and luls splash — December 14

The 0.3.0 chapter is documented separately in [VERIFICATION_0.3.0.md](VERIFICATION_0.3.0.md): 139 rule checks, 127 real-engine chapter checks, 11 Python DotLink tests, Homegrove and Prism command/restart checks, source/release smoke, native splash inspection and rendered screenshots. The new puzzle world is one original three-court chapter, not the completed full portal game catalog.
