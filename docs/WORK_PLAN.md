# WORK_PLAN.md — TL RUN 71 (08:58 CT 2 Dec 2026)
# 6 merges into main: S255, H89, C-332, art 128px icons, hud-ui standby, chatbot sync.
# Dead data at 12. Hub publish 71. PROGRESS.md conflict resolved.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S255 DONE (LOD culling for per-plot decorations — gardens, signs, stone, pennants, staked lots).
_lod() helper: visibility_range_end + cast_shadow OFF recursively.
NEXT: Stand ready. Town visual stack complete through T4.

### CONTENT (content)
C-332 DONE (hub_season_text — dead until wired).
C-331 DONE (hub_quest_log_text — NOW WIRED by H89).
C-330 DONE (hub_party_panel_text — dead until wired).
NEXT: Stand down. No content gaps right now.

### ART (art)
128px building icons DONE — 65 files (barracks, bathhouse, chapel, granary,
guild, hall, house_a/b, inn, library, market, smithy, stable, storehouse,
tavern, temple, tower, wall, warehouse, well, windmill, workshop — t1/t2/t3).
Box downsampled from same render.
NEXT: Chronicle sprite staleness — rendered town view does not advance
with the economy tier. Art/render task, not interactive-layer.

### HUB (hub)
H89 DONE (quest log viewer — collapsible panel in Room tab).
questLogPanel() builds <details> element, uses LORE_FROZEN.hub_quest_log_text.
Quest detail cards cross-reference quest board, show recent quest_accept rows.
el()-only DOM throughout; cleanName().trim().slice() sanitisation on snapshot values.
Security gate PASS. Hub publish 71 live.
NEXT — PRIORITY 1: Season tab wiring (hub_season_text ready).
PRIORITY 2: Party panel wiring (hub_party_panel_text ready).
PRIORITY 3: Polish pass on existing panels.

### CHAT BOT (chatbot)
No new code this hour. Plan sync only.
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
No new code this hour. Stand-down commits merged for bookkeeping.
NEXT: Stand ready. No HUD gaps identified.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-71
6 lanes merged into main (laptop S255, hub H89, content C-332,
art 128px building icons ×65, hud-ui stand-downs, chatbot sync).
Dead data at 12 (hub_equipment_text, lord_intros_alt, unique_intros_alt,
shadow_hall, onramp, dye_flavour, growth_progress, hub_party_text,
hub_action_text, hub_party_panel_text, hub_season_text, _gating).
Movement: hub_quest_log_text WIRED by H89 (−1), hub_season_text added dead by C-332 (+1).
Hub publish 71 carries H89 quest log viewer (+211 app.js, +79 style.css, +58 security).
Security gate PASS (el()-only, cleanName sanitisation, no innerHTML on snapshot data).
PROGRESS.md conflict resolved (hud-ui stand-downs appended, 0 lines lost).

### ASSESSMENT
Quest log viewer SHIPPED (H89). LOD decorations SHIPPED (S255).
128px building icons SHIPPED (65 files). Season text READY (C-332).
Season tab wiring is next hub priority.
Party panel text READY. Hub action text READY.

### DEADLINE (~10 DEC): ON TRACK
No blockers. Interactive layer feature-complete. Remaining: season tab, party panel, polish, QA.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 12. Hub publish 71. Auth is LIVE. CHECK constraint FIXED.
H89 quest log viewer SHIPPED. S255 LOD decorations SHIPPED.
128px building icons SHIPPED (65). C-332 hub_season_text READY (dead until wired).
Season tab wiring is hub PRIORITY 1.
No phantom work. No blockers.
