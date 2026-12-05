# GUILD TIER LADDER (art lane, 30 Nov 2026, ~02:30 CST)

Files: `assets/buildings/town_guild_t1.glb` (586 KB), `_t2.glb` (1.07 MB), `_t3.glb` (1.69 MB).
Generator: `tools/art/guildtiergen.py`. Renders: `renders/art/town/guild_tiers/` (13 PNGs: front/side/back/hero x3 + side-by-side).

| tier | read | build |
|---|---|---|
| t1 | make-do | ONE storey, plaster + wood frame, plain wood-plank roof, notice board and crate by the door |
| t2 | sound | stone ground floor, plaster upper, tiled roof, glazed windows (same as shipped town_guild.glb) |
| t3 | proud | stone both storeys, balcony over the door, two chimneys, iron gates, banner poles |

Measured (body+roof, m): t1 6.26 x 9.56 x 6.31; t2 8.25 x 9.68 x 11.15; t3 8.25 x 9.93 x 11.15. Plot 7.76 x 9.66.
Door marker `Door_Guild_T1/T2/T3` at glTF +Z 4.2 (front = +Z). One pivot: footprint centre, ground z=0.

## DEFECT FOUND IN EARLIER ART (stables ladder 5491f74c, specialgen 90df672e)
Both assume "Y is up after FBX import". In Blender 5.2 the MegaKit imports Z-UP (walls 2 m wide, 3.12 m tall, outer face -Y).
The first guild render built on that template was a scattered heap and STILL PASSED the blank/border gate.
guildtiergen.py v2 is the corrected pattern: Z-up, 2 m wall grid, game front (+Z) = Blender -Y, and
a TOO-SMALL gate (>6% of frame) added to the render check. THE STABLES T1-T3, STABLES/GUILD/BATHHOUSE/MAGE_TOWER
SPECIAL MESHES (and likely the shield ladder is unaffected - it is gear, not kit) NEED REBUILDING ON THIS GRID.
Next art run: port stables, then bathhouse and mage_tower, using guildtiergen.py as the template.

## Known rough edges
- t1 roof gables are open (no Roof_Front piece for the wooden roof); reads as make-do but a closed gable is better.
- t2/t3 roof is 8.25 m wide vs plot 7.76 m (kit roof overhang; same as the shipped guild).
- FBX textures are not on disk; materials are flat-tinted by KIT name (names kept, town.gd _dress() swaps by name).
