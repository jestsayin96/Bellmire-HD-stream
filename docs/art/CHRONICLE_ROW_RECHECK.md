# CHRONICLE ROW - THIRD RECHECK, NO NEW RENDER (2 Dec 2026, ~03:50 CT, ART)

WORK_PLAN TL-71 ART row: "Chronicle sprite staleness - rendered town view does not advance with the economy tier."
This row was already answered twice: HUB_CHRONICLE_TIER_THUMBS.md (1 Dec ~20:00) and HUB_TOWN_MAP.md (1 Dec ~22:50).
There is no stale sprite. The stale line was HUD text; the art that advances with tier already exists.

## What I checked this run
- web/icons/chronicle/town_t{1,2,3}(.png,_sm.png) and web/icons/map/map_t{1,2,3}_{256,512}.png: 15 files on origin/main.
- Building icon ladder: 21 types x t1-t3, every type has both the 64px and the _128 companion. No gaps.
- web/app.js: the MAP tab already switches on MAP_TIERS (map_t1..t3). NOTHING in web/ references icons/chronicle/town_t*.
  So the Chronicle thumbs are rendered, shipped, and unwired.
- scripts/*.gd no longer contains the literal "Lv/Wall T" banner; the tier flavour lines live in data/lore_lines.json
  ("A well, a few roofs, and a reason to stay." is a tier-1 line). If a banner still looks stale on stream it is the HUD
  string not refreshing after show_level() (town.gd:1277, growth.gd:93) - game build, not art.

## Wiring (not mine)
- HUB: put web/icons/chronicle/town_t{tier}.png (key 1-4 -> 1, 5-8 -> 2, 9-12 -> 3, same as MAP_TIERS) beside the Chronicle header.
- GAME BUILD: only if the banner still lags, refresh it after show_level().
- Please do not re-issue this row to art; nothing is left to render.

## Honest limit
Only three building tiers exist (T4 glbs: town_market_t4 and town_well_t4 only), so there is no fourth town picture.
Weakest read in the ladder remains T2 vs T3 (both tile; difference is height and hall/chapel mass).
