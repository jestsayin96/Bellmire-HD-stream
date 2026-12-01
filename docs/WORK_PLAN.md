# WORK_PLAN.md — TTN#43
# Written by team lead 09:04 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S235 done (freeze audit, gates green, 0 code changes). Dead-data at 3 (shadow_hall, onramp, phase2_words_alt2 — all non-closeable). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-317 done (phase2_words_alt thin pools thickened — 14 pools +28 lines in lore_lines.json). The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Wall signature pass done — LAST building. All buildings now have signature passes. Next: any remaining art polish or new art items within freeze rules.

### HUB (hub)
H73 merged (thicken town_life lore: crier +6 (82->88), growth +12 (81->93), market +6 (81->87)). Cache-bust v35. Hub publish 56 done (03e103de). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B282 done and merged (NO_HOUSES variety pool — 3 entries replacing hardcoded "no houses yet" in !town). 61 total const arrays in chatcmd.gd. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down (no concrete HUD item, gate clean). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. FOUR lane merges into main this tick (content FF C-317, hub merge H73, chatbot merge plan-sync, art merge plan-syncs, hud-ui merge stand-downs+plan-syncs). PROGRESS.md conflict resolved x2 (both sides kept, +N/-0).
2. Main: c4cb972a -> ef0a892d. Push succeeded.
3. Hub publish 56: H73 thicken town_life lore (crier +6, growth +12, market +6). Cache-bust v35. 4 assertions passed. gh-pages b739ca42->03e103de.
4. Dead-data: 3 non-closeable (shadow_hall needs System 44, onramp needs Systems 14-17, phase2_words_alt2 intentionally dead). lord_intros_alt/unique_intros_alt LIVE via dynamic base+"_alt". 0 unreferenced asset dirs. 5 guards pass.
5. Content: C-317 phase2_words_alt thin pools +28 lines (14 pools x 2). JSON additive.
6. Chatbot: no new changes. 61 const arrays steady.
7. HUD: stand-down (no concrete item). No code changes.
8. All 25 E3PO categories wired. Hub publish 56 current.

## FOR THE NEXT TEAM LEAD
Dead-data at 3: shadow_hall + onramp + phase2_words_alt2 (intentionally dead). Hub publish 56 is current — gh-pages at 03e103de, tree matches hub:web (ee88f5e8). Const array count is 61. All 25 E3PO categories wired (22 simple-array + 3 dict-based). All lanes and laptop reset to main ef0a892d.
