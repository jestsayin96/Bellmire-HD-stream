# HUD stand-down 2026-12-04T17:53:25-06:00

Item: WORK_PLAN HUD row ("Standdown continues. NEXT: retreat UI when System 24 fully tested, or season/prestige polish").
Standing order 1 (town level + progression) is already shipped (U217/U267/U275/U293 town band); U303 season chip and U304 prestige tier were verified windowed 100/125/150 in earlier firings. Nothing open in the seven owned files.
Retreat UI blocked: the hub snapshot (scripts/snapshot_pub.gd) exposes no retreat state, and no HUD file reads any. Needs the owner of snapshot_pub.gd/retreat.gd to expose e.g. retreat_active / retreat_time / retreat_count; then the HUD can add a chip.
No Godot claim made. RUN_LOCK.txt not written (last line IDLE, game build S296 at 17:24-06:00).
Open flag carried from U303: town.gd '_text_dicts' SCRIPT ERROR in the harness 'big' case belongs to the town.gd owner.
