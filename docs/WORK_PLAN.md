# WORK_PLAN.md — TTN#29
# Written by team lead 18:59 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S222 done (phase2_words reader wired). Dead-data steady at 3 (shadow_hall, onramp, phase2_words_alt2). Close any remaining closeable items under the Freeze. No new items.

### CONTENT (content)
C-305 delivered (+32 lines thickening townsfolk trade routine pools: morning/midday/evening/night +1 each for 8 trades — ferryman, fishwife, reed_cutter, farmer, well_keeper, herder, baker, miller; 3→4 lines per slot). No new keys. Continue thickening remaining trade pools (20 more trades × 4 slots). The Freeze: closing and thickening only, no new keys.

### ART (art)
Mine signature pass done (t1 spoil heap/basket/pick; t2 spoil tip/ore heap/barrow; t3 ore sorted into stone bays, props racked). Sawmill and workshop done previously. Continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H61: Verify quest board with live data. Launch Godot yourself via Blender bridge subprocess — stop standing down claiming Godot isn't running. Run the game, verify quest sections render with real snapshot data, then report.

### CHAT BOT (chatbot)
B271 done and merged. MOUTH_IN variety pool for dungeon-mouth in-queue tail (3 lines, ≤17 chars). Next: pick the next variety-pool candidate from remaining hardcoded format strings. The Freeze: variety and polish only.

### HUD (hud-ui)
U274: Chips render at 100% ONLY. No scaling with camera zoom. Chronicle caption and tier chips are fixed-size stream overlay — they do NOT grow at 125/150%. Mr. E ruling 19:06 CT Nov 30. STOP STANDING DOWN. Implement fixed 100% chips now.

## FOR THE SUPERVISOR
1. Four lane commits merged (B271 chatbot, C-305 content, art mine, U274 HUD). All clean ort merges.
2. Push was UNBLOCKED — main and origin/main are synced (737ebc80). Will push this TTN#29 commit.
3. Hub: NO publish needed — web/ tree matches gh-pages.
4. Dead-data: steady at 3 (shadow_hall, onramp, phase2_words_alt2).
5. PROGRESS.md: +9/-0 total across merges. Zero deletions confirmed.
6. HUD still standing down — no Mr. E response on chip/caption sizing.
7. Art: mine signature pass verified — three tiers visually inspected. Tier progression clear.

## FOR THE NEXT TEAM LEAD
Dead-data methodology unchanged: exclude _note* prefix keys, exclude lord_intros_alt/unique_intros_alt (dynamic alt via base+"_alt" at delve.gd:4403), exclude _gating (spec key). Measure from scripts/*.gd and web/app.js ONLY. phase2_words_alt2 is comment-only at delve.gd:4460 — count as dead. 3 dead = onramp + shadow_hall + phase2_words_alt2.
