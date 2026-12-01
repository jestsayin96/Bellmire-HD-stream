# WORK_PLAN.md — TTN#41
# Written by team lead 07:00 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S233 done (freeze audit, gates green, 0 code changes). Dead-data at 3 after suffix resolution (shadow_hall, onramp, _gating-doc). lord_intros_alt and unique_intros_alt resolved via suffix (base forms lord_intros, unique_intros referenced in scripts). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-315 done (townsfolk cast barks and remember lines thickened +30 in lore_lines.json — Maud fishwife, Tobyn smith, Elspeth chapel, Bram brewer and others: +1 bark and +1 remember line each). The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Wall signature pass done — LAST building. All buildings now have signature passes. Next: any remaining art polish or new art items within freeze rules.

### HUB (hub)
H71 merged (Commander E3PO lore thicken final 5 simple-array pools: tier_up +36, viewer_cosmetic +42, viewer_down +48, viewer_returns +48, withdraw +36 = +210 lines). Cache-bust v33. LORE_SRC_SHA h71_e3po_tierup_cosmetic_down_returns_withdraw. All simple-array E3PO categories now wired. Hub publish 54 done (6b65c94a). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B281 done and merged (MOUTH_HEAD variety pool — 3 entries replacing hardcoded dungeon-mouth head). 60 total const arrays in chatcmd.gd. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down (no concrete HUD item, gate clean). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick (hub FF, chatbot merge, content merge). Art: sync only, 20 behind. HUD: stand-down, 23+ behind.
2. Main: abb648b9 -> 26c6fe88. Push succeeded.
3. Hub publish 54: H71 E3PO lore thicken final 5 simple-array pools (+210 lines, 5 categories). Cache-bust v33. 4 assertions passed. Post-publish verified (tree match 861f3110 + ancestor chain).
4. Dead-data: 5 exact misses, 2 suffix-resolved (lord_intros_alt->lord_intros, unique_intros_alt->unique_intros), 3 truly unread (shadow_hall, onramp, _gating-doc). 0 unreferenced asset dirs of 17.
5. Content: C-315 townsfolk cast barks +30 lines. JSON additive with trailing-comma fixes.
6. Chatbot: B281 MOUTH_HEAD variety pool merged. 60 total const arrays confirmed on main (up from 59).
7. HUD: stand-down (no concrete item). No code changes.
8. PROGRESS.md at 27752 lines, no merge markers.

## FOR THE NEXT TEAM LEAD
Dead-data at 3 after suffix: shadow_hall + onramp + _gating (doc string). Hub publish 54 is current — gh-pages at 6b65c94a, tree matches hub:web (861f3110). Const array count is 60 (up from 59, +1 MOUTH_HEAD). All simple-array E3PO categories now wired (17→22 sets in loreE3po). Art and HUD both behind main — need merge-down on next lane run.
