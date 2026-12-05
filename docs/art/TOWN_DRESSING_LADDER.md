# TOWN STREET DRESSING LADDERS - awnings, benches, produce, flower boxes

Written 5 Dec 2026 ~03:15 CT by the ART firing. Generator: `tools/art/dressgen.py` (boxes, cylinders, cones, spheres - no external assets, so no licence line).

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row (stables) was already done (`ac97b45b9`, pushed). Every tiered town building (26 `town_*_t1.glb`) already has t1-t3 meshes on `art`.
- `growth.gd _FEATURE_KEYS` still lists four dressing features with NO art on `art` and no mesh loaded anywhere in `scripts/`: `town_door_awnings`, `town_front_benches`, `town_produce_displays`, `town_window_flower_boxes` (lanterns and banners are done). Grep of all `.gd` for those names: only the key list. `town_chimney_smoke` is a particle effect, not a mesh - not done here.

## THE TWELVE (metres, Z-up, front = glTF +Z, wall plane at origin, wall behind)
| glb (assets/props/street/) | footprint x*y | height |
|---|---|---|
| door_awning_t1 / t2 / t3 | 1.76x1.00 / 2.20x1.38 / 3.02x1.95 | 2.50 / 2.74 / 2.94 |
| front_bench_t1 / t2 / t3 | 1.53x0.68 / 1.80x0.42 / 2.34x0.54 | 0.47 / 0.85 / 1.29 |
| produce_display_t1 / t2 / t3 | 1.74x1.10 / 2.19x0.77 / 3.48x0.94 | 0.64 / 1.34 / 2.21 |
| window_flower_box_t1 / t2 / t3 | 0.85x0.25 / 1.05x0.32 / 1.34x0.38 | 0.44 / 0.69 / 0.67 |

Origins: awning = door centre on the wall line at ground (posts stand on the ground); bench = seat centre, back to the wall; produce = stand centre at ground; flower box = centre of the box on the sill top (z=0 is the sill; brackets hang to -0.25). The wall is a fit body only and is NOT in the glbs.

## WEAR (the spec)
- AWNING t1 sacking sheet with nailed patches and ragged hem on two leaning grey stakes; t2 red/cream striped canvas on squared plank posts, valance, iron stays; t3 striped canvas with scalloped valance and gold fringe, turned iron posts on stone feet with gold finials, iron arms to the wall, hanging shop board.
- BENCH t1 one cracked plank on two field stones, a loose offcut on the ground; t2 plank seat on square legs with a back rail; t3 cut-stone ends, oak seat, balustraded back with gold finials, iron arm rests, brass plate.
- PRODUCE t1 two grey crates, cabbages, onions, turnips on a sacking mat; t2 trestle table, three crates (cabbage, apples, wheat), cloth skirt, onion basket; t3 three-tier slanted stand loaded with cabbage/apple/pumpkin/onion, striped canopy, balance scale, chalk board.
- FLOWER BOX t1 grey plank box, dry weeds, one yellow bloom, rope ties; t2 oak box with blue band, leaves and posies, iron brackets; t3 white painted box with gold rim and blue panel, dense mixed blooms, trailing ivy, scroll brackets.

## FIT PROOF
Each wall-mounted prop is rendered on a wall slab (door or window) standing on a ground disc: front, side, back (back = prop alone, wall hidden, since the wall would hide it), and a hero with the KayKit Knight for scale; plus the three tiers SIDE BY SIDE per kind. 52 PNGs in `renders/art/town/dressing/`. Looked at: all four side-by-side sheets. Worst cases: awning t1 (sparse, hem rags barely read at distance), bench t1 (low, small), flower box t1 (smallest, 0.85 m). All read as a ladder left to right.
## BLANK AND BORDER CHECK
Every PNG asserted opaque (>100 px, above a min fraction) with ZERO opaque border pixels; the run fails loudly otherwise (it did fail twice on the sheets while I tuned the camera). Meshes asserted on their base (floor within 0.12 m; flower box within 0.3 m for hanging brackets). Tier volume asserted to grow t1<t2<t3 for each kind. Ladder-sheet height gates: awning 0.175, bench 0.044, produce 0.061, flower box 0.039 smallest tier / sheet height.

## KNOWN WEAKNESS
Colours are flat (no kit textures). Bench t1 and flower box t1 are small at desk distance. Awning stripes are fixed red/cream; the game may recolour `R_red`/`R_cream`. Chimney smoke is not mesh art.

## WIRING (game build, not my lane)
`growth.gd` `_FEATURE_KEYS` town_door_awnings / town_front_benches / town_produce_displays / town_window_flower_boxes currently have no meshes loaded. Instance `assets/props/street/<kind>_t1/t2/t3.glb` by town tier on house/market fronts: glTF +Z faces the street; awning and bench origins sit on the wall line; flower box origin sits at sill height (add the sill z). Content may add a `see` key for each feature.
