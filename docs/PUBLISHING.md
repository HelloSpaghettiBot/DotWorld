# Dot World distribution

## 0.5.0 — actual Dot chat inside the game

Published December 15, 2026 at [GitHub v0.5.0](https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.5.0) and [itch.io](https://lulssquad.itch.io/dot-world). [Direct signed Android APK](https://github.com/HelloSpaghettiBot/DotWorld/releases/download/v0.5.0/DotWorld-0.5.0-android.apk). Release source commit: `2730d4c`; private pairing guide is linked in each package and the public listing.

Actual Linux, independent Android (including Keystore restart), and Windows executable under Proton message/reply/action/receipt proofs passed with the existing Dot. No ChatGPT app switch is needed for routine game messages. Each player needs their own eligible account and private device connection; no owner account or VPS is distributed or used. Native Windows/Mac hardware and physical Android remain unverified. See [verification](VERIFICATION_0.5.0.md).

All ten GitHub asset digests matched local files. Itch processed Linux build 2728251/upload 21425935, Windows 2728254/21439300, macOS 2728255/21439312 and Android 2728257/21439322 as 0.5.0. Fresh downloads matched all 52 staged files by SHA-256. The rebuilt Android manifest declares only INTERNET and retains the previous signing key. All public platform names, description and install/pairing instructions were updated. The existing luls-to-itch link serves these downloads; no luls server changes or VPS connection were made.


## 0.4.0 — platform builds

Release artifacts: Linux x86-64, Windows x64, macOS Universal 2 and signed Android ARM64/x86-64 APK. Public stages use explicit inputs and contain no saved games, conversations or signing material. Archive sizes and SHA-256 digests are recorded in [RELEASE_0.4.0_FILES.json](RELEASE_0.4.0_FILES.json); platform checks and connection limits are in [VERIFICATION_0.4.0.md](VERIFICATION_0.4.0.md).

Published [GitHub v0.4.0](https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.4.0) with four archives and four checksum files; all eight uploaded sizes and GitHub digests matched the local artifacts. Source/tag commit: `f0cbf48`.

All four itch.io channels processed version 0.4.0: Windows upload 21439300/build 2716106, macOS upload 21439312/build 2716116, Android upload 21439322/build 2716117, Linux upload 21425935/build 2716123. Public platform tags and explicit beta labels were inspected. Fresh downloads of all 52 staged files matched every SHA-256 hash and retained executable modes. The public description and installation instructions now cover all four platforms and their connection/testing limits. Existing 0.3.0 luls downloads remain available.

## 0.3.0 — trails and the Star Vault

Published at [GitHub v0.3.0](https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.3.0), [itch.io](https://lulssquad.itch.io/dot-world) and [luls](https://luls.lol/dot-world/). The archive contains 16 explicit files, including the KayKit CC0 license. No owner save, conversation, desktop file or local credential is included.

Archive SHA-256: `1aa604ba139649f7a8fd3de56841497d17b818d9fa79c3157476eb49ce063888`.

GitHub reports both assets uploaded with matching digests. itch.io processed build 2715326 on Linux upload 21425935; a fresh fetch of all 16 files matched the release and retained executable launcher modes. Its public page shows the new chapter and four screenshots. All six luls public files, including the ZIP, matched their source hashes. Apps, Games and Dot World passed 15 page/width browser combinations before and after publication. Previous 0.2.0 links remain available.

## 0.2.0 — previous release

Published December 14, 2026:

- Source: https://github.com/HelloSpaghettiBot/DotWorld
- itch.io: https://lulssquad.itch.io/dot-world
- Linux prerelease: https://github.com/HelloSpaghettiBot/DotWorld/releases/tag/v0.2.0
- Project page: https://luls.lol/dot-world/
- Direct Linux download: https://luls.lol/downloads/dot-world/DotWorld-0.2.0-linux-x86_64.zip

Archive SHA-256: `9a4986ce5ee3aebb9d3a909248649d9d9a1a0ba3bbb196b5f685dec4ce168b74`.

The GitHub release contains the ZIP and checksum. The luls download was fetched and its digest verified remotely; all eight published page/asset/download files matched their expected hashes. Apps, Games and Dot World passed browser checks at 320, 390, 768, 1440 and 1920 pixels before and after publication. Screenshots use fresh local QA saves. Owner chat, saves, tokens and credentials are excluded.

itch.io is public and free, marked as a Linux prototype. Game ID 5611916; channel `linux-x86-64`; upload 21425935; processed build 2711546; version 0.2.0. The cover and two actual gameplay screenshots are visible. A fresh `butler fetch` downloaded and extracted all 15 release files; every file's SHA-256 matches the packaged release, and both launchers retain executable permissions. The public page exposes the free Linux download and installation instructions.

The maintained luls source overlay is kept separately; its website checks run on the VPS under the owner's resource caps. No public server backend or native cloud synchronization was enabled by publishing this download.