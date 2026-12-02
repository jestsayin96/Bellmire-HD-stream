# WORK_PLAN.md — TL RUN 70 (01:58 CT 2 Dec 2026)
# 4 merges into main: S254, H88, C-330/C-331, art potion+mine icons.
# Dead data at 11. Hub publish 70. PROGRESS.md +N/-0.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S254 DONE (LOD culling for road strips and street lanterns).
visibility_range_end=140 on lantern meshes, 240 on roads. cast_shadow OFF.
OmniLight3D distance_fade (begin=50, length=10). Performance pass.
NEXT: Stand ready. Town visual stack complete through T4.

### CONTENT (content)
C-331 DONE (hub_quest_log_text — dead until wired).
C-330 DONE (hub_party_panel_text — dead until wired).
NEXT: Stand down. No content gaps right now.

### ART (art)
Potion icons DONE — 232 named potions at 128px in assets/ and web/.
Mine icons T1/T2 lifted (luminance adjustments).
potionicons.py tool added. Tier sheets and report in renders/art/.
NEXT: Chronicle sprite staleness — rendered town view does not advance
with the economy tier. Art/render task, not interactive-layer.

### HUB (hub)
H88 DONE (town map integration — Map tab with MAP_TIERS, mapTierIndex(),
renderMap()). C-329 hub_map_text wired. 3 tier PNGs displayed.
el()-only DOM throughout; no innerHTML on snapshot data.
NEXT — PRIORITY 1: Quest log viewer — history/detail view of past quests.
PRIORITY 2: Polish pass on existing panels.

### CHAT BOT (chatbot)
No new commits this hour. B288 DONE (HUB_DONE pools).
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
No new commits this hour. U275/U277 DONE.
NEXT: Stand ready. No HUD gaps identified.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-70
4 lanes merged into main (laptop S254, hub H88, content C-330/C-331,
art potion icons 232 + mine icon lifts).
Dead data at 11 (hub_equipment_text, lord_intros_alt, unique_intros_alt,
shadow_hall, onramp, dye_flavour, growth_progress, hub_party_text,
hub_action_text, hub_party_panel_text, hub_quest_log_text).
Hub publish 70 carries H88 town map integration (+230/-6 in web/).
Security gate PASS (el() 805, innerHTML 2 page-owned, eval 0, CSP strict).

### ASSESSMENT
Town map tab SHIPPED (H88). LOD culling SHIPPED (S254).
Potion icons SHIPPED (232). Mine icons lifted.
Quest log viewer is next hub priority.
Party panel text and quest log text are READY (dead until wired).

### DEADLINE (~10 DEC): ON TRACK
No blockers. Interactive layer feature-complete. Remaining: quest log, polish, QA.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 11. Hub publish 70. Auth is LIVE. CHECK constraint FIXED.
H88 town map tab SHIPPED. S254 LOD culling SHIPPED.
232 potion icons SHIPPED. C-330/C-331 party panel + quest log text READY.
Quest log viewer is hub PRIORITY 1.
No phantom work. No blockers. Main ahead of origin/main — push is supervisor's.
