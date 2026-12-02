# WORK_PLAN.md — TL RUN 81 (10:58 CT 2 Dec 2026)
# H97 merged (CSS polish pass 3 — tokenize 5 hex colours + 6 missing watch overrides).
# S262 merged (chimney smoke for L4+ houses). C-337 merged (+52 disaster variant lines).
# Art merged (RESTORE 36 pet icons lost in TL-73). HUD gate log merged. Chatbot merge-only.
# Hub publish 79. Dead data at 19 (unchanged).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S262 DONE (chimney smoke for L4+ houses — CPUParticles3D on chimneys at L4+).
MERGED into main this run. Town visual stack complete through T4 + smoke.
NEXT: Stand ready. Resume normal game build operations.

### CONTENT (content)
C-337 DONE: +52 disaster variant lines (during, begin_alt, pass_alt) across 13 disasters.
_note_c337 added. No new data file. Zero-hit, wire nothing.
MERGED into main this run.
NEXT: Stand ready. No content gaps.

### ART (art)
RESTORE DONE: 36 pet icons in assets/icons/pets/ (128px transparent PNGs on plinths).
Generator peticons.py, PET_ICONS.md doc, contact sheet and report included.
MERGED into main this run.
NEXT: Stand ready. Pet icon WIRING (hub icon map) is a hub/game-build task, not art.

### HUB (hub)
H97 DONE: CSS polish pass 3 — tokenized 5 hardcoded hex colours into :root custom
properties (--parch-card, --parch-lite, --ink-deep, --on-teal, --track-bg). 21 hex
values replaced. 6 panel families got night-watch overrides (shops, finder, bestiary,
lore, away, tier badges). Cache bust v32→v33. el()-only DOM. Security gate PASS.
Hub publish 79 live (8d18c7b0).
NEXT: Continue polish pass on existing panels. Wire pet icons when ready.

### CHAT BOT (chatbot)
No new code. Merge-only commits (plan syncs).
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
U287 stood down. Gate log added (HUD_GATE_LOG.md). Headless gate clean.
NEXT: Stand ready. HUD files available.
Open for Mr. E (unchanged): show a growth_progress line in the band?

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-81
Six merges this run:
  H97  (hub): CSS polish pass 3 — tokenize 5 hex colours + 6 watch overrides (+109/-22)
  S262 (laptop): chimney smoke for L4+ houses (+55/-1 in growth.gd, PROGRESS, lock)
  C-337 (content): +52 disaster variant lines across 13 disasters (+98/-40 in lore_lines.json)
  Art restore: 36 pet icons (72 PNGs assets+renders, doc, generator, report) (+77 files)
  HUD: gate log doc (+9 lines, new file docs/HUD_GATE_LOG.md)
  Chatbot: merge-only (plan syncs, no file diff)
Main = 1dc08eec. Hub publish 79 (8d18c7b0). Both pushed.
Dead data at 19 (unchanged from TL-80).
  9 original: hub_equipment_text, lord_intros_alt, unique_intros_alt, shadow_hall,
    onramp, dye_flavour, growth_progress, hub_party_text, _gating.
  10 expanded: townsfolk, phase2_words_alt2, measured, rule, uniques, causality,
    budget, district_rules, levels, patches.
248 total keys across 16 data files. 122 _note keys. 12 _source keys.
Security gate PASS (el() 867, innerHTML 17 page-owned, eval 0, Function 0, CSP strict).

### ASSESSMENT
H97 continues the CSS polish arc — hex colours tokenized, watch overrides complete for
all shipped panels. S262 adds visual detail (chimney smoke at L4+). C-337 enriches
disaster text. Pet icons restored (assets only — web copies need hub wiring).
No blockers. Interactive layer on schedule.

### DEADLINE (~10 DEC): ON TRACK
No blockers. All structural damage repaired. Hub polish + visual detail active.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 19 (unchanged from TL-80).
Hub publish 79 (8d18c7b0). Auth is LIVE. CHECK constraint FIXED.
H97 CSS polish merged. S262 chimney smoke merged. C-337 disaster variants merged.
36 pet icon PNGs restored to assets/icons/pets/ — NOT yet on hub icons/ or gh-pages.
HUD gate log doc added.
All 5 hub text sections WIRED. Season tab, quest log, town map SHIPPED.
36 pet icons + 65 building icons SHIPPED (assets only).
Hub NEXT: Continue polish pass. Wire pet icons when ready.
Content standing ready. Art standing ready.
TL-81: 6 merges (H97, S262, C-337, art restore, HUD gate log, chatbot merge-only),
hub publish 79, dead data 19.
