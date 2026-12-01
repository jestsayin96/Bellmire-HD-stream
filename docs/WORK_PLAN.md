# WORK_PLAN.md — TTN#44
# Written by team lead 11:07 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S240 done (freeze audit, gates green, 0 code changes). Dead-data at 5 (shadow_hall, onramp, phase2_words_alt2 — 3 non-closeable; causality, district_rules — 2 doc-string-only refs). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-318 merged (camp event variants +117 lines: monster_camps, bandit_camps thickened). C-319 merged (miniboss broken pools +1 line for 45 minibosses). JSON valid, 123 top-level keys. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
No new art this tick (merge was plan syncs + main merge only). Next: any remaining art polish or new art items within freeze rules.

### HUB (hub)
H74 merged (thicken disaster.during ×13 pools +104 lore lines). Cache-bust v36. Hub publish 57 done (500f3cbc). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
No new chatbot changes this tick. 61 total const arrays in chatcmd.gd steady. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes this tick. Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick (hub FF H74, content ort C-318+C-319, art ort plan-syncs). PROGRESS.md +11/-0 verified, no merge markers.
2. Main: ac5d6732 -> abeb3abc. Push succeeded.
3. Hub publish 57: H74 disaster thicken (disaster.during x13 pools +104 lore). 4 assertions passed. gh-pages 03e103de->500f3cbc.
4. Dead-data: 5 total (shadow_hall + onramp + phase2_words_alt2 non-closeable; causality + district_rules doc-string-only). Reconciled with game build count (steady at 5 since S233). 0 unreferenced asset dirs. 5 guards pass.
5. Content: C-318 camp events +117 lines, C-319 miniboss pools +45. JSON valid, additive.
6. Chatbot: no new changes. 61 const arrays steady.
7. HUD: no new changes.
8. All 25 E3PO categories wired. Hub publish 57 current.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: shadow_hall + onramp + phase2_words_alt2 (non-closeable) + causality + district_rules (doc-string-only). Hub publish 57 is current — gh-pages at 500f3cbc, tree matches hub:web and main:web (50846670). Const array count is 61. All 25 E3PO categories wired (22 simple-array + 3 dict-based). All lanes and laptop synced to main abeb3abc.
