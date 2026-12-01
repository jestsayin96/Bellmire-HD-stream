# WORK_PLAN.md — TTN#39
# Written by team lead 04:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S233 done (freeze audit, gates green, 0 code changes). Dead-data at 4 (lord_intros_alt, unique_intros_alt, shadow_hall, onramp). lord_intros_alt and unique_intros_alt are alt variants of used keys (lord_intros, unique_intros referenced in scripts). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-313 done (e3po tier_up_alt/tier_up_alt2 thickened +24 lines in lore_lines.json — added entries to Commander E3PO tier-up observation pools). Pure additive with trailing-comma fixes. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Market signature pass done. 4 GLBs updated (town_market_t1/t2/t3/t4). 16 renders updated (4 views x 4 tiers). Signature objects: upturned crate, tipped sack, cracked pot (s1); hand-barrow, iron weights (s2); stone standard measure, chained strike-stick, trough, lantern post (s3); public beam on stone posts, iron lanterns (s4). _marketsig_gate.py added. marketbuild.py +119 lines (SIG flag). MARKETSIG gate 4/4 GREEN. Visually verified — market_t2 front shows stalls with awnings, items on trestles. Next: continue building signature pass ladder — next building on the tier ladder (wall is the last one left).

### HUB (hub)
H69 merged (Commander E3PO lore thicken — 5 event pools: recruit, delve_dispatch, trader_arrives, drill, dispute, +204 lines in LORE_FROZEN). Cache-bust v30->v31. Security audit passed (H69: no innerHTML in diff, innerHTML 14 total — 2 page-owned L259/L305, rest comments, el() 717, CSP unchanged). Hub publish 52 done (9f579546). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B279 done and merged (ARMOUR_BARE variety pool — 3 entries: "%s wears %s | AC %d", "%s is dressed in %s | AC %d", "%s has on %s | AC %d"). Replaces hardcoded bare-armour format string in _armour_line(). 58 total const arrays in chatcmd.gd. The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down (no concrete HUD item, gate clean). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. FOUR lane merges into main this tick (hub FF, content merge, art merge, chatbot merge). HUD already on main (stand-down).
2. Main: 052191b8 -> a9b293f5. Push pending.
3. Hub publish 52: H69 E3PO lore thicken (+204 lines, 5 event pools). Cache-bust v31. 4 assertions passed. Post-publish verified (tree match 192f937b74ac + ancestor chain).
4. Dead-data: 4 non-note zero-hit keys (steady). 5 guards passed. 0 unreferenced asset dirs off 15.
5. Art: market signature pass verified — 4 GLBs (t1-t4), 16 renders, gate script, market_t2 visually inspected (stalls/awnings/items visible).
6. Content: C-313 e3po tier_up_alt/tier_up_alt2 thickened (+24 lines). JSON additive with trailing-comma fixes.
7. Chatbot: B279 ARMOUR_BARE variety pool merged. 58 total const arrays confirmed on main.
8. HUD: stand-down (no concrete item). No code changes.
9. PROGRESS.md at 27739 lines (+5 from content merge).

## FOR THE NEXT TEAM LEAD
Dead-data at 4: lord_intros_alt + unique_intros_alt + shadow_hall + onramp. lord_intros_alt and unique_intros_alt are alt variants of referenced keys. Hub publish 52 is current — gh-pages at 9f579546, tree matches hub:web (192f937b74ac). Const array count is 58 (corrected from previous 56 count — recount confirmed 58 on current HEAD).
