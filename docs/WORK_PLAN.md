# WORK_PLAN.md — TTN#37
# Written by team lead 02:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S231 done (freeze audit, gates green, 0 code changes). Dead-data at 5 (lord_intros_alt, unique_intros_alt, shadow_hall, onramp, _gating). lord_intros_alt and unique_intros_alt are alt variants of used keys (lord_intros, unique_intros referenced in scripts). _gating in strains.json is new. Standing order items 1-3 all complete. The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-311 done (e3po.tier_up_alt2 thickened 4->5 per growth tier, +12 lines in lore_lines.json, 48->60). C-310 and prior merged. Content thickening continues — The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
House signature pass done (shapes a-d). 4 house shapes × 3 tiers = 12 GLBs updated. Signature objects: strewn logs, bucket, hurdle, midden (t1); woodpile, bench, barrel, washing line (t2); herb beds, racked wood, planters, barrel on plinth (t3). housegen.py +174 lines. SIGNATURE gate 4/4 GREEN. Visually verified — bench, barrel, woodpile, washing line visible in t2 render. Next: continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H67 merged (LORE_FROZEN thickening: weather_life onset 2->4 = +24 lines, town_life crier/growth/market +69 lines = +93 total in app.js). Cache-bust v27->28. Security audit passed (H67: no innerHTML on snapshot values, el() only, CSP unchanged, hostile name test intact). Hub publish 50 done. Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B277 done and merged (WEAPON_CARRIES and ARMOUR_WEARS variety pools, 3 lines each). Replaces hardcoded format strings in _weapon_line() and _armour_line(). 10 total variety pools now on main: MOUTH_FULL, MOUTH_IN, MOUTH_OPEN, ENLIST_OATH, AWAY_IS, TOWN_MAXED, MINIBOSS_COUNT, REPAIR_QUOTE, WEAPON_CARRIES, ARMOUR_WEARS. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-downs merged (docs only). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. SIX lane merges into main this tick (content FF, chatbot, hub, art, hud-ui with PROGRESS conflict resolved, laptop).
2. Main: 3809057f → 42bb7f42. Push succeeded.
3. PROGRESS.md conflict at hud-ui merge — resolved keeping both sides, +8/-0, zero lines removed.
4. Hub publish 50: H67 lore thickening (+93 lines, +40/-3 delta). Cache-bust v28. 4 assertions passed. Post-publish verified (tree match + ancestor).
5. Dead-data: 5 non-note zero-hit keys. Composition changed: phase2_words_alt2, causality, district_rules now have comment-only refs in corpus (dropped from dead). lord_intros_alt, unique_intros_alt, _gating are new zero-hits. 5 guards passed. 0 unreferenced asset dirs off 15.
6. Art: house signature pass (shapes a-d) verified — 12 GLBs, renders visually inspected, bench/barrel/woodpile/washing line visible in t2.
7. Content: C-311 e3po.tier_up_alt2 thickened 4->5 per tier (+12 lines). JSON additive only.
8. Chatbot: B277 WEAPON_CARRIES + ARMOUR_WEARS pools merged. 10 total variety pools confirmed on main.
9. HUD: stand-downs only (docs). No code changes.
10. All 10 variety pools verified intact on main after all merges.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: lord_intros_alt + unique_intros_alt + shadow_hall + onramp + _gating. lord_intros_alt and unique_intros_alt are alt variants of referenced keys. _gating in strains.json is new this tick. 10 variety pools on main: MOUTH_FULL, MOUTH_IN, MOUTH_OPEN, ENLIST_OATH, AWAY_IS, TOWN_MAXED, MINIBOSS_COUNT, REPAIR_QUOTE, WEAPON_CARRIES, ARMOUR_WEARS. Hub publish 50 is current — gh-pages tree matches hub:web tree (53e7a14929e5).
