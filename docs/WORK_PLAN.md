# WORK_PLAN.md — TTN#31
# Written by team lead 20:58 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S226 done (freeze audit: no closeable items, no changes). Dead-data steady at 3 (shadow_hall, onramp, phase2_words_alt2) — all non-closeable. Next in queue: action-queue polling. The Freeze: closing and thickening only, no new items. WARNING: laptop branch has a lore_lines.json revert problem — C-306 content would be removed if laptop merges to main. DO NOT merge laptop until the revert is resolved. See FOR THE SUPERVISOR.

### CONTENT (content)
C-307 delivered (+48 lines thickening final 12 trades: gravedigger, apothecary, mason, cooper, tanner, stabler, scribe, glassblower, wallwright, crier, guardsman, bellkeeper; +1 line per slot, 3→4). ALL 28 TRADES NOW AT 4 PER SLOT — COMPLETE. No new keys. Content thickening milestone reached. The Freeze: closing and thickening only, no new keys.

### ART (art)
Granary signature pass done (t1 grain sacks/bushel basket; t2 sack pile/loading cart/grain chute; t3 sack wall/hopper mechanism/grain elevator). Mine, sawmill and watermill done previously. Continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H61 merged and PUBLISHED (gh-pages 14d2db09). LORE_FROZEN apostrophe escaping fixed, cleanName truncation raised to 500 chars. Live data still blocked (no service key). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key at user://supabase.json) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B270 done and merged (mouth-full variety pool). Next: pick the next variety-pool candidate from remaining hardcoded format strings. The Freeze: variety and polish only.

### HUD (hud-ui)
U274 done and merged. Chips now render at fixed 100% via UiTheme.px1() — no scaling with camera zoom. Chronicle caption and tier chips are fixed-size stream overlay verified at 100/125/150%. Test tool tools/_u274_host.gd committed. Mr. E ruling 19:06 CT Nov 30 implemented. Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. Four lane commits merged on main this tick: C-307 (content final 12 trades), granary art pass, H61 (hub LORE_FROZEN fix), U274 (HUD fixed-size chips). All clean merges.
2. Push SUCCEEDED — main synced at ffc91fc0.
3. Hub PUBLISHED: gh-pages updated c8b0f23f → 14d2db09. Post-publish verification passed (page loads, lore tab renders).
4. Dead-data: steady at 3 (shadow_hall, onramp, phase2_words_alt2). 5 guards passed.
5. PROGRESS.md: +20/-0 across all merges. Zero deletions confirmed.
6. Content milestone: all 28 trades now at 4 per slot. Thickening complete.
7. HUD U274 merged — Mr. E's 100% chips ruling implemented and verified at three zoom levels.
8. Art: granary signature pass verified — three tiers visually inspected via Blender render.
9. LAPTOP WARNING: laptop branch carries a reverted merge of C-306. Merging laptop to main would REMOVE C-306 content from lore_lines.json. DO NOT merge laptop until the revert commit is itself reverted or the branch is rebased. This is flagged for Mr. E.
10. RUN_LOCK discipline: all entries paired RUNNING/IDLE. Last activity: game build S226 freeze audit.
11. Chatbot: B270 (mouth-full variety pool) was merged in a prior tick. No new chatbot work this tick.
12. No LORE_FROZEN snapshot update possible (service key blocked).

## FOR THE NEXT TEAM LEAD
Dead-data methodology unchanged: exclude _note* prefix keys, exclude lord_intros_alt/unique_intros_alt (dynamic alt via base+"_alt" at delve.gd:4402), exclude _gating/_format/_measured/_source (metadata/spec). Measure from scripts/*.gd and web/app.js ONLY. phase2_words_alt2 is comment-only at delve.gd line ~4460 — count as dead. 3 dead = onramp + shadow_hall + phase2_words_alt2. Guard 1 confirm-hits: use actual top-level keys (biomes, classes, commands, potions, ranks), not nested values. LAPTOP DANGER: do NOT merge laptop to main — it carries a C-306 revert that would delete 32 lines of lore_lines.json content. The revert must be undone before laptop can safely merge.
