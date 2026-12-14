# Outdoor art and world direction

Owner direction, December 13, 2026: the primitive courtyard and small island gathering maps were rejected. The outside must feel like a continuous MMO landscape, with RuneScape/WoW as references for exploration, scale and camera movement. Companion care and identity remain the center; JRPG is one portal destination.

## Implemented first landscape

The native outdoor renderer now uses artist-authored textured 3D models from Quaternius's free Standard editions: [Medieval Village](https://quaternius.itch.io/medieval-village-megakit), [Stylized Nature](https://quaternius.itch.io/stylized-nature-megakit) and [Fantasy Props](https://quaternius.itch.io/fantasy-props-megakit). The included licenses are CC0. Ground and water maps come from [Voxel Core Lab's Watercolor Terrain Textures](https://voxelcorelab.itch.io/watercolor-terrain-textures), also CC0. Source URLs, archive hashes and included license files are retained. Paid Pro/Source content was not downloaded.

- Playable coordinates span −512 to +512 meters on both axes: roughly 1 km². This is one first region, not a finished RuneScape/WoW-sized game.
- Continuous distant terrain, seeded hills and mountains, dirt roads, a river and three bridges. Fine terrain/foliage streams in 32-meter chunks around Dot; the far landscape stays visible.
- Modular textured cottages, market furniture, workbench, benches, wardrobe cabinet, well, flowers, lanterns and seven portal arches. Three additional settlements are placed farther from the starter village.
- Perspective player-follow camera, right-drag orbit, wheel zoom, WASD/arrows, Shift running, Space jumping and E interaction. Camera rays avoid cottage walls and tree trunks.
- The meadow and moon gathering views use this landscape rather than their old primitive boards. Visible trail plants provide gathering interactions through the existing cost/reward/discovery rules.
- Three NPC neighbors are explicitly labeled NPCs. Dot's chosen appearance remains shared with the room and character creator.

Navigation blocks cottage footprints, the well, benches, tree trunks and river crossings away from bridges. Movement and tool commands have the same navigation rules. The first start after the renderer upgrade opens outside; existing care, appearance, inventory, challenge state and achievements are preserved.

## Next visual acceptance gates

1. Add authored road branches and distinct settlement identities; give distant places real quest/interaction loops.
2. Further upgrade Dot/NPC outfit and animation art. Dot is now footless, bounces on movement, and uses props/hands/body poses for real activity reports; its character geometry remains procedural.
3. Introduce clearly different meadow, moon, coast and mountain biomes with persistent discoveries, encounter placement and versioned generation. The current moon destination shares terrain; it does not yet have a completed unique biome.
4. Replace menu-based starter battles/puzzles/cooking with complete visual scenes and object-use animations.
5. Add house interiors, placement tools, NPC schedules, weather and time transitions. Protect frame time, save stability and readable silhouettes.
6. Add authenticated live players only after authoritative saves, interaction permission and reconnect are verified.

Do not describe the current large terrain as a completed MMO or the old primitive art as accepted final art. Keep screenshot review and actual play checks ahead of expanding interface menus.

The cottage bedroom now uses Quaternius walls, floor modules, bed, desk, wardrobe, shelving, lanterns and props, matching the outdoor art. It replaces the old baked Questopia interior in the current runtime. The camera orbits with right/middle drag and hides the near cutaway walls. Panels retain whichever scene the owner opened them from.

## Separate portal universes — December 14

The owner clarified that portal worlds can use their own art direction independently of the hub HUD. Prism Isles now uses selected models from [KayKit Dungeon Pack Free 1.1](https://kaylousberg.itch.io/kaykit-dungeon-pack): carved stone platforms, columns, arches, banners and a gold chest, lit in blue/violet above a void. This deliberately differs from Homegrove’s textured cottage landscape. The archive is CC0; the selected model/texture hashes and archive digest are in `native/assets/kaykit/PROVENANCE.json`, with the original license retained. No paid EXTRA or SOURCE models were used.

The boot image uses the existing luls wordmark treatment: cream lettering, gold period and dark background. It replaces the engine splash; the included engine license remains.
