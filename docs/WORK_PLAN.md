# WORK_PLAN.md — TTN#47
# Written by team lead 13:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S242 done (well_t4 fountain wired: stage-aware cap mcap=4 when stage>=5, Basin keeps t3, Fountain gets t4). Dead-data at 5 (lord_intros_alt + unique_intros_alt + shadow_hall + onramp in lore_lines.json; _gating in strains.json). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup. Visual clearance of t4 at L12 needs an in-engine windowed check (fountain is 4.48m wide vs t3's 2.52m — art says "check it clears the square's neighbours").

### CONTENT (content)
C-320 merged (townsfolk remember pools +24, cast barks +4). JSON valid. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain. Check for pools at exactly 2 lines that could use a 3rd.

### ART (art)
Fountain pass 2 merged (real lettering on plaque, fuller blooming jet; well_t4.glb 144KB→347KB). All 5 well-ladder stages complete. Next: remaining art polish items within freeze rules. No wiring owed by art — wiring goes to game build. Awaiting direction from Mr. E.

### HUB (hub)
H77 merged (CSS polish pass 2: print stylesheet, forced-colours, night-watch selection, textarea cap, disabled-button cursor). Hub publish 60 current (cache-bust style.css v23, app.js v38). gh-pages 31f6e654, tree f761a334. Next: non-lore hub polish — remaining accessibility, mobile, or visual items. Lore thickening fully exhausted.

### CHAT BOT (chatbot)
B285 stood down — variety pools exhausted. 9 remaining hardcoded format strings are all structural (brew counts, +N more tails, !help listing, usage line, rise head). None suits a variety pool. 61 const arrays steady. The Freeze: variety and polish only. Next: blocked unless Mr. E loosens _l14_test.gd to accept pool entries for the level-rise head. Otherwise chatcmd.gd variety work is exhausted.

### HUD (hud-ui)
No new HUD changes. Next: remaining HUD polish items within freeze rules.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick: hub FF H77 (CSS polish pass 2 +120/-1), art ort fountain pass 2 (+83/-30, well_t4.glb 144KB→347KB), laptop ort S242 (well_t4 wiring +11/-2 in town.gd).
2. Fix commit: restored web/app.js and web/NOTES.md after laptop merge regression (ort auto-resolved with stale laptop-side versions). H75 lore data (63KB) recovered.
3. Main: f2a8224e → 47898940 → 9a4015be → 67b01b42 → eb5c5106 (3 merges + 1 fix). Push pending.
4. Hub publish 60: H77 CSS polish pass 2 (print, forced-colours, night-watch selection, textarea, disabled cursor). Security gate PASS. 4 assertions PASS. Post-verify PASS. gh-pages 6ba44ad7→31f6e654.
5. Dead-data: 5 non-note (lord_intros_alt, unique_intros_alt, shadow_hall, onramp, _gating). 5 guards PASS. 0 unreferenced asset dirs.
6. Art: fountain pass 2 verified — real lettering on plaque, fuller blooming jet. Well ladder stages 1–5 all complete. Wiring done in S242.
7. Lore thickening EXHAUSTED. Chatbot variety EXHAUSTED. Hub work is non-lore CSS polish only.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: lord_intros_alt + unique_intros_alt + shadow_hall + onramp (lore_lines.json) + _gating (strains.json). Hub publish 60 is current — gh-pages at 31f6e654, tree f761a334. Const array count is 61. All 25 E3PO categories wired (22 simple-array + 3 dict-based). All lanes synced to main after this run. Lore thickening exhausted. Chatbot variety exhausted. Art awaiting direction. Well ladder stages 1–5 complete, wiring done (S242). Cache-bust: style.css v23, app.js v38.
