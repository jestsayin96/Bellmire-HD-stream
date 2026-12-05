# U303 HUD gate log (2026-12-04T01:05:02-06:00)
Item: WORK_PLAN HUD row, NEXT after U302 - season badge on the Chronicle town band (System 30).
U302 was already verified and committed (d87c0d67a); the plan row is stale.
Changed: feed_hud.gd reads town.Season (current_season, days_remaining) into the town dict (season_n, season_d).
hud_dock.gd draws a chip "SEASON n  Nd" -> "Sn  Nd" -> "Nd". Last day goes hot. Lowest priority: caption, tier chip and bag chip outrank it.
A bag chip that did not fit also suppresses the season chip (bag_dropped), so it never takes the bags' room.
VERIFIED: headless parse clean (0 SCRIPT ERROR / Parse Error) on the first edit. Windowed 100/125/150 x (n, hot, big, nobag) rendered with the live Season node (S1, 3d):
 - 150% big (99 bags, 7199 s): caption whole, no season chip (correct, bags outrank), after the bag_dropped fix.
 - 100% nobag: chip "S1 3d" shows but elided the caption by one letter ("ROOF...").
 - 150% nobag: bare "3d" shows, caption elided to "A WELL, A FEW ROOF..." as it already was without the chip.
NOT VERIFIED: the follow-up fit-margin edit (- _q(30.0) on the season chip test) to keep the caption whole at 100%. Two re-render attempts were killed at the 85-100 s cap under Godot contention; no headless parse after the margin edit either. Verify first next firing: tools/_u303_season.gd (windowed 1920x1080), nobag_s100 must show the whole caption.
Harness note: injected season values did not take (feed refresh overwrote them), so renders used live S1/3d; inside_sheet=false is a harness double-offset, not a layout fault. Cases trimmed to 100% only in the committed harness.
Lock released 01:04:45 -06:00.

## U303 VERIFY (2026-12-04T01:59:13-06:00)
Item: WORK_PLAN HUD row (U302 verify then season badge) - U302 and U303 already merged; this firing verified the open U303 fit-margin edit.
VERIFIED: headless --quit-after 300 on W2: 0 SCRIPT ERROR / Parse Error. Windowed 1920x1080 render, 12 cases (n/hot/big/nobag x 100/125/150%), longest card caption, live Season S1 3d.
 - nobag 100%: caption whole ("A WELL, A FEW ROOFS."), chip "3d" shows. Margin fix WORKS (was elided by one letter).
 - nobag 125%: caption whole, chip "S1 3d" shows.
 - nobag 150%: caption whole, season chip dropped for room (lowest priority, as designed); growth bar + "19 to LV 3" intact.
 - n/hot/big (bags present): bag chip outranks season at all scales; caption whole at 100%.
Harness: tools/_u303_season.gd now runs 100/125/150. fails=12 is the known harness double-offset (inside_sheet), not a layout fault.
Harness-only noise: SCRIPT ERROR "_text_dicts" on Node3D town.gd fires once per scale in the 'big' case; it comes from the town scene (not an owned file), not from hud_dock/feed_hud. Owner of town.gd may want to look.
Not fixed: at 150% the season chip never fits next to the caption; would need a second band line (Mr. E call, low value).
Lock released 2026-12-04T01:59:13-06:00.
