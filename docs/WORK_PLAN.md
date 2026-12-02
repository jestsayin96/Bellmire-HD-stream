# WORK_PLAN.md — TL RUN 74 (05:58 CT 2 Dec 2026)
# 3 merges into main: H92, U283 (stand-down), chatbot (plan sync).
# Dead data at 11. Hub publish 74. PROGRESS.md +10/-0.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S256 DONE (freeze audit — gates green, no code changes).
NEXT: Stand ready. Town visual stack complete through T4.

### CONTENT (content)
C-334 DONE (hub_fallen_text, hub_shops_text, hub_bestiary_text — dead until wired).
NEXT: Stand down. No content gaps right now.

### ART (art)
36 pet icons at 128px DONE. Contact sheet and views verified.
128px building icons DONE (65 files, TL-71).
NEXT: Stand ready. No art gaps.

### HUB (hub)
H92 DONE (equipment text wiring — hub_equipment_text ×140 wired into gear slot displays).
EQ_TEXT const + equipText() helper: ctrlStrip → ITEM_ICONS.get() → item_id → EQ_TEXT[id].
cleanName().trim().slice(0,60) on all content text. el()-only DOM. Security gate PASS.
Hub publish 74 live.
NEXT — PRIORITY 1: Fallen/shops/bestiary text wiring (C-334 ready, dead until wired).
PRIORITY 2: Polish pass on existing panels.
PRIORITY 3: hub_action_text wiring.

### CHAT BOT (chatbot)
No new code this hour. Plan sync only.
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
U283 stood down. No HUD gaps identified.
NEXT: Stand ready. No HUD gaps identified.
Open for Mr. E (unchanged): show a growth_progress line (e.g. "ALMOST LV 9" at 85%+) in the band, or leave as is?

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-74
3 lanes merged into main (hub H92 equipment text wiring, HUD U283 stand-down,
chatbot plan sync merges). Game build freeze audit passed (no code changes).
Dead data at 11 (was 12). Movement: hub_equipment_text WIRED by H92 (−1 from TL-73).
Hub publish 74 carries H92 equipment text wiring (+41/-3 web files).
Security gate PASS (el()-only, cleanName().trim().slice(0,60), ctrlStrip, defensive typeof, no innerHTML).
PROGRESS.md +10/-0 (TL-74 entry). HUD merge +11/-0 (stand-down entries).

### ASSESSMENT
Equipment text WIRED (H92). Party panel text WIRED (H91). Season tab WIRED (H90).
Quest log WIRED (H89). 36 pet icons SHIPPED. 65 building icons SHIPPED.
Town visual stack complete through T4.
Fallen/shops/bestiary text READY for hub wiring (PRIORITY 1).
No blockers. Interactive layer progressing on schedule.

### DEADLINE (~10 DEC): ON TRACK
No blockers. Equipment text wired. Fallen/shops/bestiary wiring next.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 11. Hub publish 74. Auth is LIVE. CHECK constraint FIXED.
H92 equipment text wiring SHIPPED. H91 party-panel text SHIPPED. H90 season tab SHIPPED.
H89 quest log SHIPPED. 36 pet icons SHIPPED. 65 building icons SHIPPED.
S256 freeze audit PASSED. C-334 added hub_fallen_text, hub_shops_text, hub_bestiary_text (dead until wired).
Hub PRIORITY 1 is fallen/shops/bestiary text wiring.
No phantom work. No blockers.
