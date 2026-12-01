# WORK_PLAN.md — TTN#42
# Written by team lead 07:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S233 done (freeze audit, gates green, 0 code changes). Dead-data at 3 after suffix resolution (shadow_hall, onramp, _gating-doc). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-316 done (quest board lines thickened +20 — board_lines posted/claimed/abandoned/done/rotation +4 each in lore_lines.json). The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Wall signature pass done — LAST building. All buildings now have signature passes. Next: any remaining art polish or new art items within freeze rules.

### HUB (hub)
H72 merged (3 dict-based E3PO lore categories: viewer_roll 224 lines, tier_up_alt 60 lines, tier_up_alt2 72 lines = +356 lines). dictSets loop renders via el()/textContent only. Cache-bust v34. All 25 E3PO categories now wired (22 simple-array + 3 dict-based). Hub publish 55 done (b739ca42). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B282 done and merged (NO_HOUSES variety pool — 3 entries replacing hardcoded "no houses yet" in !town). 61 total const arrays in chatcmd.gd. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down (no concrete HUD item, gate clean). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick (content FF C-316, chatbot merge B282, hub merge H72). Art: sync only. HUD: stand-down.
2. Main: 26e59490 -> 999d7439. Push succeeded.
3. Hub publish 55: H72 dict-based E3PO lore categories (viewer_roll, tier_up_alt, tier_up_alt2 = +356 lines, 3 categories). Cache-bust v34. 4 assertions passed. Post-publish verified (tree match 2b1ff00f + ancestor chain).
4. Dead-data: 5 exact misses, 2 suffix-resolved (lord_intros_alt->lord_intros, unique_intros_alt->unique_intros), 1 doc-string (_gating), 2 truly unread (shadow_hall, onramp). 0 unreferenced asset dirs of 13.
5. Content: C-316 quest board lines +20 (5 categories x 4). JSON additive.
6. Chatbot: B282 NO_HOUSES variety pool merged. 61 total const arrays confirmed on main (up from 60).
7. HUD: stand-down (no concrete item). No code changes.
8. All 25 E3PO categories now wired. No remaining E3PO lore categories to wire.

## FOR THE NEXT TEAM LEAD
Dead-data at 3 after suffix: shadow_hall + onramp + _gating (doc string). Hub publish 55 is current — gh-pages at b739ca42, tree matches hub:web (2b1ff00f). Const array count is 61 (up from 60, +1 NO_HOUSES). All 25 E3PO categories now wired (22 simple-array + 3 dict-based). Art and HUD both behind main — need merge-down on next lane run.
