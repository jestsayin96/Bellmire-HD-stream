# TOWN SURVEY - EVERY LADDER ON ONE SHEET

Written 5 Dec 2026 11:45 CT by the ART firing. Generator: `tools/art/townsurvey.py`. Output: `renders/art/town_survey/` (40 family sheets, 3 contact sheets `SURVEY_SHEET_1..3.png`, `_report.json`).

## WHY
Every ladder was proven in its own generator at its own scale on its own day. This renders the **shipped GLBs** (what the game loads, not the generator) for all 40 tiered families, three tiers left to right, one camera and one scale per family, the measured KayKit Knight at the left as the body.

## WHAT I CHECKED FOR FIRST
`WORK_PLAN` ART row says "next building tier ladder". Every `town_*_t1/t2/t3` building (31) and every street/vendor prop family (9) already has all three tiers on `art`; `wall` is the only exclusion (unit-box mesh the engine stretches per segment - a standalone render is a cube). So the open item was a whole-town read, not a 41st ladder.

## GATES (per family; all GREEN, 40/40)
BLANK opaque>0 - BORDER zero alpha on the 1-px frame - SUBJECT SEEN each tier hidden in turn must move >1500 px - HERO SEEN Knight hidden must move >150 px - GROWTH WARN if t2/t3 equal the tier below within 3% on all axes (0 warns). First draft went RED on border (ground slab reached the frame edge on the well sheet); fixed by shrinking the ground and widening the pad, not by loosening the gate.

## WHAT I SAW (worst case first)
1. **Houses a/b/c/d (61 plots - most of the town): t2 and t3 are flat grey in the shipped GLB.** `town_house_*_t2/t3.glb` carry no textures and every material is baseColor 0.8 grey (t1 carries real colours). The ladder docs say district colour is applied by `town.gd _dress()` over KIT_MAT_NAMES, so this is expected IF `_dress` runs on t2/t3 - the survey cannot see the engine. **Game build: confirm `_dress()` repaints t2 and t3, not just t1.** If it does not, 61 houses go from thatch to grey clay at level 5.
2. Weakest growth by silhouette: **bank t2->t3** (11.19 -> 11.29 m, 8.25 wide both), **markethall t1->t2** (8.06 m both), **bathhouse t2->t3**, **tower** (13.09 / 13.20 / 13.70 m - it climbs by material timber/rubble/ashlar, not height), gatetower 14.6 -> 15.1. All still read by eye (cladding, crenellations, ironwork) and are flagged, not failed.
3. Strongest reads: well, awning, bench, produce, lanterns, banners, carts, hall, docks, smithy, apothecary, mine, market.
4. Scale: the apothecary t3 and hall t3 dwarf the Knight (22.4 m hall) - correct; well t3 is lower than t2 - richness, not height.

WHAT THIS CANNOT SEE: the engine's `_dress`, wall stretch, terrain. It judges GLBs on a flat plane.

