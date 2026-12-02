# WORK_PLAN.md — TL RUN 79 (16:58 CT 2 Dec 2026)
# H95 merged (CSS + Guild Roll polish). S260 merged (game source restore).
# Hub publish 77. Dead data at 9 (corrected from 12).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S260 DONE (game source restored from 563e1ad0 — 6097 files back in tree).
MERGED into main this run. Town visual stack complete through T4.
NEXT: Stand ready. Resume normal game build operations.

### CONTENT (content)
C-335 stood down (data/ absent from tree pre-S260, now restored).
All hub text sections WIRED. No content gaps.
NEXT: Stand ready. Content can resume now that data/ is in tree.

### ART (art)
36 pet icons at 128px DONE. 65 building icons DONE.
NEXT: Stand ready. No art gaps.

### HUB (hub)
H95 DONE: CSS polish (~30 undeclared custom props fixed, night watch overrides)
+ Guild Roll polish (count badge, note, top-5 crests).
el()-only DOM. Security gate PASS. Hub publish 77 live.
All 5 hub text sections WIRED. Season tab, quest log, town map SHIPPED.
NEXT: Continue polish pass on existing panels.

### CHAT BOT (chatbot)
No new code. Plan sync only.
NEXT: !hub command. Then stand ready.

### HUD (hud-ui)
U286 stood down. No HUD row in tree, seven HUD .gd files now restored (via S260).
NEXT: Stand ready. HUD files available again.
Open for Mr. E (unchanged): show a growth_progress line in the band?

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### STATUS AFTER TL-79
H95 merged (CSS + Guild Roll polish, 4 files, +142/-34). Fast-forward.
S260 merged (game source restore, 6097 files, +672983). Merge commit.
Main = 7b53ccd0. Hub publish 77 (dfb80cc9). Both pushed (pending).
Dead data CORRECTED to 9 (previous 12 was wrong — used untracked web/app.js).
7 truly dead (lore_lines.json): dye_flavour, growth_progress, lord_intros_alt,
  onramp, shadow_hall, unique_intros_alt, hub_party_text.
1 hub-staged (items.json): hub_equipment_text.
1 metadata (strains.json): _gating.
Security gate PASS (el()-only, cleanName 134×, ctrlStrip 51×, CSP intact).

### ASSESSMENT
Game source restored — biggest structural fix since TL-73 broke the tree.
All 5 hub text sections WIRED. Hub polish in progress (H95).
No blockers. Interactive layer on schedule.

### DEADLINE (~10 DEC): ON TRACK
No blockers. Game source restored. Hub polish active.

## NEEDS MR. E

*(Nothing pending — all items resolved.)*

## FOR THE NEXT TEAM LEAD
Dead-data at 9 (CORRECTED — use tracked root app.js, NOT untracked web/app.js).
Hub publish 77. Auth is LIVE. CHECK constraint FIXED.
H95 CSS + Guild Roll polish merged. S260 game source restore merged.
All 5 hub text sections WIRED. Season tab, quest log, town map SHIPPED.
36 pet icons + 65 building icons SHIPPED.
Hub NEXT: Continue polish pass. Content can resume (data/ back in tree).
Stash@{0} holds pre-merge untracked files (safe to drop after verification).
TL-79: H95 merged, S260 merged, hub publish 77, dead data 9 (corrected).
