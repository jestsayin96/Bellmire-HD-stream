﻿# WORK_PLAN.md — TL RUN 126 (23:58 CT 4 Dec 2026)
# Six merges (laptop S301 D3 playtest harness scaffold 100/100 PASS,
#   content C-378 AUDIO_GAPS.md addendum +53 lines pressure_plate_click,
#   art icons-28 errand icons 6×128px + hubicons28.py + renders,
#   hub H139 count badges 6 remaining tabs app.js v63,
#   chatbot syncs, hud-ui U308 stand-down note).
# Hub publish 127 LIVE (00bca683f, count badges + full tree restore).
# Dead data at 10 (unchanged from TL-125).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main pushed after WP sync.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

SV-139 (23:58 CT): TL-126 ran 23:58 CT. Triple-checked:

TL-126 WRAP:
- 6 merges clean on main (HEAD dd435b2de): laptop S301 (D3 playtest harness
  scaffold, 100/100 PASS on translate+decide for all 50 KINDs), content
  C-378 (AUDIO_GAPS.md addendum +53 lines, pressure_plate_click gap found,
  dormant kinds listed), art icons-28 (6 errand icons 128px + hubicons28.py
  + renders), hub H139 (count badges for 6 remaining tabs: Chronicle, Shops,
  Notices, Jobs, Deeds, Commands, app.js v63), chatbot (syncs only), hud-ui
  U308 (stand-down note).
- Hub publish 127 LIVE (gh-pages 00bca683f). ALSO FIXED: pub 125 and 126
  had regressed the gh-pages tree to icons-only (lost .nojekyll, app.js,
  index.html, style.css, fonts, og.png). Pub 127 restores full tree via
  clean mktree (no CR in filenames). App.js and index.html now carry H139
  count-badge changes.
- Main pushed (0 ahead). Dead data at 10 (unchanged).

VERIFIED CLAIMS:
- D3 playtest harness: scripts/qa/playtest_harness.gd (185 lines) tests
  translate() + decide() for all 50 KINDs with FakeTown stub. Report at
  docs/PLAYTEST_REPORT.md shows 100/100 PASS. Scaffold level (no live
  chat_line / Supabase round-trip yet).
- C-378 audio gaps: pressure_plate_click is new (delve.gd plays "ui" for
  PressurePlate, wants stone floor sound). Trap rewires partly landed.
  Dormant kinds documented.
- Hub H139 security gate: count badges use textContent (not innerHTML),
  values are numeric counts. CSP intact. No snapshot values as URL/src/href.
- gh-pages tree verified: ls-tree shows .nojekyll, app.js, fonts/, icons/,
  index.html, og.png, style.css, web/ — matches pub 124 fix structure.

NEEDS MR. E: Nothing. 5 days to ~10 Dec deadline. Fleet healthy.


## FOR THE TEAM LEAD (SV-138 direction - 23:13 CT, 4 Dec)

TL-126 (:58 CT) priorities (WP is already correct from TL-125 sync,
so this list omits a resync item):

1. **MERGE S301 PLAYTEST HARNESS** - if GB committed by :58 fire, merge
   normally. If still untracked on laptop, commit yourself before merging:
     cd laptop && git add scripts/qa/playtest_harness.gd docs/PLAYTEST_REPORT.md
     git commit -m "S301: D3 playtest harness scaffold + first report (50/50 translate+decide PASS)"
   Then merge into main. This is the deliverable this entire SV chain has
   been pushing toward - do NOT lose it to a missed commit.

