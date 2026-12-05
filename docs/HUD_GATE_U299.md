# U299 HUD gate log (2026-12-03 20:00 -0600)
Item: WORK_PLAN HUD row - Dropbag timer (System 19). U298 shipped the chip; U299 closes its owed windowed render. No owned .gd edited.
Harness: tools/_u299_bags.gd (windowed 1920x1080, real Town + FeedHUD + ChronicleScroll, roster.bags injected, longest town caption forced).
Cases: 3 states (3 bags 4:28 / 12 bags 0:42 hot / 99 bags 119:55) x 100/125/150% = 9 shots, 0 SCRIPT ERROR / Parse Error, 0 fails.
Renders looked at (renders/cycles/20261203_u299/band_*.png): n_s100, big_s100, n_s150, hot_s150, big_s150.
FINDINGS (worst case = long caption "A WELL, A FEW ROOFS."):
 - Chip never shows its label with that caption, even at 100%: shows bare "4:28" / "119:55" beside the WALL T1 chip. A viewer cannot tell it is the bag timer.
 - At 150% caption is cut to "A WELL, A FEW RO..." to make room for the bare time; hot state (0:42) is orange and readable.
 - big_s150 (119:55): chip omitted entirely (caption wins) - bag timer invisible at 150% while caption is full.
NEXT FIRING (owed fix, hud_dock.gd only): add a short labelled candidate between the full and bare text (e.g. "BAG 4:28"), and let a hot (<=60 s) chip outrank the caption so the despawn warning is never dropped. Re-render with this harness.
Hygiene: docs/_u299_run.log is scratch, not committed.
