# THE FARM - THREE TIERS, AUTHORED AND PROVEN
4 Dec 2026, 16:3x-16:5x CT. ART lane. Generator: `tools/art/farmgen.py` (primitives only, no external assets, no licence line needed).

## WHAT I CHECKED FOR FIRST
- WORK_PLAN's ART row said "Icons-27: bank/market_hall/stables/guild tiers". STALE: town_bank, town_stables, town_guild, town_market (t1-t4) all already have t1-t3 meshes and icons, as do all 22 tiered town buildings.
- Read `data/town/bellmire.json`: 3 of the 6 `sites` are `"farm"` (site_004/005/006) and one is `"range"`. `assets/buildings/` has NO farm mesh (only FarmCrate props). A farm is the most-repeated unbuilt site, so it was taken.
- Still unbuilt, flagged: `range` (site_003) and a `market_hall` special (b014, level 5) - town_market t1-t4 may cover it; game build to say.

## THE THREE (metres, Z-up, front = glTF +Z, gate on the front edge, barn/lean-to on +X, field on -X)
| key | footprint x*y | height | objects | glb |
|---|---|---|---|---|
| farm_t1 | 15.3 x 12.5 | 2.2 | 109 | assets/buildings/town_farm_t1.glb |
| farm_t2 | 16.2 x 12.7 | 4.8 | 297 | assets/buildings/town_farm_t2.glb |
| farm_t3 | 17.3 x 12.7 | 5.6 | 640 | assets/buildings/town_farm_t3.glb |
- WEAR: t1 grey leaning posts, missing rails, gaps, bare dry rows with stones left in the field, gate = a hurdle dragged aside, open lean-to with a patched roof, ragged scarecrow. t2 sound fence and gate, full green rows, plank barn with red doors and shingles, haystack, trough, cart, hatted scarecrow. t3 dressed stone wall and capped piers with iron gate, dense wheat and cabbage rows, whitewashed stone-footed barn with tile roof, loft door, hoist and lettered board, granary on staddle stones, iron-shod cart, tithe board with a seal, stook of sheaves.

## FIT PROOF
Ground plane as the body; renders front / side / back per tier, a Knight hero for scale at the gate, three tiers side by side, and a top view, in `renders/art/town/farm/`. Looked at: side-by-side, t1 front, t1 side, t2 hero, t3 front, t3 back. Wear reads left to right. Every PNG asserted non-blank with zero opaque border pixels. Each mesh asserted to sit on z=0.
Found and fixed on the way: leaning posts and the t1 hurdle dipped to z=-0.30 below the ground (assert caught it); first camera clipped the border.

## KNOWN WEAKNESS
Side-by-side sheet is wide so each farm is small in frame (9% opaque). Legible, not pretty. Parts are boxes and cones: plain on purpose.

## WIRING THE GAME BUILD MUST DO
Site `"farm"` at levels tiering 1/5/9 (as the vendor carts) -> `res://assets/buildings/town_farm_t{1,2,3}.glb`. Origin is the footprint centre on the ground, front = +Z.
