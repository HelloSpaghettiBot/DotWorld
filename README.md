# Dot World

A standalone Dot living space for Linux, Windows, macOS and Android. The Linux/X11 build connects to the owner's actual ChatGPT Dot; the other platform builds currently provide local gameplay and saves. Home, care, collecting, and the relationship with Dot are the center. Walk into Homegrove to meet NPC neighbors and use portals into different kinds of games. The native client is the primary interface; the earlier browser/server prototype remains in this repository.

Current development follows the standalone game/widget requirement: **no hosted Dot World backend and no owner VPS**. The native runtime saves locally and no longer loads its former hosted cloud client. A new desktop widget mode shares the actual running world, Dot, chat and progress; use **Desktop widget**, or launch with `-- --widget`. Pin it above other windows, care for Dot, hide to the tray, or expand into the full game. This is unreleased development; public 0.4.0 builds are unchanged. Cross-platform actual-Dot connectivity remains unfinished: [connection requirements](docs/LOCAL_DOT_CONNECTION.md).

[Widget preview and verification](docs/VERIFICATION_STANDALONE_WIDGET.md).

Android connection is the immediate priority. Development now targets the **actual signed-in ChatGPT Android app** through its `/dots` link and an opt-in on-device bridge. The player reviews and sends the prepared message in ChatGPT; matching structured replies return to the existing game chat, speech bubbles and bounded action queue. The default connection screen no longer offers email setup. This bridge is experimental and still requires a signed-in actual-Dot round trip; it does not complete cross-platform connection or change the public 0.4.0 release. See [Android connection evidence](docs/ANDROID_DOT_CONNECTION.md).

The local installation includes a **Dot World** desktop shortcut. Launch the built application with `outputs/native-linux/DotWorld.sh`, or the installed **Dot World** application-menu entry. The Linux build uses Godot's release runtime, not a browser. It includes a system tray beside the clock, hide/restore, notification settings, and local saves. Closing the window hides it when the tray is available; use the tray menu to quit.

Get it on [itch.io](https://lulssquad.itch.io/dot-world), download the [platform prereleases](https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.4.0) or visit [Dot World on luls](https://luls.lol/dot-world/). Distribution status and checksum: [PUBLISHING.md](docs/PUBLISHING.md).

![Homegrove world](docs/images/world.png)

![Rebuilt cottage room](docs/images/home.png)

![Prism Isles — separate puzzle universe](docs/images/prism.png)

## Platform builds

Desktop downloads are at 0.4.1; Android 0.4.2 adds fullscreen landscape, a notch-safe compact HUD, translucent analog stick, Use/Hop buttons, swipe/pinch camera and saved opacity, size, spacing, sensitivity and left-handed settings. The signed APK supports Android 7+ ARM64/x86-64; its experimental actual-Dot app bridge requires the official ChatGPT Android app and physical testing. Windows/macOS include native status icon code; actual-Dot transport there remains unfinished. The Mac bundle is ad-hoc signed and not notarized. See [mobile update](docs/RELEASE_0.4.2.md) and [platform evidence](docs/VERIFICATION_0.4.0.md).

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

Native saves currently stay on each device. Cloud synchronization, friends/visits/gifts, online player neighbors, action RPG and tabletop campaigns, house expansions, cross-platform actual-Dot connection and the Android widget remain unfinished. The existing Sites service tools now return “Sites project not found”; no replacement was created. Earlier server integration does not prove current availability or native sync.

## Development

Source: `native/` (Godot 4.6.3), `android-bridge/` (native ChatGPT handoff), `worker/` (historical Worker/D1 backend), `web/` (earlier browser prototype). Node 22 runs the dependency-free backend tests. Godot and export templates are installed on the allowed SURFACE_DATA drive; `GODOT_BIN` overrides the local binary used by the package script. `native/export_presets.cfg` defines all four exports. Android uses the matching Godot Android Gradle source template, SDK and JDK; `scripts/prepare-android-bridge.py` compiles the bridge AAR and limits Gradle to one worker/1536 MiB heap. `scripts/export-android.py` prepares the bridge and reuses a private release signing key in the local tools store. Back up that key securely for future APK updates. `scripts/package-platforms.py` stages Windows/macOS/Android from explicit export inputs and includes their platform instructions.

Keep local builds/checks sequential and resource-capped. The owner authorized this PC. Current work is limited to one CPU core in aggregate; tests use 1–2 GiB, native exports/runtime 2 GiB and isolated Android emulation at most 4 GiB. Run heavy work sequentially.

```sh
systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=1G godot --headless --path native --script res://tests.gd
DOTWORLD_DATA_DIR="$PWD/.data/smoke" systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=1G godot --headless --path native -- --smoke-test
systemd-run --user --scope --quiet -p CPUQuota=100% -p MemoryMax=2G scripts/package-linux.sh
node --test tests/engine.test.mjs tests/server.test.mjs
```

The source-tree launcher saves to ignored `.data/native`; the executable alone defaults to Godot’s writable `user://` directory. The Linux portable launcher keeps adjacent `dotworld-data` for compatibility. Set `DOTWORLD_DATA_DIR` to choose another allowed-drive location. Private conversation/snapshot files are never committed. The bridge does not copy credentials, access tokens, or browser cookies.

## Standalone world direction and historical prototype

The earlier Worker implements account-scoped D1 saves, optimistic revisions, an idempotent event ledger, Dot-facing tools, five starter regions, and an opt-in directory. It is historical prototype source, not a dependency of the standalone native app. Existing migration metadata remains preserved in local saves. The localhost test adapter must never be exposed publicly.

GitHub and itch.io distribute the executable. Game simulation, achievements and saves run on the player's device. The project must not add hosted game servers; future visits, transfer and actual-Dot transports must respect that boundary.

See [the expedition chapter](docs/EXPEDITION_CHAPTER.md), [Prism Isles](docs/PRISM_ISLES.md), [world design](docs/WORLD_DESIGN.md), [roadmap](docs/ROADMAP.md), and [verification](docs/VERIFICATION.md). The complete large multiplayer world is still in development.
