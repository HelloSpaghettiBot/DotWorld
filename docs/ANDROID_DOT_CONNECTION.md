# Android actual-Dot connection — development, incomplete

The requirement is an Android game message → that player's actual ChatGPT Dot → in-game reply and allowed game action, with continuity after restart. It must work without a Linux computer, developer account, hosted Dot World backend or owner VPS. A generic model response and synthetic tests do not meet that gate.

## Current direction

The owner explicitly rejected email as the connection focus. The normal Connect screen now targets the official ChatGPT Android app. Earlier email code remains isolated behind `DOTWORLD_EXPERIMENTAL_MAIL=1` for regression access; no account has been configured and no default email setup is shown.

The native Java Godot plugin opens `https://chatgpt.com/dots` explicitly in `com.openai.chatgpt`. This route is declared by the genuine Android app. Before opening or reading it, the bridge checks the installed package signer against OpenAI's published production SHA-256 fingerprint. This verifies the app publisher, not which account or Dot is signed in.

The player signs in and sets up their own Dot in ChatGPT. After a prominent local consent dialog, Android requires the player to enable the protected Accessibility service. It is restricted to the ChatGPT package and an active, user-started game request. It excludes password fields and does not capture screenshots, other apps or account tokens. Consent can be withdrawn in the game and the service disabled in Android Settings.

Sending saves a random request ID and game message first. The bridge opens the Dot link, looks for one supported English multiline message composer and prepares the request only if that composer is empty. It never taps Send. The player must review that this is their actual Dot conversation and send there. Unsupported layouts, login screens, existing drafts and ambiguous composers must not be guessed or overwritten. If the layout prevents preparation, Connect → Copy pending game message explicitly copies the request for the player to paste and send in their Dot. This also resumes reply capture after a draft-related block. A `/dots` link by itself does not prove the account has Dot available.

The reply instruction requests structured text with the matching ID, actual answer and optional bounded move/interact/goal actions. The outgoing prompt contains no complete matching response example, so it cannot be accepted as its own reply. Complete matching reply text must remain stable before capture. A source tag is a protocol field, not cryptographic proof of Dot identity. Real signed-in UI verification is still required.

Returning to the game displays the matching reply in the existing translucent chat and following bubble. Commands use deterministic IDs and the existing durable effect/arrival rules. A reply is saved before the native handoff is acknowledged. One request can be pending; process restart never automatically resends it. Pending handoffs expire after 15 minutes. Stop waiting abandons local capture, not a task already sent in ChatGPT. Background notifications, streaming activity, voice and AppWidget integration are separate unfinished work.

## Build and verification

`android-bridge/` contains the Java plugin, protected service, manifest and native instrumentation checks. `native/scripts/dot_android.gd` wraps the plugin; `dot_app_protocol.gd` validates the bounded game protocol. `native/android_bridge_checks.gd` exercises game chat/action/save/cancellation with an explicitly synthetic native fixture.

`scripts/prepare-android-bridge.py` compiles the AAR against the official Godot library, installs the matching Gradle template if needed and sets one worker, a 1536 MiB heap and in-process Kotlin. Generated engine files and binaries are ignored. `scripts/export-android.py` builds the signed development APK using the private local signing configuration.

`scripts/check-android-app-bridge.py` uses a separate API35 Google APIs emulator with ARM translation to install original ChatGPT splits after checking every split's production signature. It checks native parsing, permission declarations, expiry and real package/link resolution, then opens the game and genuine ChatGPT app. It does not log in or send messages. Its parser fixtures are not a real Dot round trip.

All local work stays sequential under the one-core limit. Android emulation has a 4 GiB aggregate cap, one guest core and 1536 MiB guest RAM. No owner game save or VPS is used. The desktop game stays closed.

## Release gates

- Signed development APK includes the native plugin and restricted service.
- Native Android and game integration checks pass; actual ChatGPT UI opens normally.
- **Outstanding:** player-owned signed-in Dot message, captured reply, real command completion and restart continuity.
- **Outstanding:** physical Android device, supported composer selectors/locales, permission revocation and process termination checks.
- Windows/macOS actual-Dot transport and Android AppWidget remain unfinished. The owner authorized publishing 0.4.1 for their own physical Android test. Keep the connection labelled experimental; publishing a test build does not satisfy the actual-Dot gates.

Official references: [Dot channels](https://learn.chatgpt.com/docs/dots/channels), [OpenAI Android signing association](https://chatgpt.com/.well-known/assetlinks.json), [Godot Android plugins](https://docs.godotengine.org/en/stable/tutorials/platform/android/android_plugin.html), [Android accessibility services](https://developer.android.com/guide/topics/ui/accessibility/service).
