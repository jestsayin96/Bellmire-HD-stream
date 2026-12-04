# HUB BUILDING ICONS - 11 TYPES, ONE PER TIER (64x64)

Filed 1 Dec 2026, ~19:00 CT. Art lane, branch `art`. Answers the ART row "HUB UI ASSETS" in WORK_PLAN.

## What it is
`tools/art/buildingicons.py` renders the real shipped `assets/buildings/town_<type>_t<k>.glb`, dressed the way
town.gd `_dress()` does (kit texture swapped in by material NAME), three-quarter view on a small earth footing,
front toward camera, transparent ground. Rendered 256px, alpha-weighted 4x4 box-downsampled to 64px.

    assets/icons/buildings/<type>_t<tier>.png   64x64 (35 files)
    assets/icons/buildings/<type>.png           64x64, = tier 1 (default)
    web/icons/buildings/...                     same PNGs for the hub (PNG, not webp - Blender cannot write webp)
    renders/art/building_icons/<type>_t<k>_256.png   256px masters
    renders/art/building_icons/_sheet_all.png   contact sheet, 64px x3 nearest on a dark dashboard ground
    renders/art/building_icons/report.json

Types: well (t1-t4), inn, hall, barracks, granary, chapel, stables, guild, bathhouse, mage_tower (t1-t3), market (t1-t4).
**Wear is the point:** T1 is thatch/turf and bare timber, T2 is terracotta tile on stone footing, T3 is cut stone,
taller, glazed and lit. The hub should pick `<type>_t<current tier>` so the icon changes when the building does.

## What I looked at
Contact sheet at 64px x3 on a dark ground, all 35. FIRST PASS WAS WRONG: stables, guild, bathhouse, mage_tower T2/T3
rendered with flat salmon roofs. Cause: their glb materials carry a 1x1 / metal-roughness texture node but a bare Base
Color, so the old dress step ("skip if any texture node") never applied the kit tile. Fix: link the kit BaseColor
texture whenever Base Color is unlinked. Also Standard view transform and a lower sun (2.4) so tile no longer blows to pink.
Re-rendered all 35; roofs now read terracotta on every tier-2/3.
WORST CASE: market T1 (bare poles and a rail) is grey-on-dark and the faintest icon - honest to the tier, but it will
read dim on a dark hub. Well T3/T4 are pale stone and read fine.

NOTE for townlayout.py: its dress() has the same "skip if any texture node" test; the town plan renders may carry
the same flat roofs on glbs with a bare Base Color. Not re-run here.

## Checks
Every 256 PNG opaque over 8 pct of frame; every 64 PNG opaque over 12 pct (min 1166 px of 4096) and border alpha
sum under 0.02 (max border seen 0.000), re-opened after write.

## Wiring (not my lane)
- HUB: load `web/icons/buildings/<type>_t<tier>.png` in the town-map view; fall back to `<type>.png`.
- THE STALE CHRONICLE: it is HUD text (Lv 2 / Wall T1 never refreshed after show_level()), not a sprite - there is no
  Chronicle image asset to regenerate. HUD/game build must refresh or hide it. Art has no file to fix.


## ADDENDUM - 1 Dec 2026, ~20:50 CT: the other 10 types (houses, mine, sawmill, mills, workshop, wall)
The 11-type pass left every shipped ladder that is not a "civic" building without a hub icon. Added with
`tools/art/buildingicons.py` (TYPES extended; `--only` runs now MERGE into report.json instead of overwriting it):

    house_a, house_b, house_c, house_d, mine, sawmill, watermill, windmill, workshop, wall   (t1-t3 each)

40 new PNGs at 64px (30 tier files + 10 `<type>.png` = T1 default) in assets/icons/buildings/ and web/icons/buildings/.
Hub now has 21 types / 86 building icons. Same pipeline, same camera, same dress step; not re-rendered: the first 11 types.
Sheet: renders/art/building_icons/_sheet_house_a_house_b_house_c_house_d_mine_saw.png (64px x3 on dark ground).

LOOKED AT: all 30 on the sheet. Wear reads on every row: houses thatch -> terracotta/timber -> taller stone-footed;
windmill scaffold -> roofed tower -> spired tower; wall bare stakes -> stone & timber -> white cut stone.
WORST CASE: mine T1 and T2 (black portal on a dark earth footing) are the faintest icons - honest to the tier, will read dim
on a dark hub. House A/B/C/D T1 are near-identical thatched boxes at 64px; the variants separate only from T2 up.
CHECKS: every 256 PNG opaque > 8 pct, every 64 PNG opaque > 12 pct and border alpha < 0.02, re-opened after write; 30/30 passed.
NOTE: wall/workshop t1 and wall t2/t3 carry their own materials (no kit tile) - looked at, they read correctly.

## Wiring (not my lane)
- HUB: pick `web/icons/buildings/<type>_t<tier>.png` for type in the 10 above; type keys use underscores (`house_a`).


## ADDENDUM - 2 Dec 2026, ~01:10 CT: mine T1/T2 lifted (the named worst case)
The 1 Dec addendum named mine T1/T2 as the faintest hub icons. Re-rendered only those two with 1.7x sun and world light
(`LIFT` in `tools/art/buildingicons.py`; no geometry change, T3 and every other type untouched). Mean luminance of the opaque
pixels: T1 0.341 -> 0.439, T2 0.393 -> 0.504, T3 unchanged 0.414. Before/after sheet: renders/art/building_icons/_mine_before_after.png.
LOOKED AT: the lift is real but small - the black portal frame is still the darkest thing on a dark hub, which is honest to a dugout.
Checks: opaque 0.36-0.39, border alpha 0.000 on all three, re-opened. web/icons/buildings/mine*.png refreshed (same filenames, nothing to rewire;
the hub must republish web/ to pick them up).
Also noted: the WORK_PLAN ART row 'Chronicle sprite staleness' is already settled (HUB_CHRONICLE_TIER_THUMBS.md): the stale line is HUD text.


## ADDENDUM - 2 Dec 2026, ~02:45 CT: 128px companions for desk-distance hub viewing
The hub is read at desk distance; 64px building icons are small next to the 128px potion icons. `tools/art/buildingicons.py` now also
writes `<type>_t<k>_128.png` (same render, 2x2 alpha-weighted box downsample) next to every 64px file. 65 files (21 types, wall/well incl.
well T4 and market T1-T4) in assets/icons/buildings/ and web/icons/buildings/. The 64px files and `<type>.png` are untouched - nothing existing breaks.
LOOKED AT: renders/art/building_icons/_sheet_128_all.png (all 65 at native 128 on dark ground). Wear reads on every row (thatch/turf -> tile/timber -> cut stone).
WORST CASE: mine T1 (black portal, still dim even with the earlier lift) and wall T1 (grey stakes on grey). Honest to the tier.
CHECKS: every 128 PNG opaque > 12 pct and border alpha < 0.02 asserted in the script, re-opened after write (shape 128, opaque count matches).
Wiring (not my lane): HUB may use `web/icons/buildings/<type>_t<tier>_128.png` for the Map tab thumbs / building lists; republish web/ to pick them up.
Mine T1/T2 keep the 1.7x LIFT.
