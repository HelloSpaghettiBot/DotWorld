Dot World 0.5.0 adds a native private connection to your existing ChatGPT Dot.

After one-time private device pairing, game messages wake the same Dot through MCP Events. Its actual replies, speech bubbles and allowed world actions return inside Dot World. Android works independently of a PC and does not need ChatGPT installed for routine game messages. There is no Dot World backend, shared developer account, email connector or owner VPS.

Each player uses their own eligible OpenAI/ChatGPT account, private tunnel and restricted runtime key. This is an advanced private-device beta, requiring custom MCP and tunnel access. It is not a zero-setup public marketplace connection. [Setup instructions](https://github.com/HelloSpaghettiBot/DotWorld/blob/codex/dot-world-activity/docs/LOCAL_DOT_CONNECTION.md).

Android can remember the connection through Android Keystore. Desktop can save an encrypted file and unlock it once per session with a player passphrase. Delivery acknowledgements, pending messages, same-ID retries, cancellation and command receipts survive normal restarts. Duplicate replies do not duplicate chat. The old visible ChatGPT app handoff is hidden behind a development flag.

Actual existing-Dot reply/action receipts passed on Linux with ChatGPT closed and on independent Android API35 with ChatGPT absent. Android also passed a second actual reply/action/receipt round trip after force-stop/relaunch using Android Keystore. The Windows executable also passed a real connection round trip under Proton on Linux. Windows/macOS use the same native connection code; native hardware execution remains unverified. Windows is unsigned; macOS is ad-hoc signed and not Apple notarized. Physical Android testing remains for the owner.

All four packages retain local gameplay, the luls splash, customizable bouncing Dot, home, Homegrove, minigames and Prism Isles. Android retains fullscreen, safe-area controls and saved control preferences. Multiplayer, cloud saves, voice, an Android AppWidget and continuous background notifications remain unfinished.
