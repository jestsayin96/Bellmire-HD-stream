# U298 HUD gate log (2026-12-03 19:02 -0600)
Item: WORK_PLAN HUD row - Dropbag timer (System 19). dropbag.gd landed S274.
Changes (my files only): feed_hud.gd _push_town reads roster.bags (read-only) -> town dict bag_n / bag_s (soonest despawn);
hud_dock.gd town band draws a "BAGS n  m:ss" chip after the tier chip; caption outranks it (full text, bare time, else none);
text goes hot (orange) at <=60 s.
Merge: hud-ui fast-forwarded to laptop 4cc42571f; local WORK_PLAN.md diff kept in stash 'hud pre-merge WORK_PLAN local diff'.
Gates: import refresh done (class cache now has Bank/Inn/Daily/Errand/Dropbag). Headless boot --quit-after 60: 137 lines, 0 SCRIPT ERROR / Parse Error
(process was killed at 75 s - headless run is slow, not an error).
NOT DONE: windowed render at 100/125/150% - ran out of the 15-min window (a 140 s import stall ate it). Next firing: render worst case
(bag chip + longest caption at 150%, and the <=60 s hot state).
