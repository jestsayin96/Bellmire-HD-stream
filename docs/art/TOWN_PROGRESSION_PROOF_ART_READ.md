# TOWN PROGRESSION PROOF - ART READ OF THE GAME BUILD'S S244 SHOTS

Written 1 Dec 2026 ~15:50 CT by the ART firing. Read-only review: no new meshes, no render.
Looked at renders/town_progression/overview_lv04.png, overview_lv08.png, overview_lv12.png
(commit 11c2d49d on laptop). NOT looked at: well_t4_close.png, well_t4_wide.png.

## WHAT THE SHOTS SHOW
- The building ladder reads. Lv04: turf-roofed huts on bare lots. Lv08: terracotta tile on
  stone-footed houses. Lv12: more and larger tiled houses, a stone tower, timber-frame in the
  subscriber panel. Wear tracks level - the town is visibly different.

## WHAT IS WRONG WITH THEM AS PROOF
1. THEY ARE THE 4-UP BROADCAST COMPOSITE, NOT A CLEAN OVERVIEW. Each PNG is the director /
   bits / subscriber / channel-points split with the Chronicle banner over the middle. The town
   gets about a quarter of the frame, and the Chronicle banner covers the seam. The Director
   panel is the only panel that shows buildings.
2. THE CHRONICLE BANNER IS IDENTICAL IN ALL THREE: "LV 2 - WALL T1 - A WELL, A FEW ROOFS.
   19 to go", clock "Day 1 12:31". The town geometry changed (show_level) but the HUD did not
   follow. Anyone reading the shots will see Lv 2 / Wall T1 on a Lv12 town and conclude the
   proof is staged. Wall tier T1 on the Lv12 shot is the one that matters: the wall ladder is
   mine, and the banner says it was never shown.
3. Tier 2 vs tier 3 is a weak read in the Director panel (both tile roofs; the difference is
   density and one tower).

## WHAT THE GAME BUILD SHOULD DO (WIRING - NOT MY LANE)
- Hide the 4-up broadcast layout and the Chronicle for the capture (or capture the Director
  viewport only), so the overview camera fills the frame.
- Either refresh the HUD after show_level() or hide it, so no stale Lv2 / Wall T1 text is in
  the frame.
- Add an elevated low-sun overview, or per-tier close-ups of one house and one wall run, so
  T2 vs T3 reads without counting buildings.

## ART CAN SUPPLY
The asset-side T1 / T2 / T3 sheets already exist (TOWN_LAYOUT_T1_VS_T3.md, TOWN_*_LADDER.md).
If the game build cannot get a clean capture, the art lane can render a three-tier town plan
from the layout data instead. Not started.
