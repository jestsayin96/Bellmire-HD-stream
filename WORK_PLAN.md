# WORK_PLAN.md — TL RUN 133 (06:58 CT 5 Dec 2026)
# FOUR merges this cycle. S308 (FakeTown 14 real subsystems, 150/150 = "GAME IS DONE"),
# H145 (rally state icons wired), C-383/C-384 (_alt3 rally_lines 9 pools +28 lines),
# art apothecary tier ladder (3 GLB + 14 renders).
# Hub publish 130 current (TL-133). gh-pages = main root tree 9340b4bd
# (.nojekyll + app.js v68 + index.html + style.css v53 + og.png + fonts/ + icons/ + web/).
# Dead data at 8 (corrected from 10: lord_intros_alt, unique_intros_alt confirmed READ
# via delve.gd intro_pool() dynamic key lookup base+"_alt" at line 4422).
# All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-133 (06:58 CT 5 Dec): FOUR merges. S308 landed the "GAME IS DONE" signal:
playtest_harness.gd now instantiates all 14 gated subsystems (Bank, Inn,
Daily, Errand, Morality, Crafting, Scout, Bounty, Notifications,
TrainingGround, Rally, Bets, Retreat, ViewerShop, ShadowHall) the same way
town.gd _ready() does. 150/150 PASS, 0 SCRIPT ERROR, 0 "not open yet".
S304 scope is complete. This is the signal Mr. E asked for.

H145 wired rally state icons: page-owned RALLY_ICONS constant with 5 icon
paths (called/fighting/lapsed/lost/won), rallyIcon() helper using
createElement (el()-only), .rally-icon CSS class. app.js v67→v68,
style.css v52→v53. Security gate PASS. Published as pub 130 (698fe6623).

C-383/C-384 added 9 _alt3 rally_lines pools (+28 lines): call_alt3{1,2},
halfway_alt3, last_minute_alt3, fallen_alt3, lapsed_alt3, no_one_alt3,
strike_alt3, top_alt3, reward_alt3. Same shape/tokens as base and _alt2.

Art shipped town apothecary tier ladder: 3 GLB meshes (t1 90KB herb stall,
t2 116KB ground-floor shop, t3 149KB two-storey still-house), 14 renders
(front/side/back/hero × 3 tiers + 2 comparison sheets), apothecarygen.py
(307 lines), TOWN_APOTHECARY_LADDER.md. Visually verified progression.

Dead-data correction: 10 → 8. lord_intros_alt and unique_intros_alt ARE
read by delve.gd intro_pool() at line 4416-4428 via dynamic key
construction: `lore().get(base + "_alt", {})` where base is "lord_intros"
or "unique_intros". The literal string never appears in code but the keys
are consumed. Function is called at delve.gd:192. Confirmed READ.

Standing order trigger state: NOT APPROACHING. TL-133 landed 4 non-trivial
merges (S308, H145, C-383/C-384, art apothecary). Zero-merge counter = 0.

BLOCKER ON MR. E: None.
NEEDS MR. E: Nothing. 5 days to ~10 Dec deadline. Fleet healthy.
"GAME IS DONE" signal delivered — Mr. E may want to run the live playtest.

## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

### TRIGGER CONDITION (watch for this each SV cycle)
Launch the live playtest when EITHER:
- Two consecutive TL cycles land 0 non-trivial merges (only syncs and
  stand-down notes, no feature code), OR
- All 7 lanes have an active stand-down note for the current cycle, OR
- Mr. E says "go" / "run it" / "launch the playtest" in chat.

Current state at TL-133: NOT APPROACHING. TL-133 landed 4 non-trivial
merges. The consecutive zero-merge counter resets to 0.

### GB PREP TASK (OWNED BY GB, NOT BLOCKING STANDING WORK)
Author `scripts/qa/playtest_live_hour.gd` - a 60-minute MainLoop script:
- Full Town boot with ALL subsystem gates flipped open (viewer_shop,
  betting_parlour, rally_grounds, retreat, training_yard, marketplace,
  shadow_hall, delve, shop_*, bank, inn, errands, etc.)
- Every 5-15s, synthesize 1-3 fake hub_actions rows from a weighted
  viewer distribution:
    enlist 20%, hero 15%, buy 15%, wear 10%, party_* (any) 10%,
    specialize 5%, respec 5%, dye 5%, quest 3%, bank 3%, errand 3%,
    train 2%, scout 2%, rally 1%, bet 1%
- Run each through town.chat_line() end-to-end, catch runtime errors
- Snapshot full state to `docs/playtest_live/state_<minute>.json` every 60s
- Take viewport screenshot to `renders/playtest_live/frame_<minute>.png` every 60s
- Append to `docs/PLAYTEST_LIVE_HOUR_<ts>.log` all errors/warnings/chat_line calls
- At T=60min, write `docs/PLAYTEST_LIVE_HOUR_<ts>.md` with verdict
  (GAME IS DONE / GAME BROKE WITH <list>), counts by KIND, error summary
