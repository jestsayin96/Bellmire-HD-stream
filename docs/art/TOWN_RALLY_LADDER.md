# TOWN RALLY GROUNDS LADDER (new site: the muster field for the community boss rally, System 23)

Written 05 Dec 2026 14:40 CT by the ART firing. Generator: `tools/art/rallygen.py` (built from the rangegen framework). No external assets (boxes, cones, discs), so no licence line.

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row: "next building tier ladder". STALE: every `town_*` building (31) and street/vendor family (9) already has t1/t2/t3 (TOWN_SURVEY.md, addendum 2) and all 6 `sites` in `data/town/bellmire.json` (sawmill, mine, range, 3 farms) have meshes. Nothing tiered was missing.
- So I looked for a paid-for system a viewer cannot SEE. `rally.gd`, `training_ground.gd`, `retreat.gd`, `shadow_hall.gd` have no mesh, no glb and no town site (grep of scripts/ and bellmire.json). Rally is the one viewers trigger and the hub just got five rally state icons (H145, rally_lapsed), so the field it happens on is taken first. Retreat, Shadow Hall and Training Ground are still unmeshed (see DECISION).

## THE THREE (metres, Z-up, front = glTF +Z, gate on the front edge, dais and banners at the far end)
| key | footprint x*y | height | objects | glb |
|---|---|---|---|---|
| rally_t1 | 14.4 x 15.6 | 4.4 | 56 | assets/buildings/town_rally_t1.glb |
| rally_t2 | 15.1 x 16.3 | 5.0 | 235 | assets/buildings/town_rally_t2.glb |
| rally_t3 | 15.8 x 16.7 | 8.4 | 407 | assets/buildings/town_rally_t3.glb |
- WEAR: t1 trampled dirt, ONE leaning grey pole with a patched rag, a cold ring of stones, two stumps and a plank to sit on, a dented shield nailed to a post, a broken barrel, a cloth rope on leaning stakes. t2 plank path and dais with steps, three banners (red, blue, cream) on poles, a lit fire pit on a spit, a canvas pavilion with a table, benches, a shield rack, a horn on a post, a drum, fence and gate, sharpened palisade at the back and sides. t3 flagged stone court, kerbed stone walls and a gate arch with gold finials, stone stepped dais with a war-drum, three tall masts with large heraldic banners, four iron braziers on stone pillars, a bell on a timber frame, a tiled armoury (spears, shields), a trophy wall with a beast skull and horns.

## FIT PROOF
Ground plane as the body. Front, side and back per tier, a Knight hero at the gate, three tiers side by side and a top view, in `renders/art/town/rally/`. LOOKED AT: side-by-side (wear reads t1 bare dirt -> t2 timber and canvas -> t3 stone and tall banners) and t1 hero (the worst case: one pole, a ring, a rope; plain on purpose). Each mesh asserted to sit on z=0 (the assert caught the t3 armoury wall 0.10 m under ground; fixed before export).

## BLANK-AND-BORDER
All 20 renders (3 tiers x front/side/back/hero, plus side-by-side and top) asserted: opaque pixels > 100, at least 3% opaque (actual 12.9% to 23.1%), border opaque pixels = 0. All pass.

## KNOWN WEAKNESS
Subjects are small in frame at this field size (13-18% of the image, same as the range). t1 is deliberately almost nothing; at desk distance the pole and the cold ring are the whole read.

## WIRING THE GAME BUILD MUST DO
Not wired and no site yet. Needs a new site in `data/town/bellmire.json` (a ~16 x 17 m clearing) and tiers 1/5/9 (as range and farms) -> `res://assets/buildings/town_rally_t{1,2,3}.glb`; origin is the footprint centre on the ground, front = +Z. Natural hook: show the t-model always, and on `rally.active` raise the banners/fire (game build's call).

## DECISION (Mr. E, only if he wants it)
Retreat, Shadow Hall and Training Ground have the same gap (icons, no building). Say the word and the next art firing builds them in that order; otherwise they stay icon-only.
