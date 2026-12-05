# HOUSE SIGNATURE PASS (1 Dec 2026, ~02:50 CT, art lane)

Generator: tools/art/housegen.py (`add_signature`, `cyl`, `rbox`, `moved_px`, gate `signature`; `--nosig` reproduces the old meshes). Houses are 61 of the 66 buildings and were the only family with no signature. SIGNATURE = A HOUSE IS WHERE SOMEONE LIVES: wood for the hearth, water at the door, washing, a herb bed. Wear tracks tier by MATERIAL, COUNT and TIDINESS, not by finish.

- t1 (12 objects): four logs strewn on the ground and one lying across them, a bucket with an iron hoop by the door, a hurdle leaning on the wall on two stakes, a midden heap at the back. Nothing stacked.
- t2 (41): a stacked woodpile, three layers with end stakes; a bench and a lidded, hooped barrel at the door; a washing line on two posts with five cloths.
- t3 (49-51): stone-edged herb beds with soil and herb clumps; a woodstack racked OFF THE GROUND on stone feet under a plank roof; stone planters either side of the door; a hooped barrel on a stone plinth.

All four shapes (a, b, c, d), same glb names (town_house_<shape>_t1..t3.glb). All procedural, no pack assets, no licence concern. Materials are KIT_MAT_NAMES only (MI_WoodTrim, _Wear, Dirt, RockTrim, MetalOrnaments, Plaster, Vine), so `_dress()` textures them in game. In the bare Blender renders they show plain grey; that is expected.

Placement rule (carriageway): props sit on the east flank and the front-door line only. At most 0.6 m past the body AABB on the sides and back, at most 0.36 m in front. Door-relative items are clamped inside the body width and scaled for the narrow shape b. The roof, tiles, door markers and body footprint are untouched, so the livery, footprint, pivot and ladder gates are unchanged.

Gate `signature` (new): per tier, >= 3 sig_ objects, inside the margins above, and a with/without render moves >= 500 px through the front or side camera. RED ON EMPTY (no sig objects = -1). Moved px, front/side, t1/t2/t3: a 12660/17047, 15125/19224, 15955/17768; b 15445/21294, 17007/23313, 14695/18994; c 12193/16460, 11865/16893, 12601/16252; d 9997/11821, 12560/17043, 13988/15288.

Verdict GREEN on a, b, c, d, errors []. All shot frames and all three ladder frames per shape have opaque pixels and border alpha 0; the empty-frame red-proof goes red on each shape.

WORST CASE, LOOKED AT: shape b (5.5 m wide, 13 m tall). t3 planters, plinth and barrel crowd the narrow front, and the east-flank props sit small against the tower. They read, but tightly. Shape d t1 is a gable-front hut, and its props read from the front/east three-quarter.

Honest weak spots: the herb clumps and cloths read as pale blocks until textured; the t1 bucket is small; the washing line appears in front of the wall from the front camera because it stands on the east flank.

Wiring: none. Same glb names. Props are baked into the house meshes, so the game build should NOT add its own woodpile, barrel or washing-line dressing on the east flank of a house (town.gd garden/fence dressing stays on the plot edge; check that fence and prop spawns do not double up on the east side).
