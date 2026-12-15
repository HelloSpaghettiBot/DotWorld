# Dot World 0.5.0 verification

## Actual existing-Dot evidence

December 15, 2026: the owner’s existing Dot, verified in its continuing ChatGPT conversation, subscribed to the native game's `message.created` event after a signed callback challenge. No new assistant was created.

- Linux native game: actual in-game message → real Dot reply → `set_goal` → saved completed receipt.
- Linux restart: a second actual round trip passed with the ChatGPT browser work tab closed.
- Android API35 x86-64: ChatGPT was not installed, the desktop game/poller was stopped, and the ChatGPT browser tab remained closed. The Android game independently delivered a message. The actual Dot used `reply_to_player`, `set_goal` and `get_command_status`; all three responses uploaded with HTTP 200. Android saved its actual reply, matching goal and completed action receipt.
- Windows x64 export under isolated Proton Wine 10 on Linux: passed an actual message/reply/goal/receipt round trip with the same Dot. `reply_to_player`, `set_goal` and `get_command_status` response uploads were HTTP 200. This is compatibility evidence, not physical Windows testing.
- Android Keystore force-stop/relaunch: passed. The plaintext QA bootstrap had been deleted; Android restored the connection from encrypted Keystore-backed material and completed a second real reply/action/receipt round trip.

Private request IDs, tunnel/key material, callback secrets, conversation URLs, transcripts and QA saves are excluded from source and public evidence. Only tool names, result flags, counts and HTTP status codes appear in diagnostics.

## Automated checks

The native synthetic suite passes 77 checks covering callback ownership, exact signatures, DNS/URL restrictions, principal binding, secret rotation, unsubscribe races, timeout grammar, persisted deliveries, same-ID retries, cancellation, reply deduplication, actual local command execution/receipts and encrypted desktop credential storage. These fixtures are not counted as real Dot replies. Regression suites passed: platform/menu/save 9, mobile controls 68, widget 21, authored world/chapter 127, legacy Android protocol 29 and legacy mail protocol 40. The mobile suite requires --touch-preview; an initial invocation without that flag timed out, and the corrected invocation passed all 68 checks. Build and QA Python syntax and the eleven-tool catalog also passed. All four release exports and archive checks passed. Linux, Windows and Mac production packs contain the normal main scene, the eleven-tool catalog and all native connection modules; QA loaders are excluded. The APK includes the native modules and excludes private configuration and QA loaders.

## Limits

No physical Android, native Windows or Mac run is claimed. The game connection is an advanced private-device setup requiring the player’s own eligible OpenAI/ChatGPT account. Android app background suspension and an AppWidget are not implemented. No Dot World backend or owner VPS is used. macOS is not Apple notarized and Windows is unsigned.

## Release manifest correction

The final artifact check found Android manifest-merger compatibility permissions from the native bridge library’s missing target SDK: phone state and legacy external storage. The bridge now declares minimum API24/target API36. The export script rejects any final APK uses-permission set other than INTERNET. This changes library metadata, not the tested native game or connection code. The rebuilt release passed: INTERNET is its only uses-permission. APK v2 signature verification passed with the same certificate as 0.4.2; package version is 500/0.5.0, minimum API24, target API36, ARM64 and x86-64. The Windows executable is AMD64 PE. Mac x86-64/ARM64 slices, executable mode and three sealed resource SHA-256 hashes passed.

## Published artifacts

GitHub v0.5.0 publishes all four platform ZIPs, the raw signed APK and five checksum files. All ten GitHub asset digests match the local SHA-256 values. All four itch channels processed 0.5.0. Fresh anonymous-access build downloads matched all 52 staged files by SHA-256: Android 9, Windows 11, Mac 16 and Linux 16. The allowed download drive is NTFS and does not preserve POSIX modes; executable metadata was verified in the public Linux/Mac ZIPs rather than inferred from extracted NTFS file modes. The public itch listing and all platform labels/setup instructions were updated and checked.

The owner’s desktop game remains closed. No owner VPS was used, no private configuration was published, and historical luls archives were not replaced. The existing luls link to itch provides the updated platform downloads. Native Mac and Windows hardware and physical Android testing remain unverified.
