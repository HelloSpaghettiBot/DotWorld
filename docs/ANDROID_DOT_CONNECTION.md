# Android actual-Dot connection

The normal Android connection now runs inside Godot using HTTPS, OpenAI Secure MCP Tunnels and MCP Events. It does not open the ChatGPT app for routine messages and does not need a Linux computer or hosted Dot World server. Each player pairs their own existing Dot through their own private device tunnel. See [setup](LOCAL_DOT_CONNECTION.md).

## Actual verification, December 15, 2026

An API35 x86-64 Android emulator ran an isolated QA app using the real native game. The official ChatGPT app was absent, the owner's ChatGPT browser work tab was closed, and the Linux game/poller was stopped. The Android game delivered its message to the owner's pre-existing Dot. That Dot called `reply_to_player`, `set_goal` and `get_command_status`; the actual reply, requested goal and completed receipt were saved by Android. All three MCP response uploads returned HTTP 200. No replacement model or synthetic reply supplied this proof.

The Android automatic reconnect test uses a full force-stop/relaunch, removes its plaintext QA bootstrap before restart, and reloads the connection only through Android Keystore. It passed: the same Dot returned a second actual reply, action and completed receipt after relaunch. No physical phone testing is claimed.

## Implementation

- `native/scripts/dot_tunnel.gd`: bounded native outbound poll/response transport, request correlation, original command shard tokens, response deadlines and eleven local game tools. The same GDScript implementation serves all four platforms.
- `dot_events.gd`: persisted verified subscriptions, callback challenge, account binding, event outbox, bounded retries, delivery acknowledgements, cancellation and idempotent unsubscribe.
- `dot_webhook.gd`: Standard Webhooks signatures, brief signing-key overlap, HTTPS only, public DNS validation, pinned validated addresses, original TLS hostname, and no redirects.
- `dot_credentials.gd` and `DotWorldBridge.java`: Android Keystore AES-GCM, non-exportable encryption key and encrypted atomic no-backup storage. The private key is not in `home.json` or an APK asset. Forgetting the connection removes the encrypted material and alias.
- Existing game transcript, speech bubbles, action queue and completed/failed receipts handle actual replies and world actions. Offline gameplay stays local.

The old Android Accessibility handoff is hidden behind `DOTWORLD_LEGACY_HANDOFF=1`; it is not required by the normal connection. Email is not the connection path. The native plugin still restores immersive fullscreen on resume. No ChatGPT login tokens, cookies, passwords or unrelated app screens are read.

## Reproducible QA

Run `scripts/check-android-tunnel.py` under the agent resource slice, explicitly passing a private tunnel ID, key-file path and existing verified events-file path. It exports a distinct debuggable QA package, injects private configuration through adb stdin AFTER installation, tests real replies/actions and Keystore restart, then removes the QA package and stops its own emulator/adb server. No owner configuration is compiled into the APK.

Godot/Gradle builds and emulator tests run sequentially under the one-core aggregate slice with a 4 GiB memory cap. Gradle uses one worker, 1536 MiB heap and in-process Kotlin. The emulator has one guest core and 1536 MiB guest RAM. Owner applications are never CPU capped.

## Remaining boundaries

Physical Android testing is for the owner to perform. No Android home-screen widget, always-on background foreground service, notification channels, voice, multiplayer or cloud save sync is claimed. Account features and custom MCP permissions vary; this is a private setup beta, not a zero-setup public plugin. Windows/macOS share the native connection code but have not been executed on native hardware here.
