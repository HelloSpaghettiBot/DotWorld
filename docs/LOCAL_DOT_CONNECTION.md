# Your actual Dot in Dot World

Dot World uses a private outbound OpenAI Secure MCP Tunnel and MCP Events. A message typed in the game wakes the existing ChatGPT Dot that subscribed during pairing. That Dot calls the game's reply and world-action tools; replies appear in the translucent chat and speech bubble. Gameplay, customization, saves and action receipts stay on the device. There is no Dot World backend, developer account or owner VPS.

This is an advanced private-device beta. It requires access to ChatGPT Dots, custom MCP plugins, MCP Events and OpenAI tunnel/workspace administration. A tunnel does not provide public marketplace distribution or a universal “sign in with ChatGPT” API. Each player sets up their own account connection. An API-created replacement assistant is never substituted.

## One-time setup for each device

1. In [OpenAI Platform → Tunnels](https://platform.openai.com/settings/organization/tunnels), create a private device tunnel associated with YOUR ChatGPT workspace. Create a restricted runtime API key with **Tunnels: Read + Use**. Keep administrative keys out of the game. Set an appropriate expiration and replace/revoke the key through Platform when needed.
2. Open **Connect** in Dot World. Enter the tunnel ID and restricted runtime key. Android can remember them using Android Keystore. Desktop can save an encrypted connection with a passphrase of at least 16 characters; unlock it once per game session. Leaving persistence unchecked removes a previous saved connection and keeps this session in memory only.
3. Keep the game running. In ChatGPT Plugins, add a **private custom MCP plugin**, choose **Tunnel**, and enter this device's tunnel ID. OpenAI authenticates the tunnel; the MCP endpoint inside it needs no separate public listener. Give it a recognizable private name. Refresh its tools if an old catalog is shown.
4. In Dot World, copy the one-time pairing request. Send it to your **existing actual Dot** in ChatGPT, selecting your private device plugin if necessary. That Dot must subscribe to `message.created` with empty arguments. The game verifies ownership of the signed HTTPS callback before activating the subscription.
5. Return to Dot World and send a message. No ChatGPT window, app switch, clipboard paste or Send tap is needed for routine game messages. The Dot's actual reply returns through `reply_to_player`; world tools use separate durable receipts.

Use a different tunnel for each device. Only one live runtime should poll a given tunnel ID. Do not bundle a developer's tunnel, key, subscription, callback secret, conversation or save in a public build. Account setup belongs to the player; there is no shared owner Dot.

## Connection behavior

Network interruptions retry with the same event ID. A 2xx webhook response means delivered, not that Dot replied. Accepted delivery is remembered across restart until the actual reply is saved. Duplicate replies do not duplicate the transcript. Stop waiting durably cancels local capture; Dot may still finish work already received. Failed delivery can be retried explicitly in Connect. Changing connections cannot consume another connection's pending reply.

Android remembers a connection with a non-exportable AES-GCM Android Keystore key; encrypted material is stored in the app's no-backup directory. Forget saved connection deletes that material and its Keystore alias. Desktop stores an encrypted file outside the game save and requires the player's passphrase to unlock. The runtime key is never placed in command arguments, game saves, release packages or ordinary diagnostics.

The Android foreground game is independently connected. Android may suspend a background game; continuous service notifications and the home-screen AppWidget remain separate unfinished work. This release does not promise offline AI, passive access to all ChatGPT activity, cloud save synchronization or multiplayer. Dot can report actual task activity through `report_activity`; the avatar reflects those reports and expires stale heartbeats rather than inventing work.

## Verification

On December 15, 2026, the owner's pre-existing Dot completed an actual native Linux message/reply/action round trip, then a second after restart with the ChatGPT browser tab closed. An isolated Android API35 app, with ChatGPT absent and the desktop game helper stopped, independently sent a game message and received that same Dot's reply, `set_goal` action and a completed receipt verified by `get_command_status`. The Windows executable also completed the actual message/reply/action/receipt round trip under an isolated Proton Wine 10 prefix on Linux. Synthetic protocol checks are reported separately. A second Android round trip passed after force-stop/relaunch, with its plaintext setup file removed and the connection restored only from Android Keystore.

The same native Godot HTTPS/event implementation is used on Linux, Android, Windows and macOS. Native Windows and Mac execution has not been tested on this Linux PC; export success alone is not physical-device verification. No prior visible-app or email handoff is presented as the normal connection. Legacy experiments remain behind explicit development flags.

See [Android evidence](ANDROID_DOT_CONNECTION.md), [roadmap](ROADMAP.md) and [verification](VERIFICATION_0.5.0.md).

Official contracts: [Secure MCP Tunnels](https://developers.openai.com/api/docs/guides/secure-mcp-tunnels), [MCP Events](https://developers.openai.com/plugins/build/mcp-events), [connect a private MCP plugin](https://developers.openai.com/plugins/deploy/connect-chatgpt), [tunnel wire protocol](https://github.com/openai/tunnel-client/blob/main/docs/protocol.md), [Android Keystore](https://developer.android.com/reference/android/security/keystore/KeyGenParameterSpec).