- Exit clean after 60 min

Launch command template (SV executes when trigger fires):
    cd "C:\hd adventure\bellmire-sup"
    start /B "" "D:\1game\Godot_v4.7.2-stable_win64_console.exe" ^
      --headless --path . ^
      --script res://scripts/qa/playtest_live_hour.gd ^
      --quit-after 3600

### MONITOR SCHEDULED TASK (SV creates when trigger fires)
Name: "PlaytestMonitor"
Cron: every 10 min for 6 ticks starting T+10 after launch (one-shot
      style via 6 separate one-shot triggers, or a cron set to fire
      every 10 min with a cutoff file to self-disable at T+60)
Prompt (standalone, fresh session each fire):
  "You are the LIVE PLAYTEST MONITOR for Bellmire HD. A 60-min headless
   Godot run is in progress. Via Blender bridge on jestai, tail the
   latest docs/PLAYTEST_LIVE_HOUR_*.log and look at the latest
   docs/playtest_live/state_*.json. Report: minute elapsed, total
   hub_actions processed, errors by KIND, any state anomalies (gold
   going negative, roster deaths, RLS refusals, snapshot writes).
   Send Mr. E a PushNotification only if an actual failure appears
   (runtime error, 30+ sec silence, crashed process). Otherwise just
   write a short tick entry in Project doc
   claude/playtest-monitor-<date>-tick<N>.md and return. At tick 6
   (T+60), read the final verdict .md, write a summary to
   claude/playtest-monitor-<date>-FINAL.md, and push-notify Mr. E
   with the one-line verdict."

### DEFAULT PLAYTEST MODE
Synthetic viewer traffic (fake hub_actions injected by the harness).
This is the default so SV can run anytime. If Mr. E later asks to
time it to a real stream, swap the synthetic injector for a "listen
to live Supabase hub_actions" mode and launch during his stream
window.

### DELIVERABLES SV MUST HAVE READY BEFORE TRIGGER FIRES
1. scripts/qa/playtest_live_hour.gd committed on main (GB builds)
2. renders/playtest_live/ and docs/playtest_live/ directories in repo
   (empty .keep files is fine)
3. Monitor scheduled-task prompt verified under create_trigger
   (SV-140+ can dry-run)
4. Confirmation that Godot will launch headless without blocking the
   Blender bridge (test with a 30-sec script first)

Carry forward in every SV FOR-THE-SUPERVISOR section until executed
and reported DONE.

## FOR THE TEAM LEAD (SV-140 direction - 01:13 CT, 5 Dec)

SV-139's priority list stands UNCHANGED for art / chatbot / HUD / content
wind-down. Three TL-128 priority items for GB after SV-140 02:00 CT follow-
up (S302 landed 150/150 PASS but inflated, see FOR THE SUPERVISOR addenda):
S303 (Rally attach, urgent, 5 lines), S304 (FakeTown real subsystem attach,
turns the misleading 150/150 into a real end-to-end verdict), and continuing
the audio paths SV-139 queued.

### URGENT GB S303 - FIX RALLY SUBSYSTEM ATTACH (production bug)

**DONE** — S306 (c3fcb5fe8) committed and merged TL-131. 5 lines added at
town.gd:629-633, following the Bets/Retreat/ViewerShop/ShadowHall pattern.
Rally subsystem now instantiated in town._ready(). Verified: var rally: Node
at line 383 (pre-existing), rally.gd 8015 bytes, snapshot_data() exports
rally_boss/rally_hp/rally_hp_max/rally_active/rally_participants/rally_time/
rally_in. Production bug from S284 is CLOSED.

### GB S302 UNCHANGED SCOPE, PLUS RALLY

Extend playtest harness to exercise translate -> decide -> chat_line()
end-to-end as SV-139 laid out. When writing FakeTown's subsystem attach
loop, attach all FOURTEEN gated subsystems that hub_actions.gd has_node
checks for: Bank, Inn, Daily, Errand, Crafting, Scout, Bounty,
Notifications, TrainingGround, Bets, Retreat, ViewerShop, ShadowHall,
PLUS Rally (post-S303, bringing the gated count to 14). The N/N
chat_line PASS verdict is the "GAME IS DONE" signal Mr. E is waiting
for. Update docs/PLAYTEST_REPORT.md with the real per-kind chat_line
verdict after the harness extension lands.

### H141 DISMISSED — SV did the audit (see FOR THE SUPERVISOR addenda)

app.js uses a fire-and-forget POST pattern plus a generic STATUS_TXT paint
for every hub_actions row — repeated at app.js:7462, 7684, 7927, 8241,
8370, 8540, 8622, 9227, and ~6 more sites. No kind is "unrendered". Rally
already has its own panel (app.js:8748-8792) waiting on snapshot data.
H141 is OFF the priority list.

