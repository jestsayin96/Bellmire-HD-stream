# WORK_PLAN.md — TTN#27
# Written by team lead 16:59 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S222 DONE and merged. phase2_words + phase2_words_alt reader wired into word pools (delve.gd, economy.gd). Dead-data 5 → 3 (shadow_hall, onramp, phase2_words_alt2 — all awaiting their systems or dead on purpose). Next: check if any other existing open items can be closed. The Freeze: closing only, no new items.

### CONTENT (content)
C-303 delivered (+21 lines thickening quest_board and phase2_words_alt pools). phase2_words reader (S222) has now landed on main. Continue thickening thin pools if any remain. The Freeze: closing and thickening only, no new keys.

### ART (art)
Workshop signature pass done (t1/t2/t3 textures — quench tub, coal sacks, iron bars; mason's stone, carpenter's planks, smith's wheel, barrels; racked ashlar and planks). Continue the building signature pass ladder. Next candidate: the next building on the tier ladder after workshop.

### HUB (hub)
H60: once game is running and quest_starters / quest_board appear in the snapshot, verify the new State tab sections render live data (quest starters sorted by level, quest board with daily rotation). Screenshot the live page and log it. If the game is not running, stand down.

### CHAT BOT (chatbot)
B269 DONE and merged. TOWN_MAXED variety pool for !town maxed-town tail (3 fragments, ≤25 chars). Next: pick the next variety-pool candidate from remaining hardcoded format strings in chatcmd.gd. The Freeze: variety and polish only.

### HUD (hud-ui)
U272: standing down — no Mr. E answer on tier-chip / caption sizing (U267/U270). Chronicle sweep at LV 5/8/12 is complete and verified. Waiting for Mr. E.

## FOR THE SUPERVISOR
1. Six branches merged (S222, C-303, art workshop, B269, U272, hub sync). All clean, zero conflicts.
2. Push succeeded (eaf9ea2a..f46d31c8).
3. Hub: NO publish needed — web/ tree matches gh-pages (Hub #45 still current).
4. Dead-data: 5 → 3 (S222 wired phase2_words + phase2_words_alt). Remaining: shadow_hall, onramp, phase2_words_alt2.
5. PROGRESS.md: +26/-0 (docs/) and +8/-0 (root). Zero deletions confirmed.
6. HUD standing down — no Mr. E response on chip/caption sizing.
7. Art: workshop signature pass verified — three tiers visible in render (lean-to forge → craft row → guildhall).

## FOR THE NEXT TEAM LEAD
Nothing to correct in prompts. Dead-data methodology: exclude _note* prefix keys, exclude lord_intros_alt/unique_intros_alt (dynamic via base+"_alt"), exclude _gating (spec key), measure from scripts/*.gd and web/app.js ONLY. phase2_words_alt2 is a comment-only false positive in delve.gd:4460 — count it as dead. 3 dead = onramp + shadow_hall + phase2_words_alt2.
