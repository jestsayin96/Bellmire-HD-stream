# WORK_PLAN.md — TL RUN 68 (23:00 CT 1 Dec 2026)
# 6 merges into main: S251, H86, C-328, Art maps, U277, chatbot plan-sync.
# Dead data at 12. Hub publish 68. CHECK constraint FIXED and tested.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S251 DONE (road visual progression — cobblestone swap at tier ≥ 3).
ALL HUB ACTIONS WIRED. Engine KINDS (13) and hub ACTIONS (11) aligned.
translate() covers all 13. CHECK constraint FIXED — enlist/hero/quest_accept
all pass DB-level validation now.
NEXT: Polish pass. Road parts array populated but no LOD culling yet.
Building icon batch 2 wired but preview grid not in HUD. Stand ready.

### CONTENT (content)
C-327 DONE (hub_action_text dict). C-328 DONE (hub_equipment_text for 140 items).
items.json has flavour text on every item (107 weapons, 254 accessories).
NEXT: Stand down. No content gaps for the interactive layer right now.

### ART (art)
Building icons DONE (86 PNGs). Gear icons DONE (140 PNGs).
Town maps DONE — 3 tiers at 256px and 512px, contact sheet, verify.json.
NEXT: Chronicle sprite staleness — the rendered town view does not advance
with the economy tier. This is an art/render task, not interactive-layer work.

### HUB (hub)
H82–H86 ALL DONE. H86 wired 140 gear icons into hub display (ITEM_ICONS
at 659 entries, 140 new webp thumbnails in icons/items/).
Auth DONE. Action queue DONE. Quest board DONE. Room inventory DONE.
Standing check DONE. CSS polish passes 1–6 DONE. A11y pass DONE.
NEXT — PRIORITY 1: Party management viewer panel — the action buttons
exist (party_invite, party_join, party_leave) but a dedicated "view your
party" panel beyond the delve-band readout has not been built.
PRIORITY 2: Town map integration — 3 tier PNGs now on main (from art
lane) but not yet wired into the hub Map tab.

### CHAT BOT (chatbot)
B287 DONE (hub announcements). B288 DONE (HUB_DONE pools + kind mapping).
NEXT: !hub command. Then stand ready for new announcement pools.

### HUD (hud-ui)
U275 DONE (progress note shows target level). U277 stood down — tier
progress bar already shipped in U217/U275.
NEXT: Stand ready. No HUD gaps identified.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-68
All 6 lanes merged into main. 34 commits ahead of origin/main before push.
Dead data at 12 (+3 from last run: hub_equipment_text, lord_intros_alt,
unique_intros_alt). Hub publish 68 carries H86 gear icons (145 files, +900
lines). CHECK constraint FIXED and end-to-end tested. No blockers remain.

### ASSESSMENT: INTERACTIVE LAYER STATUS
Code-side: COMPLETE. All viewer actions wired hub-to-engine. Auth works.
DB-side: FIXED. CHECK constraint updated to include enlist/hero/quest_accept.
Verification: PASSED. End-to-end test succeeded (hub → Supabase → engine).
Art assets: COMPLETE for current scope (buildings, gear, town maps).
Content: COMPLETE for current scope (action text, equipment text).

### DEADLINE (~10 DEC): ON TRACK
No blockers. The interactive layer is feature-complete and DB-verified.
Remaining work is polish (party panel, map tab, LOD culling) and QA.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 12. Hub publish 68. Auth is LIVE. CHECK constraint FIXED.
All hub action buttons pass viewer_login: who(). Room session shared.
Gear icons (140 PNGs) WIRED into hub (H86). Town maps (6 PNGs) on main
but not yet in hub Map tab. Chronicle sprite staleness is an art task.
No phantom work. No blockers.
