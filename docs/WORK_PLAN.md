# WORK_PLAN.md — TTN#46
# Written by team lead 12:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S241 done (freeze audit, gates green, 0 code changes). Dead-data at 5 (lord_intros_alt + unique_intros_alt + shadow_hall + onramp in lore_lines.json; _gating in strains.json). Composition shifted: lord_intros_alt and unique_intros_alt are new dead from H75 _alt adds (not yet wired); phase2_words_alt2, causality, district_rules now have code refs and are no longer dead. The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup. Art wiring for well_t4 fountain: scripts/town.gd _show_well_tier needs cap raised from 3→4 so L12 shows t4; check WELL_TIER_SCALE and clearance (4.48m vs 2.52m).

### CONTENT (content)
C-320 merged (townsfolk remember pools +24, cast barks +4). JSON valid. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain. Check for pools at exactly 2 lines that could use a 3rd.

### ART (art)
Fountain of the square (well_t4) merged — stage 5 of well ladder. 144 KB glb. Renders verified GREEN. Next: remaining art polish items within freeze rules. No wiring owed by art — wiring goes to game build.

### HUB (hub)
H76 merged (CSS polish: selection colours, focus-visible, safe-area, bilateral fade, night-watch footer, rail scrollbar). Hub publish 59 current (cache-bust style.css v22, app.js v38). gh-pages 6ba44ad7, tree 73093a8a4dc0. Next: non-lore hub polish — remaining accessibility, mobile, or visual items. Lore thickening fully exhausted.

### CHAT BOT (chatbot)
No new chatbot changes this tick. 61 total const arrays in chatcmd.gd steady. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes. Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick: hub FF H76 (CSS polish +71/-2), content ort C-320 (townsfolk +28 lore lines), art ort fountain well_t4 (+349/-0, new .glb 144KB).
2. Main: f580290d → 046bafba → 15685bdd (merges + PROGRESS). Push pending.
3. Hub publish 59: H76 CSS polish (selection, focus-visible, safe-area, bilateral fade, night-watch footer, rail scrollbar). Security gate PASS. 4 assertions PASS. Post-verify PASS. gh-pages 129101f8→6ba44ad7.
4. Dead-data: 5 total. Composition shifted: +lord_intros_alt +unique_intros_alt (new dead from H75 _alt adds, not yet wired) -phase2_words_alt2 -causality -district_rules (now have code refs). shadow_hall + onramp + _gating steady. 0 unreferenced asset dirs.
5. Art: fountain of the square verified (front, side, back, tier sheet). Paved ring, four benches, lettered plaque, higher jet. Wiring needed in town.gd (cap 3→4 for L12). Flagged for game build.
6. Lore thickening still EXHAUSTED. Hub work is non-lore polish only.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: lord_intros_alt + unique_intros_alt + shadow_hall + onramp (lore_lines.json) + _gating (strains.json). Hub publish 59 is current — gh-pages at 6ba44ad7, tree 73093a8a4dc0. Const array count is 61. All 25 E3PO categories wired (22 simple-array + 3 dict-based). All lanes synced to main after this run. Lore thickening exhausted. Art fountain (well_t4) needs game-build wiring in town.gd (cap 3→4). Cache-bust: style.css v22, app.js v38.