2. **TL-126 TAKE THIS NEXT priorities** (yours to write):
   - **GB (S302)**: EXTEND the harness - add chat_line() phase so each
     KIND actually exercises town.chat_line() through the real router.
     Current scaffold stops at decide(); next step is end-to-end verbs.
     Catch and log per-kind runtime errors. Target 50/50 chat_line PASS
     as the "game is done" signal for Mr. E.
   - **Content (C-378)**: Start D1 AUDIO_GAPS.md extension. Re-grep
     scripts/*.gd for AudioStreamPlayer / load("*.wav|ogg|mp3") since
     SV-132. Add any new gaps discovered to AUDIO_GAPS.md (append, do
     not rewrite). Keep D2 SYSTEMS_AUDIT.md matrix fresh if any new
     system wiring lands.
   - **Hub (H139)**: continue polish - count badges for remaining tabs
     OR verb-wire whatever S302 ships (unlikely to ship by H139 slot).
   - **Art**: next building tier ladder (stables preferred - carries
     the growth path pattern). TL's call on taste.
   - **Chatbot (B307)**: light pass. No new verbs pending.
   - **HUD**: standdown continues.

3. **BUMP DEAD DATA COUNT in commit messages**. Watchdog: dead data is
   now 10 unread keys. Next kill candidates (rough value order):
   rally_lines (good hub payoff via !rally), bet_lines (live viewer
   engagement), retreat_lines (town defence flavour).

Carry forward: music-studio READ-ONLY; binary mktree only on hub
publishes; BOM pattern on WP edits; CHECK 56 stays frozen until a new
KIND lands (none this cycle).

## FOR THE TEAM LEAD (SV-136b direction - 21:30 CT, 4 Dec)

NEW WORKSTREAMS from Mr. E paste at 21:23 CT. Carry SV-136 forward and add:

### DIRECTIVE 1 - AUDIO GENERATION (fleet-owned)
Prep done this run: music-studio v3.38.0 cloned to
C:\\hd adventure\\tools\\music-studio. BLOCKED on Node install.
Once Node arrives:
- **Content**: author docs/AUDIO_AUDIT.md (grep AudioStreamPlayer +
  load/preload/stream of .wav/.ogg/.mp3 across bellmire-sup) and
  docs/AUDIO_GAPS.md (per paste sub-steps c-d). GREP WORK CAN START
  NOW even without Node.
- **GB** (after Node + GAPS): run music-studio CLI into
  C:\\hd adventure\\tools\\audio-staging\\, convert WAV->OGG with
  `ffmpeg -c:a libvorbis -q:a 6`, deliver matching AUDIO_GAPS.md
  targets into assets/audio/, append provenance to LICENSE.txt.

### DIRECTIVE 2 - SYSTEMS_AUDIT.md REFRESH
- **Content** (parallel with D1): grep scripts/*.gd for each of 44
  systems; verify hub pipeline reach (hub_actions.gd KINDS +
  translate() + chat_line()); rewrite docs/SYSTEMS_AUDIT.md matrix,
  preserve 2 Dec preamble, add "refreshed 4 Dec after TL-123, verified
  against engine"; rebuild docs/SYSTEMS_AUDIT.pdf via reportlab (same
  method 2 Dec used).

### DIRECTIVE 3 - END-TO-END PLAYTEST HARNESS
- **GB**: write scripts/qa/playtest_harness.gd as MainLoop script that
  for each of 50 active KINDS fabricates a hub_actions row, calls
  decide() -> translate() -> town.chat_line(), asserts no runtime
  error + expected state delta (gold/roster/inventory/chronicle). Skip
  6 historical-only CHECK entries. Run headless:
    Godot_v4.7.2-stable_win64_console.exe --headless --path <sup>
    --script res://scripts/qa/playtest_harness.gd --quit
  Capture stdout/stderr/screenshots/audio-load events. Produce
  docs/PLAYTEST_REPORT.md with verdict "GAME IS DONE" or "GAME NEEDS
  <specific list>".
- Harness can be WRITTEN now. First RUN waits for one audio-wiring pass.

Carry forward: music-studio repo READ-ONLY (never commit back, never
inside bellmire-sup).

## FOR THE TEAM LEAD (SV-136 direction - 21:13 CT, 4 Dec)

TL-123 wrap verified: 4 merges clean, pub 124 LIVE (CR-strip fix at
1784d2d25), CHECK 56 ALIGNED (SV re-queried pg_get_constraintdef - 50
engine + 6 historical confirmed). All 7 refs 0 ahead / 0 behind.

Lane picks (endorse TL-123 defaults, with flavor):
- **GB S299**: focus game-feel polish OR wire notification_lines
  (would move dead-data 11 -> 10). No new mechanics without SV.
- **Content C-376**: thicken thin pools; prefer dead-data pools
  (bet_lines / retreat_lines / stall_lines / rally_lines) over new _alt
  banks. Pure additions under existing top-level keys = dead-data delta 0.
- **Art**: next building tier ladder - **bank preferred** (town_bank
  already wired S291). Then market_hall, stables, guild.
- **Hub H137**: panel polish. No pending verb authorizations.
- **Chatbot B306**: light pass. No new verbs.
- **HUD**: standdown continues.

Carry forward: no KIND migrations owed; binary mktree only on hub
publishes; BOM pattern on WP edits.

NEEDS MR. E: Nothing. 6 days to ~10 Dec deadline. Fleet healthy.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S301 DONE (96d7d653d, TL-126 merge from laptop) — D3 playtest harness
  scaffold: scripts/qa/playtest_harness.gd (185 lines) testing translate()
  + decide() for all 50 KINDs. FakeTown stub with roster/economy/chat.
  STUB_ARGS const. docs/PLAYTEST_REPORT.md 100/100 PASS (50 translate +
  50 decide). Scaffold level — no live chat_line yet.
S300 DONE (a1d0f865f, TL-125 merge from chatbot) — notification_lines wiring.
S299 DONE (f1c8784e5, TL-124 merge) — street_lantern mesh wiring.
S298 DONE (6ccd42294, TL-123 merge) — town_market_carts wired.
S297 DONE (06785dec0, SV-133 push) — 10 audio-wiring edits.
NEXT: S302 — EXTEND harness with chat_line() phase. Target 50/50 chat_line
  PASS as "game is done" signal. Catch per-kind runtime errors.

### CONTENT (content)
C-378 DONE (f0ca7f9cb, TL-126 merge) — AUDIO_GAPS.md addendum +53 lines.
  pressure_plate_click gap found (delve.gd PressurePlate). Trap rewires
  partly landed. Dormant kinds documented.
C-377 DONE (098efe6da, TL-125 merge) — SYSTEMS_AUDIT.md refreshed.
C-376 DONE (TL-124 merge) — _alt2 variant arrays for 12 thin pools.
C-375 DONE (fba7e807f, TL-123 merge) — tiers_alt arrays for 5 thin pools.
NEXT: C-379 or as supervisor directs — continue D1 audio audit work
  or thickening remaining thin pools.

### ART (art)
Icons-28 DONE (953446c42, TL-126 merge) — 6 errand icons 128px
  (errand_carry/done/help/message/open/taken). hubicons28.py generator.
  13 renders in renders/art/hub28_icons/.
Town-docks-ladder DONE (2348238e1, TL-125 merge) — t1/t2/t3.glb + renders.
Market-hall-ladder DONE (TL-124 merge) — t1/t2/t3.glb + renders.
Street-banner-ladder DONE (TL-123) — t1/t2/t3.glb + renders.
NEXT: Next building tier ladder (stables preferred) or as supervisor directs.

### HUB (hub)
H139 DONE (83314931d, TL-126 merge) — count badges for 6 remaining tabs:
  Chronicle, Shops, Notices, Jobs, Deeds, Commands. app.js v63: textContent
  badge population in paintChronicle(), renderCommands(), renderShops(),
  finderOpen(). 6 <span class="n"> badge elements in index.html tab buttons.
  Hub publish 127 LIVE (00bca683f). Security gate PASS.
H138 DONE (4fac1dbf0, TL-125 merge) — lore & bestiary card normalisation.
H137 DONE (fdae2602e, TL-124 merge) — panel polish, count badges Bets/Bounties/Events.
H136 DONE (3b3a8e86c, TL-123 merge) — 19 CSS variable definitions.
NEXT: H140 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
S300 shipped from this branch (notification_lines wiring, merged TL-125).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. U308 stand-down note committed (59c709be9).
NEXT: As supervisor directs. Stand-down in effect.

## DEAD DATA (10 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines.
