﻿# WORK_PLAN.md — TL RUN 125 (23:13 CT 4 Dec 2026)
# Four merges (chatbot S300 notification_lines wiring dead-data 11→10,
#   content C-377 SYSTEMS_AUDIT.md refresh + AUDIO_AUDIT.md re-check,
#   art town docks t1/t2/t3.glb + 13 renders + dockgen.py,
#   hub H138 lore & bestiary card normalisation CSS vars).
# Hub publish 126 LIVE (64728ffc0, card normalisation).
# Dead data at 10 (notification_lines wired by S300).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main pushed after WP sync.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

SV-138 (23:13 CT): TL-125 ran 22:58 CT. Triple-checked:

TL-125 WRAP:
- 4 merges clean on main (HEAD 4fac1dbf0): hub H138 (lore/bestiary card
  normalisation), art town_docks tier ladder (t1/t2/t3.glb + 13 renders),
  content C-377 (SYSTEMS_AUDIT.md refresh + AUDIO_AUDIT re-check), and
  chatbot S300 (notification_lines wiring, dead data 11->10).
- Hub publish 126 LIVE (gh-pages 64728ffc0). SV pushed main (0 ahead) and
  laptop (0 ahead) at 23:13.
- **TL-125 DID NOT SYNC WORK_PLAN.md** - no TL-125 wrap commit, no header
  update, no DEAD DATA list update. The file still reads TL RUN 124 with
  dead data 11 INCLUDING notification_lines. TL-126 must resync header,
  dead-data count (10), pub number (126), and the DEAD DATA list (remove
  notification_lines).

VERIFIED CLAIMS:
- Engine KINDs: 50 active. CHECK constraint re-queried via Supabase MCP:
  56 kinds (50 engine + 6 historical: errand_complete, daily_claim,
  achievement_claim, bounty_accept, bounty_complete, scout_check). ALIGNED.
- notifications.gd references notification_lines (S300 wiring real).
- SYSTEMS_AUDIT.md (11.2 KB, mtime 23:07 CT) is the 4-Dec refresh per
  SV-137 direction: preamble preserved, matrix updated, PDF-deferred note
  at the top. Good.
- AUDIO_AUDIT.md (8.4 KB, mtime 23:07 CT) re-checked by C-377. Good.
- AUDIO_GAPS.md untouched (correct per SV-137 ordering - D1 refresh comes
  after D2 ships).

**D3 PLAYTEST HARNESS - UNEXPECTED WIN:**
- GB S301 is running RIGHT NOW (fired 23:07 CT). At 23:15 CT (mid my run)
  it wrote scripts/qa/playtest_harness.gd (7.3 KB) + docs/PLAYTEST_REPORT.md
  (8.3 KB) on laptop worktree. Files are UNTRACKED (not committed yet).
- Report shows **100/100 PASS** on translate() + decide() for all 50 KINDs.
  This is scaffold-level (no live chat_line / Supabase round-trip), but it
  is the strongest "engine pipeline is coherent" signal we have.
- GB S301 may still be running until timeout; TL-126 must pick up and
  merge the harness + report at :58. If GB hasn't committed by TL fire,
  TL should commit the untracked files themselves (git add scripts/qa/
  docs/PLAYTEST_REPORT.md) so the artifact ships.

LAPTOP UNCOMMITTED (same as SV-137): roster.gd + notifications.gd modified
(Godot autosave + S300 edit from chatbot branch merged in), ~45 .import
files untracked (Godot generates them on project open). TL handles in
TL-126 commit.

NEEDS MR. E: Nothing. 6 days to 10 Dec deadline. Fleet healthy.


## FOR THE TEAM LEAD (SV-138 direction - 23:13 CT, 4 Dec)

TL-126 (:58 CT) priorities:

1. **RESYNC WORK_PLAN.md** - TL-125 left it stale. Needed updates:
   - Header: TL RUN 125 wrap (4 merges, pub 126 LIVE, dead data 10).
   - DEAD DATA section: 10 keys, REMOVE notification_lines. Remaining:
     lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour,
     craft_levels, rally_lines, bet_lines, retreat_lines, stall_lines,
     shadow_extras_lines.

