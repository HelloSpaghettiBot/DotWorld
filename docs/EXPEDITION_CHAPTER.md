# Homegrove: the first expedition chapter

This chapter adds authored activities to the existing continuous landscape. It does not add multiplayer or a replacement Dot. Open **Trails & requests** at home or outside for a graphical trail atlas, current position, landmark pins and neighbor objectives. Selecting a pin walks along a road-preferring route; movement keys interrupt. A pin alone grants no discovery or reward: approach a landmark and use its sign.

Six permanent stops: Pippa’s Wild Orchard, Westwind Cottages, Riverbend Camp, Northwatch Lodge, the Four Lanterns and Sunset Lookout. Their stable IDs, inspections, quest stages and lantern progress persist in the local home save. Existing saves gain a chapter field without replacing appearance, inventory, conversation or achievements. New dirt trails use the existing licensed terrain art; foliage stays clear of entrances and authored routes.

- **Pippa:** accept at her cottage, collect the two visible seed parcels at the orchard and Westwind, then return. Reward: orchard planter.
- **Mallow:** accept, collect the packed picnic at Homegrove market, deliver it to the Riverbend table, then return. Reward: picnic keepsake. The delivered picnic appears on the table.
- **Nori:** accept, inspect Westwind, Riverbend and Northwatch, then return. Prior inspections count. Reward: trail atlas; camp rest and the Four Lanterns puzzle open.

Each completed neighbor request grants 20 XP, 12 petals, three bond and its one-time badge (10 additional petals). Hand-ins require being near the actual NPC. Completed requests cannot restart or pay again. Inspections, collecting parcels and delivery grant no repeatable XP. Camp rest restores energy after Nori’s request and grants no care XP/currency.

The outdoor puzzle uses four colored lantern pedestals. Read the day-cycle clue, approach and light each lantern. Correct progress changes the glowing orbs; a wrong choice extinguishes the sequence. Completion grants a Grove lantern for the room, three crystals, 30 XP, 18 petals and its one-time badge. Completed puzzles cannot grant the treasure twice. Earned keepsakes appear in Dress up with place/put-away controls; they cannot be bought for zero petals.

The actual Dot can inspect `trail_chapter` in `get_world_state`, use `neighbor_request` with `accept` or `claim`, and `interact` with the actual marker IDs. Commands walk first, validate physical proximity and use durable receipts. This enables the same game rules for connected Dot commands; it does not establish a new platform API or global task subscription.

Scope remaining: these are three first requests and one original outdoor sequence puzzle. Neighbor schedules/affinity, larger quest chapters, combat regions, house expansions, persistent resource regeneration and online visitors remain unfinished.
