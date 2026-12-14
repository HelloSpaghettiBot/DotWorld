# Android actual-Dot connection — in progress, not complete

Android is the immediate connection priority. Running a desktop helper, compiling a shared script or displaying a test reply does not satisfy this requirement. The game must send a new message on Android, receive a reply from that player's own actual Dot, show it in chat and above the avatar, apply an allowed game action through the real command rules, and preserve the conversation/action on restart. It must work without a Linux computer, developer account, hosted Dot World backend or owner VPS.

## Current implementation

The native APK now includes a direct mail channel. Gmail SMTP/IMAP run through verified TLS in Godot, with no Python/helper dependency. The mail worker runs separately from rendering. The connection screen takes the player's own Gmail address used for ChatGPT, their existing Dot email address and a mail app password entered locally. Only the address/profile is saved; the password stays in memory for the session. The exported Android manifest includes INTERNET permission.

OpenAI documents email as a channel to the same Dot when available, including the rule that requests must come from the owner's ChatGPT email address. That does not make email available to every account. Gmail app passwords also require eligible account settings. This initial provider implementation does not cover non-Gmail mailboxes or provide public OAuth onboarding.

A message is persisted before send, with a random request ID and account/Dot binding. The mail has only the configured Dot recipient. Retrieval uses read-only INBOX search and PEEK, preserving read flags. A reply must match the configured sender, exact reply-to request, Gmail receiver-side aligned DMARC result, bounded JSON request ID and source tag. This is channel evidence, not a native Dot-ID API. Replies are literal text in the existing chat and following bubble. Bounded move/interact/goal commands enter the existing durable queue; a queued action is never treated as a completed arrival.

The app polls while running and waiting. It backs off after errors and does not automatically resend an ambiguous SMTP delivery. Restart locks the mail account until the player re-enters their app password locally, then resumes waiting for the same request. Stop waiting and disconnect do not cancel a task already delivered to Dot.

## Acceptance gates

- [x] Native TLS/mail implementation available in Android source; networking permission enabled.
- [x] Android emulator: fragmented TLS SMTP/IMAP send/retrieve against clearly labelled synthetic protocol fixtures; authentication rejection, interrupted-send ambiguity and certificate rejection.
- [x] Android emulator: verified TLS and greetings from the actual Gmail SMTP/IMAP endpoints, without account credentials or sending mail.
- [x] Actual Android game chat/command/persistence checks: 40 checks passed in the Android emulator with explicitly synthetic replies. This is not a real Dot round trip.
- [ ] Real player-owned account authentication and real Dot email round trip on Android.
- [ ] Real allowed game action and continuity with that same Dot, followed by restart/recovery.
- [ ] Physical Android device verification, connection recovery under Android pause/process termination.
- [ ] Android notification delivery and home-screen AppWidget. Email polling in an open app is not a background-service implementation.

No configured player mail credential or verified Dot email address exists in the project. The real-account gates remain outstanding. Do not publish this as complete or ask for passwords in chat. The required credentials belong in the local app's masked connection form. No test fixture response is a real Dot response.

The December 14 run used Android API 35 x86-64 on the isolated `dotworld-qa` emulator. Both QA APKs used the real Godot Android runtime. The transport APK ran fragmented SMTP/IMAP, authentication rejection, interrupted-send ambiguity and certificate rejection, then real Gmail TLS/greeting probes without authentication. The full game APK ran all 40 MIME/isolation/chat/command/save/cancellation checks. It was exported with a temporary QA scene and separate package ID; the normal game scene and export presets were restored. Both QA packages and the owned emulator/ADB processes were removed/stopped. The owner's desktop game and saved home were not used.

The ordinary signed Android APK was also rebuilt locally at `outputs/native-android/DotWorld.apk` with the normal game scene and INTERNET permission. It is an unreleased development build, not an update to itch.io. Desktop regression checks passed: 40 mail checks, native TLS wire fixtures, 139 gameplay/protocol checks, 21 widget checks, 9 platform checks, 11 Python local-interface tests and the native DotLink movement/activity/restart integration. Windows/macOS actual-Dot mail round trips were not tested in this Android-focused pass.

## Local verification

`native/mail_checks.gd` exercises MIME/header validation, recipient/request isolation, command limits, chat integration, deterministic command IDs, saves and cancellation. `scripts/check-mail-transport.py` exercises the actual Godot TLS client against local synthetic protocol fixtures. `scripts/check-android-mail.py` builds isolated QA APKs and runs those wire checks and game integration on Android, plus credential-free Gmail TLS probes. QA APKs use separate package IDs, are removed after checks, and are not public releases.

Run Android checks sequentially under the agreed one-core, 4 GiB aggregate cap. Desktop checks use 2 GiB. The scripts use the existing private signing configuration without printing or bundling it. Android tools and emulator data stay on the allowed SURFACE_DATA drive. The owner's desktop game stays closed.

Sources: [OpenAI Dot channels](https://learn.chatgpt.com/docs/dots/channels), [Gmail IMAP/SMTP](https://developers.google.com/workspace/gmail/imap/imap-smtp), [Google app passwords](https://support.google.com/accounts/answer/185833), [Godot TLS](https://docs.godotengine.org/en/stable/classes/class_streampeertls.html). Gmail's authentication headers are interpreted within the receiving-provider trust boundary described in [RFC 8601](https://datatracker.ietf.org/doc/html/rfc8601).