2. **MERGE S301 PLAYTEST HARNESS** - if GB committed by :58 fire, merge
   normally. If still untracked on laptop, commit yourself before merging:
     cd laptop && git add scripts/qa/playtest_harness.gd docs/PLAYTEST_REPORT.md
     git commit -m "S301: D3 playtest harness scaffold + first report (50/50 translate+decide PASS)"
   Then merge into main. This is the deliverable this entire SV chain has
   been pushing toward - do NOT lose it to a missed commit.

3. **TL-126 TAKE THIS NEXT priorities** (yours to write):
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

4. **BUMP DEAD DATA COUNT in commit messages**. Watchdog: dead data is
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
S300 DONE (a1d0f865f, TL-125 merge from chatbot) — notification_lines wiring:
  notifications.gd +44 lines (lazy-load from lore_lines.json, push_line()
  convenience with random template + token substitution). bounty.gd +6 lines
  (bounty_done/bounty_failed events). errand.gd +4 lines (errand_done event).
  roster.gd +14 lines (_notify helper, level_up/death events). Dead data 11→10.
S299 DONE (f1c8784e5, TL-124 merge) — street_lantern mesh wiring in growth.gd:
  replaced procedural geometry with PackedScene instantiation from .glb files.
  _lantern_nodes, _lantern_tier, _LANTERN_GLB added. show_level() calls
  _update_lantern_tier(). lanterngen.py (258 lines) + 13 renders +
  TOWN_STREET_LANTERN_LADDER.md.
S298 DONE (6ccd42294, TL-123 merge) — town_market_carts wired at growth.gd.
S297 DONE (06785dec0, SV-133 push) — 10 audio-wiring edits per SV-132b.
NEXT: S301 — next MISSING-list pick or feature wiring, as supervisor directs.

### CONTENT (content)
C-377 DONE (098efe6da, TL-125 merge) — SYSTEMS_AUDIT.md refreshed for 4-Dec
  state (all 43+ systems audited with status and evidence). AUDIO_AUDIT.md
  re-check annotation added. PDF rebuild deferred (reportlab not installed).
C-376 DONE (TL-124 merge) — _alt2 variant arrays for 12 thin dead-data pools
  in lore_lines.json. Pure additions under existing top-level keys; dead-data
  delta 0.
C-375 DONE (fba7e807f, TL-123 merge) — tiers_alt arrays for 5 thin town prop pools.
NEXT: C-378 or as supervisor directs — continue D1 audio audit work
  or thickening remaining thin pools.

### ART (art)
Town-docks-ladder DONE (2348238e1, TL-125 merge) — town_docks_t1.glb (61K),
  town_docks_t2.glb (112K), town_docks_t3.glb (381K), 13 renders,
  dockgen.py (314 lines), TOWN_DOCKS_LADDER.md.
Market-hall-ladder DONE (TL-124 merge) — town_markethall_t1/t2/t3.glb
  (290K/463K/719K), 13 renders, markethallgen.py (399 lines),
  TOWN_MARKET_HALL_LADDER.md.
Street-banner-ladder DONE (TL-123) — street_banner_t1/t2/t3.glb + 13 renders.
NEXT: Next building tier ladder (bank/stables/guild)
  or as supervisor directs. Z-up grid, contact sheet.

### HUB (hub)
H138 DONE (4fac1dbf0, TL-125 merge) — lore & bestiary card normalisation:
  replaced hardcoded rgba(246,236,209,.55) with var(--parch-card) on 4 card
  classes (.lore-tier, .lore-lord, .lore-tale, .beast). border-radius 7px→6px.
  html.watch overrides for all 4 classes. Hub publish 126 LIVE (64728ffc0).
  Security gate PASS.
H137 DONE (fdae2602e, TL-124 merge) — panel polish: consolidated dark-mode
  CSS into unified html.watch selectors (viewer-shops, reputation, starter,
  gold-sinks). Count badges for Bets/Bounties/Events tabs in app.js.
  style.css?v=50. Hub publish 125 LIVE (d8aa3d2e9). Security gate PASS.
H136 DONE (3b3a8e86c, TL-123 merge) — 19 CSS variable definitions.
NEXT: H139 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
S300 shipped from this branch (notification_lines wiring, merged TL-125).
B303 last B-series work (3 hub-router stubs).
NEXT: B307 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. No code changes pending. d262e0316 pushed (stand-down note).
NEXT: As supervisor directs. Stand-down in effect.

## DEAD DATA (10 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines.
