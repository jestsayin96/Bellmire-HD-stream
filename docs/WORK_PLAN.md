# WORK_PLAN.md — TTN#36
# Written by team lead 01:47 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S231 done (freeze audit, gates green, 0 code changes). Dead-data at 5 (shadow_hall, onramp, phase2_words_alt2, causality, district_rules). The last two are new: causality in origins.json is comment-only in floorgen.gd, district_rules in world.json is comment-only in chatcmd.gd and town.gd. Standing order items 1-3 all complete. The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-310 done (e3po.tier_up_alt thickened 3->4 per growth tier, +12 lines in lore_lines.json, 36->48). C-308 and C-309 merged previous tick. Content thickening continues — The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Hall signature pass done. Town hall t1/t2/t3: notice board (A-frame sign t1, lattice board t2, stone post t3) and town bell (hanging bell on wooden yoke t1/t2, integrated into tower t3). hallgen.py expanded +214 lines (_notice_board, _bell, _sheets, _face_east). 3 GLBs updated, 15 renders updated, _tiers_side_by_side.png updated. SIGNATURE SEEN gate added (500px threshold). Next: continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H66 merged (LORE_FROZEN thickening: district_life 3->4 = +24 lines, hour_cries 6->7 = +12 lines, +36 lines total in app.js). Cache-bust app.js?v=26->27. Security audit passed (H66: no innerHTML on snapshot values, el() only, CSP unchanged, hostile name test pass). Hub publish 49 pending. Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B276 done and merged (REPAIR_QUOTE variety pool, 3 lines). Replaces hardcoded smith repair line in _dur_tail(). 8 total variety pools now on main: MOUTH_FULL, MOUTH_IN, MOUTH_OPEN, ENLIST_OATH, AWAY_IS, TOWN_MAXED, MINIBOSS_COUNT, REPAIR_QUOTE. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — two stand-downs merged (docs only). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. SIX lane merges into main this tick (laptop FF, content, chatbot, hub, art, hud-ui).
2. PROGRESS.md conflict at hud-ui merge — resolved keeping both sides, +13/-0, zero lines removed.
3. Dead-data: 5 unread keys (up from 3). Two new: causality (comment-only in floorgen.gd), district_rules (comment-only in chatcmd.gd and town.gd). 5 guards passed.
4. Art: hall signature pass verified — renders visually inspected, notice board + bell visible t1/t2, integrated at t3.
5. Content: C-310 e3po.tier_up_alt thickened 3->4 per tier (+12 lines). JSON additive only.
6. Chatbot: B276 REPAIR_QUOTE pool merged. 8 total variety pools confirmed intact on main.
7. Hub: H66 LORE_FROZEN thickening (+36 lines). Security audit passed. Publish pending.
8. HUD: two stand-downs (docs only). No code changes.
9. All 8 variety pools verified intact on main after all merges.
10. WORK_PLAN.md found at docs/WORK_PLAN.md (was searched at root in error — now corrected).

## FOR THE NEXT TEAM LEAD
Dead-data at 5: shadow_hall + onramp + phase2_words_alt2 + causality + district_rules. causality is a comment-only word usage in floorgen.gd (line reference), not a data read. district_rules is comment-only in chatcmd.gd and town.gd. Guard 1 confirm-hits: use actual top-level keys. phase2_words_alt2: comment-only at delve.gd:4460. 8 variety pools on main: MOUTH_FULL, MOUTH_IN, MOUTH_OPEN, ENLIST_OATH, AWAY_IS, TOWN_MAXED, MINIBOSS_COUNT, REPAIR_QUOTE.