## TABLE (dims m per tier W x D x H; subject-moved px per tier; errors; border px)
| family | dims t1 / t2 / t3 | moved px | errors | border |
|---|---|---|---|---|
| apothecary | 3.9x3.0x2.4 / 5.0x4.9x4.5 / 8.5x5.9x6.6 | 25443 / 55706 / 113713 | - | 0 |
| bank | 8.2x10.0x8.1 / 8.2x9.9x11.2 / 8.2x10.4x11.3 | 49800 / 73050 / 77245 | - | 0 |
| barracks | 7.5x5.5x6.2 / 14.4x10.1x11.2 / 17.2x12.5x11.3 | 29997 / 71743 / 86015 | - | 0 |
| bathhouse | 7.1x9.6x6.4 / 8.2x9.7x8.1 / 8.3x9.7x11.2 | 33846 / 50436 / 55326 | - | 0 |
| bridge | 6.0x35.7x5.0 / 6.2x36.6x5.2 / 7.0x36.4x5.5 | 65489 / 82894 / 132548 | - | 0 |
| chapel | 9.7x10.3x7.1 / 10.0x17.8x13.0 / 10.0x19.6x19.3 | 19602 / 29890 / 50852 | - | 0 |
| docks | 3.6x7.6x2.5 / 8.6x11.6x3.7 / 12.5x18.8x7.2 | 11815 / 26647 / 85657 | - | 0 |
| farm | 15.3x12.5x2.2 / 16.2x12.7x4.8 / 17.3x12.7x5.6 | 12982 / 27332 / 34262 | - | 0 |
| gatespan | 16.0x2.3x5.6 / 16.0x2.1x7.8 / 16.0x2.3x9.6 | 25303 / 40431 / 53424 | - | 0 |
| gatetower | 5.8x5.6x11.9 / 5.9x5.9x14.6 / 6.1x6.1x15.1 | 40706 / 48730 / 51659 | - | 0 |
| granary | 8.2x6.1x6.3 / 8.2x9.7x9.0 / 8.2x9.7x12.1 | 30870 / 46793 / 66187 | - | 0 |
| guild | 6.3x9.6x6.4 / 8.4x10.1x11.2 / 8.4x10.4x11.2 | 30619 / 70313 / 74098 | - | 0 |
| hall | 7.2x7.1x5.5 / 10.2x11.0x11.3 / 13.8x15.7x22.4 | 8607 / 22305 / 48362 | - | 0 |
| house_a | 7.4x8.5x4.4 / 8.8x10.0x7.2 / 8.8x10.0x11.1 | 29960 / 44040 / 72196 | - | 0 |
| house_b | 5.8x7.7x4.7 / 6.0x7.9x9.2 / 6.1x7.9x13.1 | 20829 / 36509 / 55929 | - | 0 |
| house_c | 7.6x8.5x4.7 / 10.5x10.7x8.7 / 10.5x10.7x12.3 | 27447 / 53868 / 71351 | - | 0 |
| house_d | 7.0x10.9x4.7 / 8.8x12.2x8.1 / 8.8x12.2x11.1 | 27913 / 52739 / 74468 | - | 0 |
| inn | 7.6x7.1x6.3 / 13.4x12.0x11.2 / 15.3x14.2x11.2 | 34883 / 77712 / 88756 | - | 0 |
| mage_tower | 6.7x8.4x9.5 / 8.0x8.7x16.6 / 10.0x9.1x18.2 | 23486 / 36647 / 38607 | - | 0 |
| market | 4.2x3.0x2.3 / 6.7x3.8x2.4 / 10.5x6.6x3.0 | 5344 / 33653 / 66359 | - | 0 |
| markethall | 8.2x9.7x8.1 / 8.9x9.7x8.1 / 9.0x9.7x11.2 | 48075 / 51731 / 73610 | - | 0 |
| mine | 8.3x3.7x4.0 / 12.6x5.1x4.3 / 14.9x5.7x8.7 | 16718 / 26718 / 45414 | - | 0 |
| range | 12.6x20.2x1.5 / 12.5x20.4x2.8 / 13.3x20.4x5.3 | 9850 / 21890 / 48253 | - | 0 |
| sawmill | 8.2x11.7x6.3 / 9.6x12.3x8.0 / 9.6x13.7x8.0 | 52842 / 76595 / 91811 | - | 0 |
| smithy | 4.2x3.3x3.1 / 5.3x5.5x5.5 / 9.5x7.8x7.3 | 22629 / 56119 / 103791 | - | 0 |
| stables | 8.3x8.3x3.5 / 10.0x11.6x6.5 / 10.8x12.1x6.5 | 38543 / 77299 / 81492 | - | 0 |
| tower | 5.6x5.5x13.1 / 5.9x5.9x13.2 / 6.1x6.1x13.7 | 52544 / 53270 / 59072 | - | 0 |
| watermill | 8.0x6.2x3.9 / 8.2x9.7x8.0 / 8.2x9.7x12.1 | 18842 / 43665 / 70598 | - | 0 |
| well | 1.6x1.9x1.7 / 2.1x2.1x2.4 / 2.5x2.5x1.6 | 23456 / 43597 / 30342 | - | 0 |
| windmill | 5.4x5.3x4.5 / 5.5x5.2x11.7 / 5.7x5.4x17.1 | 8107 / 27044 / 35366 | - | 0 |
| workshop | 6.3x6.1x5.0 / 9.7x13.4x7.3 / 10.0x14.1x13.2 | 15188 / 39822 / 78771 | - | 0 |
| door_awning | 1.8x1.0x2.5 / 2.2x1.4x2.7 / 3.0x1.9x2.9 | 17376 / 26253 / 39908 | - | 0 |
| front_bench | 1.5x0.7x0.5 / 1.8x0.4x0.8 / 2.3x0.5x1.3 | 9932 / 14406 / 29975 | - | 0 |
| produce_display | 1.7x1.1x0.6 / 2.2x0.8x1.3 / 3.5x0.9x2.2 | 16167 / 30809 / 77034 | - | 0 |
| street_banner | 0.8x0.8x3.4 / 1.2x0.7x4.3 / 1.6x0.9x4.9 | 7309 / 12034 / 17896 | - | 0 |
| street_lantern | 0.9x1.0x2.6 / 0.6x1.2x3.2 / 0.9x1.9x3.7 | 8215 / 12752 / 18279 | - | 0 |
| window_flower_box | 0.8x0.2x0.4 / 1.1x0.3x0.7 / 1.3x0.4x0.7 | 5761 / 12714 / 18008 | - | 0 |
| vendor_barrel_cluster | 1.6x1.2x0.7 / 1.8x1.2x0.8 / 2.4x1.5x1.6 | 16788 / 23481 / 61004 | - | 0 |
| vendor_produce_stall | 1.6x0.8x1.9 / 2.2x1.2x2.0 / 2.5x1.5x2.6 | 24130 / 54475 / 73804 | - | 0 |
| vendor_stall_cart | 2.8x1.1x1.1 / 3.1x1.3x1.9 / 3.5x1.5x2.1 | 15416 / 32256 / 44414 | - | 0 |


## ADDENDUM 5 Dec 2026 12:50 CT - HOUSE t2/t3 "FLAT GREY" FLAG RESOLVED (NOT A DEFECT)
Checked the shipped GLBs directly (GLB JSON chunk, all 12 `town_house_{a,b,c,d}_t{1,2,3}.glb`): every material is named `MI_*` (t2: Brick, RockTrim, WoodTrim, WoodTrim_Wear, MetalOrnaments, Plaster, RoundTiles, UnevenBrick, WindowGlass; t3 adds Dirt, Vine). All names are in `town.gd` `KIT_MAT_NAMES`, and `_dress()` (town.gd ~1181) recurses over the whole mesh by material name, running on each tier's mesh (town.gd note ~254: "_dress runs on each tier"). So t2 and t3 are repainted with the kit's real materials in-engine; the grey is only the textureless GLB seen standalone. No game-build action needed. No art change made.