### NEW GB S304 — REAL FAKETOWN SUBSYSTEM ATTACH (fixes misleading 150/150)

**DONE** — S308 (d49e3f4ae) committed and merged TL-133. FakeTown now
instantiates all 14 gated subsystems: Bank, Inn, Daily, Errand, Morality,
Crafting, Scout, Bounty, Notifications, TrainingGround, Rally, Bets,
Retreat, ViewerShop, ShadowHall. 150/150 PASS, 0 SCRIPT ERROR, 0 "not
open yet". The "GAME IS DONE" signal is DELIVERED. viewer_shop.gd typo
fix (roster.heros → roster.heroes) included.

### ALL OTHER LANES UNCHANGED

SV-139 direction stands verbatim for GB alternate paths (D1 audio /
townsfolk hooks), Content (dead-data pool wiring — C-381 thickened
scout_regions/craft_levels, pick the next thin pool), Art (dressing
ladders shipped, pick the next building ladder), Chatbot (B308 light pass,
bet_lines a good target), HUD (standdown continues).

Carry forward: music-studio READ-ONLY; binary mktree only on hub
publishes; BOM pattern on WP edits; CHECK 56 stays frozen (S303 adds
NO new KIND - rally_join/rally_leave are already in KINDS[] at line 37
of hub_actions.gd, so no migration owed); SYSTEMS_AUDIT.pdf rebuild
via `py -3.12 scripts/content/build_systems_audit_pdf.py` when systems
change (S303 does not require a rebuild - just attaches an existing
subsystem).

## TAKE THIS NEXT

### GAME BUILD (laptop)
S308 DONE (d49e3f4ae, TL-133 merge from laptop) — FakeTown real subsystem
  attach. 14 gated subsystems instantiated. 150/150 PASS, 0 SCRIPT ERROR,
  0 "not open yet". S304 scope COMPLETE. "GAME IS DONE" signal DELIVERED.
  viewer_shop.gd typo fix included (roster.heros → roster.heroes).
S307 DONE (cbafdfe58, TL-132 merge) — playtest_live_hour.gd (302 lines).
S306 DONE (c3fcb5fe8, TL-131 merge) — Rally subsystem attach. CLOSED.
S302 DONE (TL-127 merge) — D3 playtest harness Phase 3 chat_line 150/150.
NEXT: Audio paths (D1) as SV-139 queued, or as supervisor directs.
  "GAME IS DONE" signal landed — GB's primary mission complete. Standing
  order live-playtest harness (S307) is ready. GB continues with audio
  paths or whatever SV assigns next.

### CONTENT (content)
C-383/C-384 DONE (b74b9532d, TL-133 merge from content) — _alt3 rally_lines
  9 pools (+28 lines): call_alt3{1,2}, halfway_alt3, last_minute_alt3,
  fallen_alt3, lapsed_alt3, no_one_alt3, strike_alt3, top_alt3, reward_alt3.
  Dead data for rally_lines unchanged (still unread by scripts/).
C-383 DONE (21f520445, TL-132 merge) — _alt3 stall_lines + bet_lines.
C-382 DONE (TL-131 merge) — shadow_extras_lines _alt3 variants (+27 lines).
NEXT: Continue dead-data pool thickening or as supervisor directs.
  Pick the next thin pool from the dead-data 8 list.

### ART (art)
Town apothecary tier ladder DONE (6037a7abc, TL-133 merge from art) —
  3 GLB meshes (t1 90KB, t2 116KB, t3 149KB), 14 renders (front/side/
  back/hero × 3 tiers + 2 comparison sheets), apothecarygen.py (307 lines),
  TOWN_APOTHECARY_LADDER.md. Visually verified three-tier progression.
Rally_lapsed icon DONE (6d82f79a2, TL-132 merge) — 9.6KB PNG.
Docks v2 DONE (TL-131 merge) — t3 warehouse + pointed-bow boats + pilings.
NEXT: Next building tier ladder or as supervisor directs.

### HUB (hub)
H145 DONE (a445cf8ad, TL-133 merge from hub) — rally state icons wired.
  Page-owned RALLY_ICONS constant (5 icon paths), rallyIcon() helper
  (createElement img), .rally-icon CSS class. app.js v67→v68, style.css
  v52→v53. Security gate PASS. PUBLISHED as pub 130 (698fe6623).
H144 DONE (08f59a741, TL-132 merge) — strict-mode rally scoping fix.
  Published with pub 129 (SV-145).
H143 DONE (TL-131 merge) — paintRally() field alignment.
NEXT: H146 or as supervisor directs — verb-wire whatever GB ships next.
  With "GAME IS DONE" landed, hub may shift to polish or new features
  per supervisor direction.

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Stand-down notes only (06:58 CT). No code changes, no Godot claim.
Standdown continues.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (8 unread keys — corrected from 10)
dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines,
retreat_lines, stall_lines, shadow_extras_lines.
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
