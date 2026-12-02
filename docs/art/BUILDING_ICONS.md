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
