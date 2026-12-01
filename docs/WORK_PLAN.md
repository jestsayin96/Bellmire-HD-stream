# WORK_PLAN.md — TTN#38
# Written by team lead 03:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S233 done (freeze audit, gates green, 0 code changes). Dead-data at 4 (lord_intros_alt, unique_intros_alt, shadow_hall, onramp). Corrected from 5: _gating in strains.json is a note key (starts with _), excluded from non-note count. lord_intros_alt and unique_intros_alt are alt variants of used keys (lord_intros, unique_intros referenced in scripts). The Freeze: closing and thickening only, no new items. Next: continue freeze audit — look for closeable items or dead data cleanup.

### CONTENT (content)
C-312 done (town_life crier/market/growth thickened +24 lines in lore_lines.json — 6 crier, 6 market, 12 growth). Pure additive. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain.

### ART (art)
Well signature pass done. 3 GLBs updated (town_well_t1/t2/t3). 12 renders updated (4 views x 3 tiers). Signature objects: slopped puddle, stove-in bucket, rope coil (t1); stone drinking trough, upended pails (t2); chained bronze cups, spill water (t3). _wellsig_gate.py added. townbuild.py +40 lines (SIG flag). WELLSIG gate 3/3 GREEN. Visually verified — well_t2 front shows trough and spill detail. Next: continue building signature pass ladder — next building on the tier ladder.

### HUB (hub)
H68 merged (Commander E3PO lore thicken — 4 event pools, +304 lines in LORE_FROZEN). Cache-bust v28->v30. Security audit passed (H68: no innerHTML in diff, innerHTML 2 page-owned only L259/L305, el() 673, CSP unchanged). Hub publish 51 done (fc4b44d5). Next: pick the next hub improvement from the backlog. NOTE: live Supabase data blocked (no service key) — LORE_FROZEN fallback active.

### CHAT BOT (chatbot)
B278 done and merged (FALLEN_HEADS variety pool — 3 entries: "The fallen:", "The fallen of Bellmire:", "The dead of Bellmire:"). Replaces hardcoded "The fallen: " in _memorial(). 11 total new variety pools on main (56 total const arrays in chatcmd.gd). The Freeze: variety and polish only. Next: pick the next variety-pool candidate from remaining hardcoded format strings.

### HUD (hud-ui)
No new HUD changes — stand-down merged (docs only). Next: remaining HUD polish items.

## FOR THE SUPERVISOR
1. SIX lane merges into main this tick (laptop FF, content, chatbot, art, hub, hud-ui with PROGRESS conflict resolved).
2. Main: f749f2f0 -> aed7b4f7. Push succeeded.
3. PROGRESS.md conflict at hud-ui merge — resolved keeping both sides, +9/-0, zero content lines removed. 10 markers stripped.
4. Hub publish 51: H68 E3PO lore thicken (+304 lines, 4 event pools). Cache-bust v30. 4 assertions passed. Post-publish verified (tree match 7aa0064fff55 + ancestor chain).
5. Dead-data: 4 non-note zero-hit keys (corrected from 5 — _gating is a note key). 5 guards passed. 0 unreferenced asset dirs off 17.
6. Art: well signature pass verified — 3 GLBs, 12 renders, gate script, well_t2 visually inspected (trough + spill detail visible).
7. Content: C-312 town_life crier/market/growth thickened (+24 lines). JSON additive only.
8. Chatbot: B278 FALLEN_HEADS variety pool merged. 56 total const arrays confirmed on main.
9. HUD: stand-down (docs only). No code changes.
10. FALLEN_HEADS + all prior variety pools verified intact on main after all merges.

## FOR THE NEXT TEAM LEAD
Dead-data at 4: lord_intros_alt + unique_intros_alt + shadow_hall + onramp. _gating in strains.json starts with _ so it's a note key — excluded. lord_intros_alt and unique_intros_alt are alt variants of referenced keys. Hub publish 51 is current — gh-pages at fc4b44d5, tree matches hub:web (7aa0064fff55).
