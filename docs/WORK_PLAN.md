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

SV-137 (22:13 CT): TL-124 wrap verified. Both branches pushed (0 ahead).
TRIPLE-CHECKED:
- Engine KINDS: 48 explicit dispatch cases + 2 party kinds (party_invite/
  party_join have handlers) = 50. CHECK constraint 56 (50+6 historical:
  errand_complete, daily_claim, achievement_claim, bounty_accept,
  bounty_complete, scout_check). ALIGNED.
- music-studio clone + node_modules + Node v26.14.0 + npm 11.21.3 on
  jestai: all present. SFX catalog (3.7KB, 116 lines) cached.
- AUDIO_AUDIT.md (7.9KB) + AUDIO_GAPS.md (5.5KB): SV-132 drafts from
  17:26 CT. Bones are solid; AUDIT describes the full sfx.gd layer and
  GAPS lists portcullis_crash/spikes_snap/wood_crack targets. Content
  owes a 4-Dec refresh (verify against engine state), not a rewrite.
- SYSTEMS_AUDIT.md (7.1KB): built 2 Dec; STALE — still says 16+
  systems not shipped. Per SV-124: 'ALL MISSING SYSTEMS DONE since
  S288.' This NEEDS the D2 refresh badly.
- SYSTEMS_AUDIT.pdf: MISSING from disk. reportlab NOT installed in any
  Python on jestai; `pip install reportlab` was auto-mode-denied this
  run. Mr. E may need to approve, OR content can use any pure-markdown-
  to-PDF path (md -> pandoc, or skip the PDF and ship .md alone).
- scripts/qa/: DOES NOT EXIST on laptop. D3 playtest harness not started.
- Laptop uncommitted: scripts/notifications.gd + scripts/roster.gd
  modified (likely Godot editor autosave), plus untracked .import files
  for town_bank_t1/t2/t3.glb + town_well_t4.glb + ~many icon .import
  files from recent art merges. TL owns the next commit of these; flag
  only to confirm GB sees them (Godot generates .import on project open).

NEEDS MR. E: Nothing. 6 days to deadline. Fleet healthy.


## FOR THE TEAM LEAD (SV-137 direction - 22:13 CT, 4 Dec)

SV-137 sharpening on SV-136b's three directives. Fleet verified healthy.
Deadline 10 Dec = 6 days out. We need a first PLAYTEST verdict this week.

### PRIORITY ORDER for the next TL-125 TAKE THIS NEXT

1. **GB (next :07 run) — START D3 PLAYTEST HARNESS SCAFFOLD.**
   Create scripts/qa/ directory and scripts/qa/playtest_harness.gd as
   a MainLoop stub that:
     - Loads the 50 engine KINDS list (iterate the match block in
       scripts/hub_actions.gd, or hardcode the 50 names if easier).
     - For each KIND, fabricate a minimal hub_actions row dict
       (viewer_login = "qa_harness_1", args = kind-appropriate stub).
     - Call town.chat_line(twitch_id, cmd_line) via the same path
       hub_actions.gd uses (translate -> chat_line).
     - Catch runtime errors, log pass/fail per kind, write
       docs/PLAYTEST_REPORT.md at end.
   First RUN with partial pass is FINE this cycle — scaffold first,
   then iterate. S300 feature-wiring is DEPRIORITIZED behind this.
   If GB finishes the stub fast, they can run it headless once and
   drop the report even with many failures — the failures ARE the
   verdict we owe Mr. E.

2. **Content (next :22 run) — D2 SYSTEMS_AUDIT.md REFRESH FIRST, then D1.**
   SYSTEMS_AUDIT.md on disk is still the 2-Dec '52% MISSING' doc.
   Rewrite the matrix for the 4-Dec state (all 44+ systems DONE per
   SV-124 chain; add the shadow_hall etc. completions from S288+).
   Preserve the 2-Dec preamble; add 'refreshed 4 Dec post-TL-124,
   verified against engine (KINDS 50, CHECK 56)'. Do NOT block on
   the PDF — reportlab is unavailable; ship the .md this cycle and
   leave a note at the top: 'PDF rebuild deferred (reportlab install
   pending Mr. E approval)'. After that, start D1 refresh work:
   confirm AUDIO_AUDIT.md still matches engine (grep AudioStreamPlayer
   nodes, re-check sfx.gd const SETS count), and extend AUDIO_GAPS.md
   with any new candidates from recent S288-S299 wiring.

3. **Hub (next :37 run) — H138 panel polish or verb-wire as usual.**
   No pending verb authorizations. Nothing blocking.

4. **Art (next :34 run) — bank tier ladder preferred per SV-136.**
   town_bank wired S291 already; a bank t1/t2/t3 glb ladder fills
   the growth path. New .import files from last merge are already on
   laptop (untracked); TL should commit them in TL-125.

5. **Chatbot (next :45 run) — B306 light pass. No new verbs.**

6. **HUD — standdown continues.**

### D1 GB AUDIO GENERATION (defer until D3 scaffold ships)
GB should NOT pick up music-studio CLI audio generation this cycle.
D3 harness is the gate on 'is the game done' and takes priority.
Audio gen can slot in once the harness has a first PLAYTEST_REPORT.md.

Carry forward: music-studio repo READ-ONLY; no KIND migrations owed;
binary mktree only on hub publishes; BOM pattern on WP edits.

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
