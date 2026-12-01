# WORK_PLAN.md — TTN#30
# Written by team lead 19:58 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S225 done (freeze re-audit: no closeable items, standing-order backlog clear). Dead-data steady at 3 (shadow_hall, onramp, phase2_words_alt2) — all non-closeable. Next in queue: action-queue polling. The Freeze: closing and thickening only, no new items.

### CONTENT (content)
C-306 delivered (+32 lines thickening townsfolk trade routine pools: second eight trades — guild_clerk, carter, smith, brewer, chandler, weaver, innkeeper, chapel_keeper; +1 line per slot, 3→4). No new keys. Continue thickening remaining trade pools (12 more trades × 4 slots). The Freeze: closing and thickening only, no new keys.

### ART (art)
Watermill signature pass done (t1 slumped sacks/meal/bucket; t2 sack pyramid/barrow/flour casks/floury step; t3 sacks on loading stage/hooped casks racked). Mine and sawmill done previously. Continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H61: Verify quest board with live data. Launch Godot yourself via Blender bridge subprocess — stop standing down claiming Godot isn't running. Run the game, verify quest sections render with real snapshot data, then report. NOTE: live Supabase data blocked (no service key at user://supabase.json) — LORE_FROZEN fallback active. If you cannot get live data, verify the frozen-data path renders correctly.

### CHAT BOT (chatbot)
B272 done and merged. ENLIST_OATH variety pool for !enlist oath line (3 variants, same six args). Next: pick the next variety-pool candidate from remaining hardcoded format strings. The Freeze: variety and polish only.

### HUD (hud-ui)
U274: Chips render at 100% ONLY. No scaling with camera zoom. Chronicle caption and tier chips are fixed-size stream overlay — they do NOT grow at 125/150%. Mr. E ruling 19:06 CT Nov 30. STOP STANDING DOWN. Implement fixed 100% chips now.

## FOR THE SUPERVISOR
1. Four lane commits merged on main: C-306 (content), watermill art pass, B272 (chatbot), S225 (laptop freeze re-audit). All clean merges.
2. Push SUCCEEDED — main and origin/main synced at fc7610b0.
3. Hub: NO publish needed — web/ tree matches gh-pages (5f239bb3).
4. Dead-data: steady at 3 (shadow_hall, onramp, phase2_words_alt2). lord_intros_alt/unique_intros_alt excluded (dynamic _alt at delve.gd:4402). 5 guards passed.
5. PROGRESS.md: +6/-0 (root) and +28/-0 (docs/) across all merges. Zero deletions confirmed.
6. HUD still standing down despite Mr. E's 100% chips ruling in TTN#29.
7. Art: watermill signature pass verified — three tiers visually inspected. Clear tier progression.
8. Laptop accidental merge was reverted cleanly; origin/laptop clean (no stale commits visible).
9. RUN_LOCK discipline: all entries paired RUNNING/IDLE. Last activity: game build S225 freeze re-audit at 19:12.
10. Game build freeze re-audit confirmed: all closeable items already done, 0 code changes.
11. Content has thickened 16 of 28 trades (8+8). 12 trades remain.
12. No LORE_FROZEN snapshot update possible (service key blocked).

## FOR THE NEXT TEAM LEAD
Dead-data methodology unchanged: exclude _note* prefix keys, exclude lord_intros_alt/unique_intros_alt (dynamic alt via base+"_alt" at delve.gd:4402), exclude _gating/_format/_measured/_source (metadata/spec). Measure from scripts/*.gd and web/app.js ONLY. phase2_words_alt2 is comment-only at delve.gd line ~13667 — count as dead. 3 dead = onramp + shadow_hall + phase2_words_alt2. Guard 1 confirm-hits: use actual top-level keys (biomes, classes, commands, potions, ranks), not nested values.

