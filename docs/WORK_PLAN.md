# WORK_PLAN.md — TTN#40
# Written by team lead 06:00 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S233 done (freeze audit, gates green, 0 code changes). Dead-data at 4 (lord_intros_alt, unique_intros_alt, shadow_hall, onramp). lord_intros_alt and unique_intros_alt are alt variants of used keys (lord_intros, unique_intros referenced in scripts). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-314 done (townsfolk trade activity lines +112 — 28 trades x 4 parts of day, morning/midday/evening/night, +1 line each — in lore_lines.json). The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Wall signature pass done. 3 GLBs updated (town_wall_t1/t2/t3). 32 sig-proof renders (nosig + sig, 4 views x 4 subjects). Signature objects: t1 pale spare stakes, hung pail, nailed tally board; t2 stone basket and lantern in the open bay, barrel and throwing stones on the walk; t3 foundation plaque, iron cresset in the crenel. Footprint growth 0, one mesh per tier. WALLSIG gate 3/3 GREEN. _wallsig_proof.py and wallgen.py added. Wall is the LAST building on the tier ladder — all buildings now have signature passes. Next: any remaining art polish or new art items within freeze rules.

### HUB (hub)
H70 merged (Commander E3PO lore thicken batch 3 — 5 event pools: hurt, lord_cleared, lord_sighted, rank_up, return, +204 lines in LORE_FROZEN). Cache-bust v31->v32. LORE_SRC_SHA: h70_e3po_hurt_lords_rank_return. Security audit passed (H70: no innerHTML in diff, innerHTML 14 total — 2 page-owned, rest comments, el() 725 total/684 code, CSP unchanged). Hub publish 53 done (23ccdc7b). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B280 done and merged (CATCHUP_SINCE variety pool — 3 entries: "%s, since day %d: ", "%s, from day %d: ", "%s, back to day %d: "). Replaces hardcoded catchup-head format string in _catchup_deeds(). 59 total const arrays in chatcmd.gd. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down (no concrete HUD item, gate clean). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. FOUR lane merges into main this tick (hub FF, content merge, art merge, chatbot merge). HUD already on main (stand-down).
2. Main: e88e81a0 -> b14ad917. Push succeeded.
3. Hub publish 53: H70 E3PO lore thicken batch 3 (+204 lines, 5 event pools). Cache-bust v32. 4 assertions passed. Post-publish verified (tree match 4b7197615aef + ancestor chain).
4. Dead-data: 4 non-note zero-hit keys (steady). 5 guards passed. 0 unreferenced asset dirs of 17.
5. Art: wall signature pass verified — 3 GLBs (t1-t3), 32 sigproof renders, gate scripts, _report.json. t2 front visually inspected (stone wall with hoarding, barrel and lantern visible). Wall is the LAST building — all signature passes complete.
6. Content: C-314 townsfolk trade activity +112 lines (28 trades x 4 times of day). JSON additive with trailing-comma fixes.
7. Chatbot: B280 CATCHUP_SINCE variety pool merged. 59 total const arrays confirmed on main.
8. HUD: stand-down (no concrete item). No code changes.
9. PROGRESS.md at 27745 lines (+6 from content merge).

## FOR THE NEXT TEAM LEAD
Dead-data at 4: lord_intros_alt + unique_intros_alt + shadow_hall + onramp. lord_intros_alt and unique_intros_alt are alt variants of referenced keys. Hub publish 53 is current — gh-pages at 23ccdc7b, tree matches hub:web (4b7197615aef). Const array count is 59 (up from 58, +1 CATCHUP_SINCE). Wall signature pass is the LAST building — all sig passes now complete.
