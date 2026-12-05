# U302 HUD gate log (2026-12-03T22:59:14-06:00)
Item: WORK_PLAN HUD row - fix U299 finding (dropbag chip drops to bare time under long caption).
RESULT: STOOD DOWN, no owned .gd shipped. Edit was written but could NOT be verified inside the 15-minute window, so it was reverted rather than committed unverified.
Why: R already had 2 Godot --check-only runs (4 processes) in flight; W2 headless gate first showed stale class cache ("Could not find type Morality", town.gd, not an owned file), a --import then timed out the bridge (140 s), and the re-run of --headless --quit-after 300 timed out at 100 s. No windowed render was possible.
Ready patch (hud_dock.gd, U302), apply and verify next firing:
```
" % [bag_s / 60, bag_s % 60]
 			var bag_txt := ""
-			for bcand in ["BAGS %d  %s" % [bag_n, bag_time], bag_time]:
+			for bcand in ["BAGS %d  %s" % [bag_n, bag_time], "BAGS %s" % bag_time, bag_time]:   # U302: keep the word before dropping to a bare time
 				var bce := plate_end + _q(6.0) + font.get_string_size(String(bcand), HORIZONTAL_ALIGNMENT_LEFT, -1, cfs).x + _q(12.0)
 				if cap_wt <= r.end.x - nw_t - _p(20.0) - (bce + _p(10.0)) - _p(70.0):
 					bag_txt = String(bcand)
 					break
+			if bag_txt == "" and bag_s <= 60:
+				bag_txt = "BAGS %s" % bag_time   # U302: a despawn warning (<=60 s) outranks the caption - never dropped
 			if bag_txt != "":
 				var bsz := font.get_string_size(bag_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, cfs)
 				var bchip_h := minf(r.size.y * 0.76, _q(30.0))

```
Harness ready: tools/_u302_bags.gd (clone of U299, out dir renders/cycles/20261203_u302), run windowed 1920x1080.
Design: candidates full -> "BAGS m:ss" -> bare time; a hot (<=60 s) chip is never dropped (forced to "BAGS m:ss").


---
## U302 VERIFY (firing 2026-12-03T23:52 -06:00, lock released 2026-12-04T00:00:29-06:00)
RESULT: SHIPPED. scripts/hud_dock.gd only (owned file).
Change: dropbag chip candidates now full -> "BAGS m:ss" -> bare time; a hot chip (<=60 s) is ALWAYS "BAGS m:ss" and the caption elides around it (first draft only forced it when bare time also failed; render showed bare "0:40" at 150 pct, so the rule was tightened).
Gate: --headless --quit-after 300: no parse error in hud_dock.gd. Only SCRIPT ERROR is `_text_dicts` on town.gd via snapshot_pub.gd:271 (not owned; W2 town.gd is behind R - baseline, not caused by this change).
Windowed 1920x1080, harness tools/_u302_bags.gd, 9 cases (n/hot/big x 100/125/150 pct), renders/cycles/20261203_u302/.
Looked at: band_hot_s150 (worst: 12 bags, 40 s) -> "BAGS 0:40" orange chip, caption "A WELL, A FE...", bar + "19 to LV 3" intact, no overlap. band_hot_s100 -> "BAGS 0:39", caption "A WELL, A FEW...". Before the tighten: bare "0:40".
Unchanged by design: normal (3 bags, 4:28) and big (99 bags, 2 h) show bare time / no chip when the caption needs the room (caption outranks a non-urgent chip).
Harness prints fails=9 for all 9 cases (inside_sheet=false, window 1920x1061 not 1080 - the harness's own geometry test; the shots themselves are clean). Check needs recalibrating, not a HUD defect.
Mr. E: nothing blocking. Optional: should a 99-bag / long-timer state ever show a chip at 150 pct? Currently dropped for the caption.
