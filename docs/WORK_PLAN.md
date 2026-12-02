# WORK_PLAN.md — TL RUN 80 (09:58 CT 2 Dec 2026)
# H96 merged (CSS polish — night-watch gaps, district/season/room overrides).
# S261 merged (freeze audit gates green). C-336 merged (restore 3 hub text keys).
# Art restore merged (docs/art 161 + tools/art 290 lost in TL-73).
# Hub publish 78. Dead data at 19 (expanded audit, was 9).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S261 DONE (freeze audit gates green, stand ready).
MERGED into main this run. Town visual stack complete through T4.
NEXT: Stand ready. Resume normal game build operations.

### CONTENT (content)
C-336 DONE: restored hub_fallen_text, hub_shops_text, hub_bestiary_text
dropped by S260 source restore. All 3 keys read by hub app.js via LORE_FROZEN.
MERGED into main this run.
NEXT: Stand ready. No content gaps.

### ART (art)
RESTORE DONE: docs/art (161 files) and tools/art (290 generators) lost in TL-73 merge.
+135,167 insertions. MERGED into main this run.
NEXT: Stand ready. No art gaps.

### HUB (hub)
H96 DONE: CSS polish pass 2 — night-watch overrides for dl- (district life),
sea- (season), room-/rinv- (My Room) sections. --serif and --ink-faint tokens.
var(--accent) → var(--teal) in shop/season. Tab indent fix. Cache bust v31→v32.
el()-only DOM. Security gate PASS. Hub publish 78 live.
NEXT: Continue polish pass on existing panels.

### CHAT BOT (chatbot)
No new code. Merge-only commits (plan syncs).
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
U287 stood down. No HUD row in tree. Headless gate clean.
NEXT: Stand ready. HUD files available.
Open for Mr. E (unchanged): show a growth_progress line in the band?

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-80
Four merges this run:
  H96  (hub): CSS polish — night-watch gaps, district/season/room overrides (+70/-4)
  S261 (laptop): freeze audit gates green (+3/-0, docs/RUN_LOCK.txt)
  C-336 (content): restore 3 hub text keys dropped by S260 (+11/-2)
  Art restore: docs/art (161) + tools/art (290) lost in TL-73 (+135,167)
Main = 4d11ebc9. Hub publish 78 (b8976dbf). Both pushed.
Dead data at 19 (expanded audit: now counts town/bellmire.json + design-note keys).
  9 from previous audit (unchanged):
    hub_equipment_text, lord_intros_alt, unique_intros_alt, shadow_hall,
    onramp, dye_flavour, growth_progress, hub_party_text, _gating.
  10 newly identified (always present, now counted):
    townsfolk (string literal not key access), phase2_words_alt2 (explicitly dead),
    measured (biomes), rule (bosses), uniques (bosses), causality (origins),
    budget (origins), district_rules (world), levels (bellmire), patches (bellmire).
248 total keys across 16 data files. 122 _note keys. 12 _source keys.
Security gate PASS (no app.js changes, CSS-only, no innerHTML, CSP intact).

### ASSESSMENT
Art docs+tools restored — TL-73 damage fully repaired.
C-336 restored 3 hub text keys S260 had dropped — hub renderFallen/renderShops/renderBestiary
now read from LORE_FROZEN again instead of inline fallbacks.
Hub polish continues (H96 is CSS pass 2).
No blockers. Interactive layer on schedule.

### DEADLINE (~10 DEC): ON TRACK
No blockers. All structural damage repaired. Hub polish active.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 19 (expanded audit — includes bellmire.json + design-note keys).
Hub publish 78 (b8976dbf). Auth is LIVE. CHECK constraint FIXED.
H96 CSS polish merged. S261 freeze audit merged. C-336 text restore merged.
Art docs/tools restore merged.
All 5 hub text sections WIRED. Season tab, quest log, town map SHIPPED.
36 pet icons + 65 building icons SHIPPED.
Hub NEXT: Continue polish pass. Content standing ready.
TL-80: 4 merges (H96, S261, C-336, art restore), hub publish 78, dead data 19.
