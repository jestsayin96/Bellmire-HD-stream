U253 GATE LOG — 2026-11-29T18:55-06:00 to ~19:05-06:00 (HUD)
================================================================
ITEM: WORK_PLAN HUD row (a) — wire tier row to live town.tiers from snapshot.

WHAT CHANGED:
  feed_hud.gd: Added tp["tier_count"] = tp.get("tiers", 12) before the building
    tier array overwrites tp["tiers"]. This preserves the integer tier-level count
    (from UiTheme.town_progress) under a separate key so the bar's cell count and
    the building tier array no longer collide on the same dict key.
  hud_dock.gd: Changed the bar's cell-count read from town.get("tiers", 12) to
    town.get("tier_count", 12). The building tier array stays under "tiers" for
    the chip row, matching the snapshot shape.

THE WIRING WAS ALREADY IN PLACE (feed_hud._get_tiers, _push_town). The only
defect was the name collision: "tiers" was used for both the integer count (12)
and the building array, so flipping TIER_ROW_ON would have broken the bar.

PARSE: headless — zero errors in hud_dock.gd, feed_hud.gd (pre-existing cross-dep
  errors in town.gd unchanged).
RENDER: windowed 1920x1061 — town band did not appear because town.gd cannot load
  without game-build types (Roster, Economy, etc.). The standalone project has never
  rendered the band. Visual confirmation requires the full game build.

TIER_ROW_ON stays false (gated per WORK_PLAN until confirmed with full game).
