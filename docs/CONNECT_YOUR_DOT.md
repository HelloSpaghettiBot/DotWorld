# Your actual Dot in the native home

The owner's actual Dot was set up through the signed-in ChatGPT desktop UI. A live request entered by the Linux game reached that Dot's conversation, and Dot wrote a matching response through its connected computer. The native client displayed it. No verified @handle was returned; the game does not invent one.

## Current text path

1. Enter a message in the translucent room/neighborhood chat and press Enter or Send.
2. The game saves a private request with a random 128-bit ID and starts `dot_bridge.py`.
3. The helper opens **Your dot** in the existing ChatGPT desktop app, checks its calibrated layout and composer, and enters the owner's message plus the explicit local reply instruction.
4. The actual Dot uses its authorized connected computer to write `dot-reply.json` with `source`, matching `request_id`, and its actual answer.
5. The game accepts only a nonempty matching response, saves it to chat history, displays a speech bubble above Dot, and optionally notifies the desktop. Long replies remain complete in chat; bubbles use an excerpt. The Bubble button replays the last saved reply.

The game renders natively throughout. Sending switches briefly to ChatGPT. There is no fabricated responder, separate API agent, streaming text, or embedded voice. **Call my Dot in ChatGPT** is a handoff to ChatGPT's call button; voice has not been independently tested.

## Requirements and practical limits

- Signed-in ChatGPT desktop app on the same Linux session, actual Dot already set up, connected-computer access available to it.
- Current calibration: ChatGPT content window 1920×1034, **Your dot** navigation and composer in the verified locations. `xdotool`, ImageMagick `import`, Python/Pillow, and XWayland are used. A changed layout or an existing draft causes a visible error where detected; visual checks are heuristic and are not a platform identity API.
- The response file is trusted as same-owner local filesystem communication. Its source field is a protocol tag, not cryptographic proof of a native Dot ID. Other programs running as the owner can write these files.
- A request survives app restart. **My Dot → Stop waiting here** abandons the local wait; it does not cancel Dot's task in ChatGPT. A late response for an abandoned or different request is ignored. One request can be pending at a time.
- No cookies, passwords, account tokens, or unrelated application data are copied. The bridge uses the visible app. Chat history is stored locally; use the data directory as private personal data.

The official [Dot channels](https://learn.chatgpt.com/docs/dots/channels) and [computer/app access](https://learn.chatgpt.com/docs/dots/computers-and-apps) document the actual ChatGPT surfaces. A first-class third-party Dot conversation/voice API has not been established in this project.

## Saves and outside activity

The native home is local. Sending a message authorizes the actual Dot to read that home for context if useful. The journal accepts explicit reports of real shared accomplishments; the first report per UTC day earns a local reward. It does not observe all ChatGPT usage or automatically verify work.

Earlier, authenticated Dot World MCP reads and a real milestone write succeeded against the private server. Those tools are no longer exposed in this chat, and Sites now returns “Sites project not found.” Native cloud authentication/synchronization is disabled in the UI. Do not call the local home a synchronized cloud home. Pending local events are retained for future migration; rejected events must remain visible and must not be silently discarded.

Native ChatGPT memory, permissions, and appearance remain controlled by ChatGPT. The game representation has its own outfit and home. A generic Responses/Realtime session is not a substitute for this actual Dot.

## Real in-game actions through local DotLink

The game also runs a private authenticated MCP endpoint on loopback. The actual Dot can read the private status file through its authorized connected computer, discover tools, observe the world and submit movement or interaction commands. Credentials remain local and are never included in chat or screenshots. A command is queued first; arrival/effect receipts establish completion. Stable event IDs make retries safe.

A live test from the installed Linux game passed: the actual Dot inspected the world, received a location restriction, used `interact(home)`, then submitted `move_to(0,10)` and waited for a completed arrival receipt. Its matching reply was accepted into native chat and shown in a following bubble. This verifies actual tool use through the desktop/connected-computer path, rather than only a synthetic test client. It does not establish a hosted subscription or unrestricted access to Dot's internal activity.

Other local tools include character observations, marker interaction, explicit goals, journal entries and completed-task reports. Work reports are labeled as reported and deduplicated; no automatic reward is inferred from every chat or token. Official [MCP Events](https://developers.openai.com/plugins/build/mcp-events) support Dots, but a hosted signed event transport remains to be implemented and verified after hosting is restored.
