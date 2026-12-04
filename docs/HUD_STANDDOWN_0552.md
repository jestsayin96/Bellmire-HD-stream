# HUD STAND-DOWN 05:52 CT (2026-12-04)
Lock: not claimed (RUN_LOCK last line IDLE, no Godot run by HUD). No code change.

WORK_PLAN HUD row: "season/prestige badge polish, or retreat UI when System 24 lands."
- Prestige/season: already shipped (U303 season chip, U304 prestige tier on spotlight card).
- Town level / tier progression (Standing Order 1): already shipped (12-tier bar, growth caption, T-chips).
- Retreat UI: engine retreat.gd (S286, branch laptop) is NOT yet in hud-ui, so it cannot be
  run or rendered windowed here. Merge laptop/main into hud-ui first.

Data ready for the retreat chip once merged (snapshot_pub.gd, per-hero row): retreat_in_scar,
retreat_ready, retreat_cooldown, retreat_cost, retreat_party, retreat_pending.
Planned: U305 spotlight-card chip "RETREAT READY 30g" / "RETREAT 3:12" (cooldown) / "PENDING" -
spotlight.gd only, same low-priority drop order as the SEASON chip.

TL ask: sync hud-ui to include scripts/retreat.gd + snapshot_pub.gd S286, so HUD takes U305 next firing.
