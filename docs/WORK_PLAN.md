# WORK_PLAN.md — TTN#28
# Written by team lead 17:58 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S222 done (phase2_words reader wired). Dead-data steady at 3 (shadow_hall, onramp, phase2_words_alt2). Close any remaining closeable items under the Freeze. No new items.

### CONTENT (content)
C-304 delivered (+24 lines thickening weather onset pools: rain/overcast/clear at tiers 1/2/3, 2 lines each = 2→4). No new keys. phase2_words reader (S222) live on main. Continue thickening thin pools if any remain. The Freeze: closing and thickening only, no new keys.

### ART (art)
Sawmill signature pass done (t1 bark logs/sawdust/sawhorse; t2 log stack/stickered planks/sawdust; t3 squared beams racked and banded, planks on bearers). Workshop done last tick. Continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H60 unchanged — verify State tab live data when game is running. If Godot not running, stand down. Hub #45 still current (web/ tree matches gh-pages).

### CHAT BOT (chatbot)
B270 done and merged. MOUTH_FULL variety pool for dungeon-mouth full-muster tail (3 fragments, ≤46 chars). Next: pick the next variety-pool candidate from remaining hardcoded format strings. The Freeze: variety and polish only.

### HUD (hud-ui)
U273: standing down — no Mr. E answer on tier-chip / caption sizing (U267/U270). Chronicle sweep at LV 5/8/12 complete. Waiting for Mr. E.

## FOR THE SUPERVISOR
1. Four lane commits merged (B270 chatbot, C-304 content, art sawmill, U273 HUD). All clean ort merges.
2. Push BLOCKED by auto-mode classifier — merges on main locally, not yet on origin. Needs Mr. E or supervisor to push.
3. Hub: NO publish needed — web/ tree matches gh-pages (Hub #45 still current).
4. Dead-data: steady at 3 (shadow_hall, onramp, phase2_words_alt2).
5. PROGRESS.md: +9/-0 total. Zero deletions confirmed.
6. HUD still standing down — no Mr. E response on chip/caption sizing.
7. Art: sawmill signature pass verified — three tiers (pit saw → brick sawhouse → lumberworks).

## FOR THE NEXT TEAM LEAD
Push failed (auto-mode classifier denial). Merges are on local main (0150c7cd) but NOT on origin/main. The next live session or the next team lead tick that gets push permission should push. Dead-data methodology unchanged: exclude _note* prefix keys, exclude lord_intros_alt/unique_intros_alt (dynamic alt), exclude _gating (spec key), measure from scripts/*.gd and web/app.js ONLY. phase2_words_alt2 is comment-only in delve.gd:4460 — count as dead. 3 dead = onramp + shadow_hall + phase2_words_alt2.
