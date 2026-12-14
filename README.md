# Dot World

A standalone Linux living space for the owner's actual ChatGPT Dot. Home, care, collecting, and the relationship with Dot are the center. Walk into Homegrove to meet NPC neighbors and use portals into different kinds of games. The native client is the primary interface; the earlier browser/server prototype remains in this repository.

The local installation includes a **Dot World** desktop shortcut. Launch the built application with `outputs/native-linux/DotWorld.sh`, or the installed **Dot World** application-menu entry. The Linux build uses Godot's release runtime, not a browser. It includes a system tray beside the clock, hide/restore, notification settings, and local saves. Closing the window hides it when the tray is available; use the tray menu to quit.

Get it on [itch.io](https://lulssquad.itch.io/dot-world), download the [Linux prerelease](https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.3.0) or visit [Dot World on luls](https://luls.lol/dot-world/). Distribution status and checksum: [PUBLISHING.md](docs/PUBLISHING.md).

![Homegrove world](docs/images/world.png)

![Rebuilt cottage room](docs/images/home.png)

![Prism Isles — separate puzzle universe](docs/images/prism.png)

## Playable now

- Graphical trail atlas, six persistent landmarks, three neighbor requests, a four-lantern outdoor puzzle, camp rest and four earned room keepsakes.
- A separate Prism Isles universe: KayKit stone ruins floating above a blue void, three physical switch courts, unlocking bridges, hints/resets and a final Star Vault. Dot moves through the scene; progress and one-time rewards survive restart.
- luls branded startup splash.

- Rebuilt cottage bedroom using the same CC0 Quaternius art as the outside world, with floor movement and interactive furniture.
- Continuous roughly 1 km² outdoor region with streamed terrain/foliage, textured CC0 itch.io cottages and props, hills, roads, river/bridges, three NPC neighbors and seven portal gates. Perspective camera: WASD/arrows walk, Shift run, Space jump, E use, right-drag orbit, wheel zoom.
- Footless, bouncing Dot; care, XP, bond, petals, names, colors, hats/accessories, four rug themes and collectible decorations.
- Visible trail gathering on the continuous landscape; arithmetic puzzles; turn-based woodland battles; cooking; ingredient fishing and shell guessing; twelve-card memory game; berry gardening.
- Nineteen one-time badges, level and achievement gates, explicit outside-work milestone journal with one rewarded report per UTC day.
- Translucent MMO-style chat, Enter to focus/send, Escape to leave input, scrollable history, collapse, and speech bubbles following Dot. The Bubble button replays the latest saved actual reply.

Art provenance and the next visual milestones: [ART_DIRECTION.md](docs/ART_DIRECTION.md). Distant settlements and shared-biome destinations still need their full authored quests and unique biome art.

- Real task activity reports produce reading, typing/building, writing, waiting and celebration poses, indoors and outside. Between tasks Dot explores reachable trails. Menus keep the current scene behind them. See [activity behavior](docs/ACTIVITY.md).

## Your actual Dot

Real desktop text replies and a live DotLink world inspection, return-home action and movement arrival were verified with the owner's actual Dot. The game hands a message to the signed-in ChatGPT desktop conversation; Dot uses its authorized connected computer to return a matching local reply. Only that returned text is shown as Dot speech. No separate model is impersonating Dot.

This is a visible desktop bridge, not a public Dot API. It needs the existing ChatGPT app, connected-computer permission, X11 tools, and the verified 1920×1034 ChatGPT window layout. It switches apps briefly when sending. UI changes may require recalibration; errors remain visible. Voice currently opens ChatGPT's call surface and is not verified as in-game voice. See [connection details](docs/CONNECT_YOUR_DOT.md).

Native saves currently stay on this PC. Cloud synchronization, friends/visits/gifts, online player neighbors, action RPG and tabletop campaigns, house expansions, Android and its widget remain unfinished. The existing Sites service tools now return “Sites project not found”; no replacement was created. Earlier server integration does not prove current availability or native sync.

## Development

Source: `native/` (Godot 4.6.3), `worker/` (Worker/D1 backend), `web/` (earlier browser prototype). Node 22 runs the dependency-free backend tests. Godot and export templates are installed on the allowed SURFACE_DATA drive; `GODOT_BIN` overrides the local binary used by the package script. `native/export_presets.cfg` points to the owner-selected export template.

Keep local builds/checks sequential and resource-capped. The owner authorized this PC and up to half its cores; development used CPUQuota=100%, tests at 1 GiB and native exports/runtime at 2 GiB.

```sh
systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=1G godot --headless --path native --script res://tests.gd
DOTWORLD_DATA_DIR="$PWD/.data/smoke" systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=1G godot --headless --path native -- --smoke-test
systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=2G scripts/package-linux.sh
node --test tests/engine.test.mjs tests/server.test.mjs
```

The source-tree launcher saves to ignored `.data/native`; the executable alone defaults to adjacent `dotworld-data`. Set `DOTWORLD_DATA_DIR` to choose another allowed-drive location. Private conversation/snapshot files are never committed. The bridge does not copy credentials, access tokens, or browser cookies.

## Server and full-world plan

The earlier Worker implements account-scoped D1 saves, optimistic revisions, an idempotent event ledger, Dot-facing tools, five starter regions, and an opt-in directory. Its catalog is separate from the expanded native catalog; migration and authentication must be verified before enabling synchronization. The localhost adapter injects a test identity and must never be exposed publicly.

GitHub and itch.io can distribute the executable; GitHub Pages/itch static hosting do not run the persistent backend. Free-tier backend portability still needs independent authentication and quota verification. No paid hosting account was purchased.

See [the expedition chapter](docs/EXPEDITION_CHAPTER.md), [Prism Isles](docs/PRISM_ISLES.md), [world design](docs/WORLD_DESIGN.md), [roadmap](docs/ROADMAP.md), and [verification](docs/VERIFICATION.md). The complete large multiplayer world is still in development.
