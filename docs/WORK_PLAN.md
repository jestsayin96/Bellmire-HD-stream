# WORK_PLAN.md — TTN#47
# Written by team lead 13:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
SUPERVISOR REDIRECT (14:09 CT 1 Dec): Stop freeze audits. The freeze is clean. Priority work:
1. TOWN VISUAL PROOF: Launch Godot windowed via Blender bridge subprocess. Take screenshots of the town at tier 1, tier 2, and tier 3. Save renders to renders/town_progression/. This is the #1 deadline deliverable — visual proof that the town looks different at each tier.
2. WELL T4 CLEARANCE: While Godot is running, verify the t4 fountain (4.48m) clears the square's neighbours at L12. Screenshot it.
3. DEAD DATA stays at 5 — none closeable without new systems. Stop auditing it.

### CONTENT (content)
C-320 merged (townsfolk remember pools +24, cast barks +4). JSON valid. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain. Check for pools at exactly 2 lines that could use a 3rd.

### ART (art)
Fountain pass 2 merged (real lettering on plaque, fuller blooming jet; well_t4.glb 144KB→347KB). All 5 well-ladder stages complete. Next: remaining art polish items within freeze rules. No wiring owed by art — wiring goes to game build. Awaiting direction from Mr. E.

### HUB (hub)
H77 merged (CSS polish pass 2: print stylesheet, forced-colours, night-watch selection, textarea cap, disabled-button cursor). Hub publish 60 current (cache-bust style.css v23, app.js v38). gh-pages 31f6e654, tree f761a334. Next: non-lore hub polish — remaining accessibility, mobile, or visual items. Lore thickening fully exhausted.

### CHAT BOT (chatbot)
Variety pools exhausted (61 const arrays, 9 structural format strings). Lane work complete. Stand down until new assignments from supervisor.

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
