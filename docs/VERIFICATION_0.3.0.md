# Linux 0.3.0 verification — December 14, 2026

Local builds/checks ran sequentially with CPUQuota=100%. Rule tests used 1 GiB memory; native integration/export/captures used 2 GiB with 512 MiB swap. Website checks remain on the VPS under its separate 768 MiB/128 MiB limits.

- 139 native gameplay/protocol/rule checks pass, including physical chapter gates, immutable failures, single-use parcels/delivery/hand-ins, hints, resets, three solvable boards, persistent rewards and no repeated payout.
- 127 real-engine chapter checks pass. The runner builds detailed chunks, walks to all six landmark signs and the quest props, accepts/completes all three requests, solves the grove lanterns, places earned decorations, walks all three Prism courts, claims the treasure, checks menu backdrop retention, saves and returns through the portal. Movement is accelerated only in this QA runner; game rules and actual arrival checks run normally.
- 11 Python DotLink authorization/validation/idempotency tests pass, including the neighbor request tool.
- The existing real-engine DotLink integration passes: home/wardrobe/movement, blocked destinations, gathering/retries, restart/receipts and priority activity updates during a longer route.
- A separate Prism DotLink integration passes active-realm/marker discovery, locked bridge rejection, real walking and switch use, one-time court reward, duplicate retry, restart/position restoration and return home. These are protocol tests; no fake actual-Dot replies are generated.
- The installed Linux release visibly shows the luls boot image; its native startup screenshot was inspected.
- Source smoke and packaged release smoke pass. The release loads the new art, saves and opens menus. Rendered release screenshots report 30 FPS with 49 streamed Homegrove chunks on this PC; this is a sample, not a benchmark across hardware.
- Selected KayKit files match the retained provenance hashes. The free 1.1 edition's original CC0 license is included in source and release notices.

Public screenshots use isolated QA saves, including progress earned by the engine playthrough. Owner conversations, saves, credentials and command keys are excluded from the release. No multiplayer, native cloud synchronization, Android/widget, completed action/tabletop campaigns or account-wide automatic activity subscription is claimed.
