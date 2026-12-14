# Standalone desktop widget — December 14, 2026 (unreleased)

The native game no longer loads the former hosted cloud client. New gameplay uses local rules and saves; existing migration metadata is retained without replay. No backend was deployed, no account credentials were added and public 0.4.0 downloads are unchanged. Cross-platform actual-Dot transport is still a release gate.

## Checks

- 139 native gameplay/protocol checks passed.
- 21 widget checks passed: live world/avatar retained, shared pending chat, compact HUD, local care/progress, pin preference, tray hide/render suspension/restore state, full window restoration, wardrobe expansion, indoor/outdoor/puzzle continuity and restart preferences.
- 9 platform input/persistence checks passed with an isolated fresh save.
- 11 Python local-interface checks passed.
- Native DotLink integration passed movement and arrival, blocked destinations, wardrobe use, deduplicated reward retry, restart/receipts, portal travel, physical gathering and real-engine work/wait/completion handling during movement. These use an automated local tool client; no new live actual-Dot chat round trip is claimed.
- Linux release export succeeded. Real rendered 480×640 captures of Homegrove, the bedroom and Prism Isles were inspected with no script/runtime errors. QA used a private Xvfb display and Mesa software rendering; the installed desktop game stayed closed. Xvfb's unsupported VSync warning is expected. The capture fixtures contain fresh test progress, not the owner's home or conversation.
- Launcher shell syntax, tray helper compilation and diff whitespace checks passed. The rebuilt release smoke passed; an isolated lock-holder test verified that launching with `-- --widget` sends the existing instance a widget activation rather than launching a second game. The installed desktop shortcut includes the widget action.

All checks/builds ran sequentially on this PC under CPUQuota=100%; Godot/QA scopes had a 2 GiB memory cap and 512 MiB swap cap. No unrelated application was changed. Owned QA processes stopped afterward. The owner's saved home remained unchanged.

![Fresh test home in desktop widget mode](images/widget.png)

## Limits

Windows/macOS widget behavior is implemented in shared code but not independently verified on native hardware. Android does not enter desktop widget mode; its AppWidget is unfinished. Existing actual-Dot handoff remains the calibrated Linux/X11 desktop path. Widget mode does not establish Windows/macOS/Android actual-Dot connectivity, hosted multiplayer, automatic account-wide activity observation or embedded voice.

The widget is a normal movable/resizable native window with optional always-on-top, rather than a KDE Plasma extension or Android launcher widget. It shares the full game's simulation and data, so expanding it continues the same world.
