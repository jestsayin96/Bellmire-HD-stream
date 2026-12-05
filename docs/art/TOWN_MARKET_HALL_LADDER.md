# TOWN MARKET HALL LADDER - town_markethall_t1 / t2 / t3

4 Dec 2026, CT. Art lane. SV-136 / WORK_PLAN ART row: next building tier ladder (bank done, System 25; stables and guild done).
The market SQUARE has staged stalls (marketbuild.py, TOWN_MARKET_STAGES.md). The covered MARKET HALL had NO building. This is it.

Generator: `tools/art/markethallgen.py` (derived from bankgen: Z-up grid, MegaKit roofs/shell, front = Blender -Y = game +Z).
Output: `assets/buildings/town_markethall_t1.glb` (290K), `_t2.glb` (463K), `_t3.glb` (719K). Door markers `Door_MarketHall_T1/T2/T3` (front, y=-4.2).
Proofs: `renders/art/town/markethall_sig/` - front/side/back/hero (Knight for scale) per tier + `town_markethall_tiers_side_by_side.png`.

## WEAR (rule 2) / PLAINNESS (rule 1)
- t1 open shed: rough posts, drab patched old roof, plank floor, three trestles, sacks, crates, a chalk price board on two sticks, a cloth patch.
- t2 squared posts, brick knee walls at sides and back, brick floor, tile roof + chimney, five counters, three cloth awnings, a hanging scale, barrels, a wagon, a lantern.
- t3 brick arcade (piers + arches), plaster storey above (hall of the weights), tile roof, two chimneys, two scales, lanterns, dark-green banners, an IRON market bell on the gable front. No gold anywhere: a market is a roof and a counter.

## WHAT I CHECKED FOR FIRST
1. Existing assets: bank t1-t3, stables, guild, mage tower all have ladders; `*market_hall*` glb = none. Market stalls/stages exist only as square props.
2. Template: bankgen.py header/helpers reused unchanged (fit grid, tint, render asserts).
3. First run: side-by-side render failed BORDER (ground wider than frame) and the bell sat inside the roof; upper door was 3 m up with no stair. Fixed: wider frame 2000x800, ground sized to fit, bell moved to gable front, upper door replaced by a window.

## FIT PROOF
Footprint (m, x/depth/height): t1 8.25/9.68/8.01, t2 8.90/9.68/8.02, t3 9.00/9.68/11.15. Depth matches the 9.66 guild/bank plot; width is 8.2-9.0 vs plot 7.76 (the roof eave overhang, same as every MegaKit gable; t2/t3 are wider by the wagon at x=+3.9-4.8). If the plot is tight the game build can drop `Prop_Wagon` (node name) at t2/t3 to get back to ~8.25.
Rendered front/side/back/hero with the Knight beside it on every tier, ground as body. Looked at t1 side (worst case: roof reads as a wall of tile, open frame beneath - fine), t2 hero, t3 front/back, side-by-side.

## BLANK-AND-BORDER CHECK
Every PNG asserted: opaque > 100 px, 4-edge border = 0, frame fraction > 4%. All 17 passed (13 per-tier + side-by-side; t3 hero etc.).

## WIRING (game build)
Nothing is wired. growth.gd / town.gd should pick `assets/buildings/town_markethall_t{1,2,3}.glb` by tier for a market hall plot; no bellmire.json plot exists yet. Materials keep MegaKit names (town.gd _dress() swaps by name).
