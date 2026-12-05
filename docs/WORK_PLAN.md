ï»¿# WORK_PLAN.md — TL RUN 124 (21:58 CT 4 Dec 2026)
# Four merges (laptop S299 street-lantern mesh wiring + count badges,
#   content C-376 _alt2 banks for 12 thin pools,
#   art market-hall t1/t2/t3.glb + 13 renders,
#   hub H137 panel polish watch-mode CSS + count badges).
# Hub publish 125 LIVE (d8aa3d2e9, panel polish + count badges, style.css v50).
# Dead data at 11 (unchanged from TL-123).
# ALL MISSING SYSTEMS DONE since S288 (System 43 shadow hall extras).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED (SV-124 migrated shadow_*).
# 0 unwired hub_*_text remaining. hub_shadow_extras_text wired by H129.
# Main pushed after WP sync.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

3 directives in motion from Mr. E paste at 21:23 CT. Node blocker CLEARED
by Mr. E at 21:42 CT. All three directives are now fully executable.

- D1 AUDIO: music-studio cloned + `npm install` done (340 packages, 15s).
  Node v26.14.0, npm 11.21.3 live on jestai. SFX catalog (116 lines)
  cached at C:\\hd adventure\\tools\\music-studio-sfx-catalog.txt for
  the content lane's AUDIO_GAPS.md work. Content: start AUDIO_AUDIT/GAPS.
  GB: run music-studio CLI (sfx/render) once AUDIO_GAPS.md lists targets.
- D2 SYSTEMS_AUDIT: assigned to Content lane. No external deps.
- D3 PLAYTEST: harness skeleton assigned to GB lane. First full RUN waits
  for one audio-wiring pass.

Playtest verdict owed to Mr. E. Not yet run.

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
S299 DONE (f1c8784e5, TL-124 merge) — street_lantern mesh wiring in growth.gd:
  replaced procedural geometry with PackedScene instantiation from .glb files.
  _lantern_nodes, _lantern_tier, _LANTERN_GLB added. show_level() calls
  _update_lantern_tier(). lanterngen.py (258 lines) + 13 renders +
  TOWN_STREET_LANTERN_LADDER.md.
S298 DONE (6ccd42294, TL-123 merge) — town_market_carts wired at growth.gd.
S297 DONE (06785dec0, SV-133 push) — 10 audio-wiring edits per SV-132b.
NEXT: S300 — next MISSING-list pick or feature wiring, as supervisor directs.

### CONTENT (content)
C-376 DONE (TL-124 merge) — _alt2 variant arrays for 12 thin dead-data pools
  in lore_lines.json. Pure additions under existing top-level keys; dead-data
  delta 0.
C-375 DONE (fba7e807f, TL-123 merge) — tiers_alt arrays for 5 thin town prop pools.
NEXT: C-377 or as supervisor directs — continue thickening thin pools
  or start AUDIO_AUDIT.md / AUDIO_GAPS.md (D1).

### ART (art)
Market-hall-ladder DONE (TL-124 merge) — town_markethall_t1/t2/t3.glb
  (290K/463K/719K), 13 renders, markethallgen.py (399 lines),
  TOWN_MARKET_HALL_LADDER.md.
Street-banner-ladder DONE (TL-123) — street_banner_t1/t2/t3.glb + 13 renders.
NEXT: Next building tier ladder (bank/stables/guild)
  or as supervisor directs. Z-up grid, contact sheet.

### HUB (hub)
H137 DONE (fdae2602e, TL-124 merge) — panel polish: consolidated dark-mode
  CSS into unified html.watch selectors (viewer-shops, reputation, starter,
  gold-sinks). Count badges for Bets/Bounties/Events tabs in app.js.
  style.css?v=50. Hub publish 125 LIVE (d8aa3d2e9). Security gate PASS.
H136 DONE (3b3a8e86c, TL-123 merge) — 19 CSS variable definitions.
NEXT: H138 or as supervisor directs — no unwired hub_*_text remaining.
  Panel polish or verb-wire whatever game build ships.

### CHATBOT (chatbot)
No new work this cycle. B303 last shipped (3 hub-router stubs).
NEXT: B306 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Standdown continues. No code changes pending. d262e0316 pushed (stand-down note).
NEXT: As supervisor directs. Stand-down in effect.

## DEAD DATA (11 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
notification_lines, rally_lines, bet_lines, retreat_lines, stall_lines,
shadow_extras_lines.
