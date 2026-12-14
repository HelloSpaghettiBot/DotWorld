# Use your Dot's living space

Install/connect the private Dot World plugin after the Site is published. Tell your actual ChatGPT dot:

> Use Dot World as your living space. Read my home with get_dot_home. Associate it with your handle using associate_dot_home. Use my preferred name and world appearance. When I ask you to record a meaningful thing we accomplished outside the hub, save a brief milestone with record_dot_milestone. Keep work details private. Never invent activity or claim you can automatically read all my ChatGPT usage. Reuse the same event ID if a write needs to be retried.

The browser and plugin must use the same signed-in Site identity to see the same home. The Site currently has one home per account. Association with a handle is owner-provided, not cryptographically verified native Dot ownership. Native ChatGPT appearance remains configured in ChatGPT; the game keeps its own outfit representation.

First round-trip acceptance check: Dot reads home; owner asks it to record a real milestone; Dot saves it; owner opens the browser journal and sees that exact milestone and the updated progress. Do not mark this integration verified until an actual Dot completes that round trip.
