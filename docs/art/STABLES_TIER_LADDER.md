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


## SIGNATURE PASS - HORSES (art lane, 30 Nov 2026, ~09:50 CST)
What Mr. E pays for is horses, so the stables now show them: t1 ONE horse tied at the rail under no roof; t2 THREE stalled + TWO tied out front at a rail and trough;
t3 THREE stalled + TWO in the cobbled yard. Horse = Quaternius Animals pack `assets/animals/Horse.glb` (CC0), baked static at rest pose (armature and actions dropped), feet on z=0, front = +Z.
Generator: `tools/art/stablestiergen.py` (`animal()`); the pack's stray `Icosphere` ball is skipped.
Measured (m, incl. yard/animals): t1 8.26x7.36x3.49, t2 9.95x11.55x9.13, t3 10.83x12.08x9.13 (plot 9.48x9.94 - t2/t3 yards run past the plot front; game build may nudge them back 1.5-2 m).
Checks: every render asserted non-blank, border==0, >6% of frame; side-by-side looked at (horses upright, facing front, visible at all three tiers - t2's first try hid them inside the walls, moved out front).
WIRING: none new - same town_stables_t1/t2/t3.glb names, re-exported in place.


## v3 - LOW ROOF + RENDERS RESTORED (art lane, 5 Dec 2026, ~00:50 CST)
- The stables_tiers renders had been lost from the tree in the old index-contamination restore; regenerated all 13 (blank/border/size gate: all pass, border=0, 10.9-21.1% opaque).
- Fixed the logged rough edge: t2/t3 roof pitch squashed to 0.55 (`roof_low()` in stablestiergen.py). Height 9.13 m -> 6.43 m; reads as a stable, not a barn. t1 unchanged (3.49 m).
- Measured (m): t1 8.26x7.36x3.49; t2 9.95x11.55x6.43; t3 10.83x12.08x6.43. Door markers unchanged (T1/T2 +Z 4.2, T3 +Z 6.9).
- Looked at: side-by-side (wear steps lean-to -> plaster and tile -> stone, arches, iron fence), t2 side. Horses present at all tiers.
- Game build: meshes overwritten in place at the same paths; no wiring change. specialgen.py town_stables.glb (Y-up) still untouched.
