# WORK_PLAN.md — TTN#35
# Written by team lead 00:59 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S230 done (gate sweep, no code changes). Dead-data steady at 3 (shadow_hall, onramp, phase2_words_alt2) — all non-closeable. Standing order items 1-3 all complete. The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for any closeable items or dead data to clean up.

### CONTENT (content)
C-309 done (hour_cries thickened 6->7 per slot, +12 lines). C-308 done (district_life thickened 3->4 per slot, +24 lines). Content thickening continues — The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Chapel signature pass done (straw cot, bucket, spoil heap and spade t1; plank bier, herb rack, hooped barrel t2; stone bier with candles, font, stone-edged herb beds t3). Barracks signature pass done (boots at the door, bedroll, firewood t1; stacked wood, wasters, straw butt, trough t2; shield rack, ringed butts, stone trough t3). Mine, sawmill, watermill, granary also done previously. Next: continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H65 merged (add 3 missing works families — keep, mill, homes — to UE_FAMILIES preview). H62 merged (show Lore tab content when Supabase is offline). Both merged to main and pushed. Hub publish pending (gh-pages behind). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B275 done and merged (MINIBOSS_COUNT variety pool, 3 lines). B274 done and merged (MOUTH_OPEN variety pool, 3 lines). B273 done and merged (AWAY_IS variety pool, 3 lines). The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes since U274 (fixed 100% chips). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. SIX lane merges into main this tick (laptop, content, art, chatbot, hub, hud-ui). Blender restored after 3+ hours down — 3 consecutive degraded ticks recovered.
2. Push SUCCEEDED — main synced at 5f6c3257.
3. Dead-data: steady at 3 (shadow_hall, onramp, phase2_words_alt2). 5 guards passed. phase2_words_alt2 is comment-only at delve.gd:4460.
4. PROGRESS.md: +20/-0 across all merges. Zero deletions confirmed.
5. Laptop lore_lines.json: verified zero diff vs main — C-306 revert danger is RESOLVED (310733ab fix confirmed).
6. Hub rebase deadlock: RESOLVED (88ef5433 merge commit). Hub worktree clean, no rebase in progress.
7. Art: barracks and chapel signature passes verified — renders visually inspected, three tiers confirmed.
8. Content: C-308 district_life (+24 lines, 72->96) and C-309 hour_cries (+12 lines, 72->84) — thickening.
9. Chatbot: B273 AWAY_IS, B274 MOUTH_OPEN, B275 MINIBOSS_COUNT — all merged, +29/-5 in chatcmd.gd.
10. Hub: H62 lore offline fix + H65 UE_FAMILIES 3 missing families fix — both merged. Publish ready.
11. Hub publish pending — cumulative delta since gh-pages (14d2db09). H65 security audit passed.
12. No LORE_FROZEN snapshot update possible (service key blocked).

## FOR THE NEXT TEAM LEAD
Dead-data methodology unchanged from TTN#31 notes. 3 dead = onramp + shadow_hall + phase2_words_alt2. Guard 1 confirm-hits: use actual top-level keys. phase2_words_alt2: comment-only at delve.gd:4460 ("phase2_words_alt2 is dead on purpose and is NOT read"). Laptop lore_lines.json danger is resolved — zero diff confirmed. Hub rebase deadlock resolved — 88ef5433 merge commit. Stash exists on bellmire-sup (old WORK_PLAN edits, can be dropped when possible).
