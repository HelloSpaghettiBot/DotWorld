# Standalone actual Dot connection — owner requirements, December 14, 2026

The released 0.4.0 Windows, macOS and Android builds do not yet meet the actual-Dot connection requirement. Their local-only status must remain explicit. Do not describe another release as complete until its actual Dot request/reply path is verified on that platform.

## Required boundary

- Each player connects only their own actual ChatGPT Dot through their own account and permissions.
- No owner Dot credential, shared account, prelinked owner profile or owner conversation ships in any build.
- Never use the owner's existing VPS for Dot World.
- No separately hosted Dot World backend. Keep game simulation, identity/customization, saves, commands and receipts on the player's device. This is a standalone game/widget, not a hosted service.
- GitHub and itch.io distribute builds. Earlier permission to consider free hosting does not override the latest explicit requirement to avoid hosting game servers.
- ChatGPT Dot itself remains an online OpenAI service. Offline gameplay must not fabricate actual-Dot replies or task activity.

## Verified research, not completed integration

Official OpenAI Secure MCP Tunnel documentation provides an outbound-only path from a private local MCP endpoint to supported OpenAI products. It avoids a separately hosted Dot World server and public inbound ports. Each user needs their own tunnel/workspace association, a runtime API key and appropriate tunnel/custom-MCP permissions. It is not a universal zero-setup ChatGPT login API. The docs do not support public plugin submission/distribution through a tunnel alone.

Official tunnel-client v0.0.23 has published Linux, Windows and macOS artifacts. Its release has no Android artifact. Android packaging, background execution and an actual Dot round trip remain unverified. Do not equate a desktop tunnel proof with an independently connected Android app.

A next implementation should first prove a local private request/reply and game-command round trip with the player's actual Dot, then verify each platform's transport and account isolation. The tunnel candidate must also demonstrate how a game message wakes the actual Dot; a readable MCP endpoint alone does not establish automatic chat delivery.

No hosted relay is deployed or included in a release. No current game build contacts the owner's VPS.

## Implemented standalone direction (unreleased)

The native app no longer imports or creates its former hosted cloud client. Care, unlocks and progress commit to the device save; new actions do not accumulate a future hosted-sync queue. Old migration metadata is preserved without replaying or discarding it. The historical Worker/browser prototype remains source only.

Desktop widget mode uses the same live world, avatar, pending chat and save as the full game. It has a compact 480×640 canvas, optional always-on-top, care shortcuts, chat, follow camera, full-game expansion and tray hide/restore. It does not open a website or launch a second pet. Android AppWidget support is a separate, unfinished implementation.

The Linux actual-Dot visible-app bridge remains the existing transport. Adding widget mode does not establish a new transport for Windows, macOS or Android, or make the calibrated Linux bridge universally compatible.

## Android connection work (unreleased and incomplete)

The owner explicitly made independent Android actual-Dot connectivity the immediate priority. Desktop tests are not an Android completion gate.

The owner rejected email as the connection focus. The normal Connect screen now offers the on-device ChatGPT app bridge on Android; email is hidden behind an explicit development flag. No mail credential is needed for this path.

The native bridge pins the official ChatGPT Android package signer, opens its verified `/dots` link, and uses an explicitly enabled Android Accessibility service for a pending game request. The player reviews and taps Send in their actual Dot conversation. The service excludes password fields and other apps, leaves existing drafts untouched, and captures only a structured matching reply. Replies enter the existing native chat/bubbles and bounded, durable action queue. This requires no desktop helper, hosted Dot World service or owner VPS.

This remains experimental. The `/dots` route and publisher signature do not establish Dot availability or prove the selected account's Dot identity. A signed-in actual-Dot message, reply capture, real action completion and restart continuity are required before release. Native/synthetic tests do not satisfy those gates. See [Android implementation and evidence](ANDROID_DOT_CONNECTION.md). Background notifications, voice, continuous work observation and AppWidget remain separate unfinished work.

Sources:
- https://developers.openai.com/api/docs/guides/secure-mcp-tunnels
- https://learn.chatgpt.com/docs/dots/computers-and-apps
- https://learn.chatgpt.com/docs/dots/channels
