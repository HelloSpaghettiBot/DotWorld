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

A native mail-channel implementation now uses the same Godot TLS, SMTP, IMAP, MIME and request/command code on Android and desktop. It runs on the player's own device and talks directly to the player's mail provider. It has no Linux helper, developer relay, hosted game backend or owner account. Android's export now requests INTERNET permission.

The first provider implementation is Gmail: verified implicit TLS to smtp.gmail.com:465 and imap.gmail.com:993, session-only app password, one configured Dot recipient, read-only inbox search and PEEK retrieval. Mailbox access is powerful even though the app requests only matching game replies; this is an experimental setup, not a completed public OAuth onboarding flow. The player must have their actual Dot's Email channel enabled, and the sending address must be the one used for ChatGPT. Email availability and Gmail app-password eligibility are account prerequisites. This is not a universal connection for every ChatGPT account.

Replies require the configured sender, exact In-Reply-To ID, Gmail's receiver-side DMARC pass/alignment and matching bounded JSON payload. A mailbox authentication result is channel evidence, not a cryptographically verified native Dot ID. Only movement, marker interaction and goal-setting commands are accepted, with durable deterministic IDs and the existing local effect/arrival receipts. Nothing from an email executes as code. The connection screen saves addresses but not the app password; a restart requires entering it locally again and resumes waiting without automatically resending.

Email is asynchronous. It does not provide streamed voice, continuously observed task activity or Android background/AppWidget delivery. Public downloads remain labelled incomplete until a real Android game message → own actual Dot → in-game reply and command effect is verified. Synthetic protocol fixtures and TLS/greeting probes are explicitly insufficient for that gate.

The repository does not contain a configured player mail credential or verified Dot mail address. A live authenticated mail round trip is still outstanding; do not call this work done.

Sources:
- https://developers.openai.com/api/docs/guides/secure-mcp-tunnels
- https://learn.chatgpt.com/docs/dots/computers-and-apps
- https://learn.chatgpt.com/docs/dots/channels
