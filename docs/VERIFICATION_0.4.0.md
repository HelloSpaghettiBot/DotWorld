# Dot World 0.4.0 verification

All project builds and checks ran sequentially on this PC with CPUQuota=100%. Native checks/exports were capped at 1–2 GiB; isolated Android emulation at 4 GiB with a one-core guest. Owner saves, conversation files and signing material are excluded from every release stage.

## Game and bridge

- 139 gameplay/protocol rule checks passed.
- 127 real-engine chapter checks passed: routing, arrivals, neighbor requests, landmarks, lanterns, furnishings, Prism courts, reward persistence and return travel.
- Nine platform input/persistence checks passed: touch movement, diagonal normalization, release on focus loss, menu/quit accessibility, camera changes and writable saves.
- Eleven Python DotLink checks passed.
- Main native DotLink end-to-end check passed (movement, wardrobe, gathering, task reports, retries and restart).
- Prism DotLink check initially exposed a completion/snapshot race. Saves now publish their current world snapshot before a persisted completion is visible. The unchanged end-to-end check then passed, including court solving, no duplicate rewards and restart persistence.

## Windows

The x64 release exported successfully and ran its room/menu/save smoke check under Proton Wine 10 on Linux. The isolated QA Wine prefix needed Proton's own vkd3d helper DLLs; none were added to the distributed Windows game. A second Wine run rendered Homegrove with OpenGL on the host GPU, captured an actual frame at 30 FPS and loaded 49 streamed chunks. Native Windows input and the tray icon remain unverified on actual Windows hardware. The executable is unsigned.

## macOS

The ad-hoc signed Universal 2 ZIP exported successfully on Linux. Bundle identifier, executable permissions, Intel x86-64 plus ARM64 Mach-O slices and signed resource SHA-256 hashes were inspected successfully. The bundle has not run on a Mac and is not Apple notarized. It may be blocked by Gatekeeper.

## Android

The release APK exported with package `lol.luls.dotworld`, version code 400, minimum API 24 and target API 36, including ARM64 and x86-64 libraries. APK v2/v3 signature verification passed. The manifest requests no account/storage permissions. Signing material stays in the private local tools store for future updates.

The signed release APK installed and ran in an Android 15 x86-64 emulator with host OpenGL graphics, a 1536 MiB one-core guest and the same 4 GiB process-group cap. The 3D Homegrove screen and touch controls were visually inspected. A held right-arrow touch moved Dot from (0, 5) to approximately (0.882, 4.821) with roaming disabled; HOME paused and saved, and force-stop/relaunch restored the game. The luls splash was verified. Earlier software-renderer attempts crashed before boot or hit the imposed memory cap; the final host-graphics run completed. No physical Android/ARM64 device has been tested. First launch logged a JSON parse warning and shader-cache recompilation warnings; startup completed and later saves parsed correctly. Android startup performance and full touch-device coverage remain beta work.

## Connection boundary

The real-Dot conversation and local task handoff remain Linux/X11-only. The new platforms explicitly disable unsupported chat and explain that connection is unfinished. Local game saves, appearance, progression and scenes remain available. There is no global ChatGPT activity API, cloud save transfer, multiplayer or Android widget in this release.
