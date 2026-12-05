# ROADSIDE VENDOR CARTS - THREE VARIANTS x THREE TIERS (art lane, 4 Dec 2026, ~14:50 CT)

Why: `data/lore_lines.json -> town_street_life.vendor_carts` (C-343) says the props "do not change by tier" and that tier 1 is patched and make-do, tier 3 licensed and prosperous (tiers keyed to town level 1/5/9). Before this run the game had ONE condition of each prop (`assets/props/Stall_Cart_Empty.gltf` etc). Now every roadside vendor spot has a wear ladder.

Generator: `tools/art/vendorcartgen.py` (procedural, no new pack, nothing to add to ASSET_SOURCES). Z-up, front = Blender -Y = glTF +Z, pivot footprint centre, ground z=0.
Files: `assets/props/vendor_carts/vendor_<variant>_t1..t3.glb` (9). Renders: `renders/art/town/vendor_carts/` (36 per-piece front/side/back/hero, 3 side-by-sides, 1 all-nine).

| variant (lore name per tier) | t1 | t2 | t3 |
|---|---|---|---|
| stall_cart: Hand Cart / Stall Cart / Trader's Cart | grey planks, one patch board, solid disc wheels, bare poles, one rope-hooped barrel and a sack | painted blue sides, spoked wheels, red/cream awning on poles, iron-hooped barrel, crates of apples and carrots | green panelled sides, gold rail, iron-shod 8-spoke wheels, leaf springs, lettered board, licence with seal nailed on, lantern, tilt with valance |
| barrel_cluster: Barrel Stand / Produce Barrels / Grocer's Row | two grey rope-hooped barrels, one crate, a leaning plank | plank pallet, five iron-hooped barrels, apples, carrot crate, scoop on a string | stone plinth and timber deck, six graded barrels with label tags, three iron hoops each, awning and lettered sign |
| produce_stall: Trestle Stall / (t2) / (t3) | trestle on a stone block under one leg, sack awning, patched board | painted red front, striped awning, three crates (apple/carrot/cabbage), bucket | panelled counter, gold trim, shingle roof, lettered signs, scales, stone slab base |

Measured (m, x width / y depth / z height):
stall_cart t1 2.83x1.10x1.09, t2 3.15x1.35x1.87, t3 3.50x1.52x2.12 (shafts included).
barrel_cluster t1 1.61x1.15x0.71, t2 1.76x1.20x0.76, t3 2.40x1.54x1.56.
produce_stall t1 1.60x0.85x1.92, t2 2.17x1.21x1.96, t3 see log (about 2.5x1.5x2.5).

## Fit proof
Each piece rendered front, side, back and with the Knight hero standing beside it (scale), then three tiers side by side per variant and all nine together. LOOKED at the stall_cart t3 front and hero, the produce_stall side-by-side and the all-nine sheet: upright, front toward camera, wear reads t1 grey/patched -> t3 painted/lettered/roofed.
Gates (asserted in the script, fail loudly): opaque>100 (blank), border==0, subject >3% of frame (hero 2%). All 40 renders passed. Pieces asserted on the ground (min z within -0.02..0.12).

## Rough edges
- Flat colours, no texture; wear is carried by colour, patching, paint, ironwork and lettering.
- Lettering and licence are blocks, not readable text (plainness).
- Barrels in all-nine read as bowls from above.
- Shafts make stall_cart t3 3.5 m long; spawn on the road edge.

## WIRING (game build, not mine)
growth.gd `_market_carts` should pick `assets/props/vendor_carts/vendor_<variant>_t<n>.glb` by town level (1-4 -> t1, 5-8 -> t2, 9+ -> t3) instead of the single tier-less prop. The Stall_Cart_Empty / Barrel / crate props stay for other dressing. Names/crier/plaque already live in lore (town_street_life.vendor_carts).
