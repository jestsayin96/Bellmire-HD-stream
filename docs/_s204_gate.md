## S204 TIER ROW WIRING — 2026-11-29 18:03 -0600

### ITEM
HUD row from TAKE THIS NEXT block 5 (16:58 CT): Wire the tier row to read
town.tiers from the snapshot instead of mock data.

### WHAT CHANGED
1. **feed_hud.gd**: Added _TownTiers preload and _get_tiers() helper (same logic as
   snapshot_pub._tier_rows) that reads real per-building tier data from town_tiers.gd.
   _push_town() now injects real tiers into tp["tiers"] when mock_built_tiers is empty.
   mock_built_tiers kept for test harness override but no longer the production path.

2. **hud_dock.gd**: Updated tier row to read "tiers" key (was "built_tiers") with live
   shape {part, name, tier, tier_max} (was {k, t, max}). Comments updated.

### GATE
- Parse check: ALL SEVEN of my files parse clean (zero errors in hud_dock.gd, feed_hud.gd,
  spotlight.gd, auto_director.gd, dice.gd, leaderboard_panel.gd, ui_theme.gd).
  289 total errors all in game scripts (cross-project type resolution — pre-existing).
- TIER_ROW_ON remains false by default. The gate stays closed until confirmed working.

### OWED
- Windowed render of the tier row with real data. Needs the full game running from R.
  The HUD project alone cannot resolve game types (RtsCamera, Economy) for a windowed test.
  Next firing should run from R to capture the screenshot and confirm the data path.

### KEYS READ
- town.tiers shape: [{part, name, tier, tier_max}] (from snapshot_pub L429-430, L452)
- town_tiers.gd: extends RefCounted, pure data reader, no nodes needed
- _get_tiers matches snapshot_pub._tier_rows: wall, buildings, sites, well_to_fountain,
  market_growth, roads, street_works, market_works — all covered
