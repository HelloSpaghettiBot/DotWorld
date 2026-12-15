# 0.4.1 verification

The owner authorized publishing four experimental builds and will physically test Android. No actual Android Dot conversation is claimed verified.

On December 14, 2026, sequential resource-capped checks passed on the local PC:

- 29 native game app-bridge integration checks on Linux/headless with an explicitly synthetic bridge: pending request persistence, matching reply, chat, game goal, duplicate rejection, cancellation, disconnect and default Connect without email.
- Existing regression checks: 139 gameplay/protocol, 21 desktop widget, 9 platform/persistence and 40 historical mail regression checks. The mail setup is hidden from the normal UI.
- Android API35 Google APIs x86-64 emulator: 15 native Java instrumentation checks with ChatGPT absent; 16 with the genuine ChatGPT app installed. Covered balanced/fenced JSON, quoted braces, partial/oversized/stale reply rejection, official publisher signature, protected accessibility service, consent, expiry and resolution of the genuine app's `/dots` link.
- The actual Godot Android game runtime passed the same 29 chat/action/save/cancel checks using an explicitly synthetic native bridge. The plugin initialized in Android. A separately launched ordinary game build stayed running without GDScript errors or fatal exceptions.
- All four original ChatGPT APK splits matched OpenAI's published production signing fingerprint. ChatGPT launched through the `/dots` link and exposed its splash screen to Android UI inspection. No account was signed in, no actual Dot composer/reply was observed and no message was sent. A splash screen is not proof of the conversation flow.

The emulator and its ADB server were stopped after checks; temporary QA APKs were removed. The owner's desktop game and saved home were not used. The later Copy pending game message fallback is included in the final release build; the Java/plugin build and source checks cover compilation, while physical interaction remains unverified.

All local work was sequential under CPUQuota=100%. Headless game checks used 2 GiB; Android export and emulator process groups used 4 GiB, with a 1536 MiB Gradle heap/one worker and a one-core/1536 MiB guest. No VPS was used.

Outstanding physical checks: enable/revoke Accessibility access, own-account Dot availability, empty/draft composer behavior, prepare/paste/send, complete reply capture, movement/interactions and receipts, restart continuity, account switching, lifecycle interruption and notifications. Windows/macOS actual-Dot connection remains unfinished; native Windows and macOS hardware were unavailable for this release.
