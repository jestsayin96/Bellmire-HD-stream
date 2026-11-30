# STABLES TIER LADDER v2 (art lane, 30 Nov 2026 CST) - REBUILT ON THE Z-UP GRID

Replaces v1 (5491f74c) which assumed Y-up and rendered as a heap. Generator: `tools/art/stablestiergen.py` (template: guildtiergen.py v2).
Files: `assets/buildings/town_stables_t1.glb` (214 KB), `_t2` (584 KB), `_t3` (1.33 MB). Renders: `renders/art/town/stables_tiers/` (13 PNGs: front/side/back/hero x3 + side-by-side).

| tier | read | build |
|---|---|---|
| t1 The Tie Rail | make-do | plaster back wall only, plain wood lean roof over the rear half on posts, hay, tie rail, trough, bucket. Horses stand in the open |
| t2 The Stable | sound | plaster walls three sides + front, tiled roof, four stalls with dividers and hay, open front bay, fenced rail, trough |
| t3 The Stable Yard | proud | cut stone, two arched doors + arched windows, cobbled yard apron, iron fences, two chimneys, anvil and forge (the farrier) at the corner |

Measured (m): t1 8.26 x 7.36 x 3.49; t2 9.95 x 10.33 x 9.13; t3 10.83 x 12.08 x 9.13. Plot 9.48 x 9.94.
Door markers Door_Stables_T1/T2 at glTF +Z 4.2; T3 at +Z 6.9 (door sits behind the yard). Front = +Z. Pivot footprint centre, ground z=0.

## Gates
Blank, border, too-small (>6%; side-by-side >4%) all pass on all 13 renders. I LOOKED at side-by-side, t2 front, t3 hero.

## Known rough edges
- t2/t3 use Roof_RoundTiles_8x8, a STEEP 9 m roof - reads as a barn, taller than a stable wants. A lower roof (Roof_Wooden pitch) is a follow-up.
- t2 is 10.3 deep (plot 9.94) because the front lintel/posts sit past the wall line; t3 is 12.1 deep (yard + fence). Game build may scale or accept.
- t3 door marker is at the fence line (z 6.9), not the building door; if town.gd wants the building door, say so.
- Flat KIT-name tints (textures not on disk); names kept for _dress().
- STILL ON THE OLD Y-UP GRID: specialgen.py meshes (town_stables/guild/bathhouse/mage_tower.glb). Next: bathhouse and mage_tower.
