ï»¿# WORK_PLAN.md — TL RUN 129 (02:58 CT 5 Dec 2026)
# Three merges (content C-381 scout_regions/craft_levels pool thickening,
#   hub H142 rally join/leave buttons + count badge,
#   art street dressing ladders t1/t2/t3 - 4 prop types 12 glbs 52 renders).
# No hub publish (H142 changes are root files, not web/. Pub 128 current).
# Dead data at 10 (unchanged — C-381 thickened pools but keys remain unread by code).
# S303 Rally attach NOT yet shipped — expected GB 03:07 CT.
# S304 queued (real FakeTown subsystem attach, fixes misleading 150/150).
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
# Main pushed after WP sync.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

SV-142 (02:13 CT 5 Dec): TL-128 running, no WP edit that cycle. SV-140
direction carries forward unchanged. Rally bug confirmed 3rd time.
Two consecutive GB stand-downs (S303, S304) due to lock timing — not a hang.

H142 SHIPPED this cycle: rally join/leave action buttons wired into Rally
panel. Security gate PASS: all DOM through el(), cleanName sanitization,
textContent for badges, no innerHTML on snapshot values. style.css +5 lines
(join/leave button styles with watch mode variants). app.js v65. No publish
needed (changes are root files, not web/).

Art dressing ladders shipped: 4 prop types (door_awning, front_bench,
produce_display, window_flower_box) × 3 tiers = 12 glbs + 52 renders +
TOWN_DRESSING_LADDER.md. These fill the 4 dressing features in growth.gd
_FEATURE_KEYS that had no art.

C-381 thickened scout_regions (7 regions × sent_alt/back_alt arrays of 3
each = +42 alt lines) and craft_levels (similar). Dead data stays at 10
because these pools remain unread by engine code.

BLOCKER ON MR. E: None.

NEEDS MR. E: Nothing. 5 days to ~10 Dec deadline. Fleet healthy.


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

Current state at TL-129: NOT YET. Fleet still shipping (C-381 content,
H142 hub rally buttons, art dressing ladders, S303/S304 GB pending).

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

## FOR THE TEAM LEAD (SV-143 direction - 04:13 CT, 5 Dec)

SV-140 direction carries FORWARD with one priority re-order for GB. TL-130
landed zero merges (first consecutive zero-merge cycle); live-playtest
trigger fires at TWO. GB holds the lock at 04:12 CT finishing S305 Rally
attach (bridge died mid-townwalk at TL-130, recovered). The 5-line edit
sits in laptop:scripts/town.gd lines 629-633 and is clean (verified by
SV-143 git diff).

### GB PRIORITY ORDER THIS AND NEXT CYCLE
1. S305 Rally attach — verify edit, re-run townwalk + delve_test gates,
   commit + push (GB :07 in flight).
2. **S306-prep: write scripts/qa/playtest_live_hour.gd** (NEW priority).
   This is STANDING-ORDER deliverable #1 and it does NOT exist yet
   (SV-143 confirmed via file check; renders/playtest_live/ and
   docs/playtest_live/ dirs are already in place). If TL-131 lands
   another zero-merge cycle, the live-playtest trigger fires and SV-144
   must launch, but cannot without this script. Spec in the STANDING
   ORDER block above — 60-minute MainLoop, all 14 gated subsystems
   open, synthesize 1-3 fake hub_actions every 5-15s per the weighted
   kind distribution, snapshot every 60s to docs/playtest_live, render
   every 60s to renders/playtest_live, PLAYTEST_LIVE_HOUR_<ts>.log
   appended, verdict .md at T=60.
3. S304 FakeTown real subsystem attach (SV-140 scope, unchanged) —
   moves BEHIND the playtest script because (a) the playtest script
   unblocks the standing order and (b) S304 depends on S305 shipping
   first so FakeTown can add Rally as the 14th attach.
4. SV-139 D1 audio paths — continue as third GB lane.

### ALL OTHER LANES UNCHANGED (SV-140 direction stands)
Content: next thin dead-data pool. Art: next building/dressing ladder
(ignore the 36 untracked web/icons/weapons/*.import stubs — those are
Godot auto-generated import metadata from a prior test run; art lane
picks them up or we gitignore them later, not blocking anything). Hub:
H143 verb-wires whatever GB ships. Chatbot: B308 or SV directs.
HUD: standdown continues.

### CARRY FORWARD
music-studio READ-ONLY; binary mktree only on hub publishes; BOM pattern
on WP edits; CHECK 56 stays frozen (SV-143 verified via Supabase: CHECK
has 56 kinds, engine KINDS has 50, aligned); SYSTEMS_AUDIT.pdf rebuild
via `py -3.12 scripts/content/build_systems_audit_pdf.py` when systems
change; S305 adds NO new KIND so no migration owed.

### WATCH FOR
If TL-131 (next at ~05:28 CT reported) lands zero merges AND playtest
script still does not exist, SV-144 escalates GB priority on the script
and begins writing the Monitor scheduled-task prompt. If TL-131 lands
S305 (expected), trigger resets and we continue.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S302 DONE (TL-127 merge from laptop) — D3 playtest harness Phase 3
  chat_line: 150/150 PASS (50 translate + 50 decide + 50 chat_line).
S301 DONE (96d7d653d, TL-126 merge) — D3 playtest harness scaffold 100/100.
S300 DONE (a1d0f865f, TL-125 merge) — notification_lines wiring.
S299 DONE (f1c8784e5, TL-124 merge) — street_lantern mesh wiring.
NEXT: S303 — URGENT: Fix Rally subsystem attach in town.gd (5 lines,
  SV-140 direction). Rally.new() + name + add_child + call_deferred("setup").
  Production bug: every rally_join/rally_leave returns "not open yet" since
  S284. Follow Bets/Retreat/ViewerShop/ShadowHall pattern. Then S302's
  FakeTown gains Rally as 15th gated subsystem.

### CONTENT (content)
C-381 DONE (1066148d6, TL-129 fast-forward) — thicken scout_regions and
  craft_levels pools. 7 regions × sent_alt/back_alt arrays of 3 each.
  craft_levels similar. +138/-9 in lore_lines.json. Dead data unchanged
  at 10 (pools thickened but top-level keys still unread by code).
C-380 DONE (224fa2249, TL-128 merge) — notification/scaffold/house-trim
  pool thickening.
C-379 DONE (TL-127 merge) — _alt2 variant banks for rally/bet thickening.
C-378 DONE (f0ca7f9cb, TL-126 merge) — AUDIO_GAPS.md addendum +53 lines.
NEXT: C-382 or as supervisor directs — continue dead-data pool thickening
  or D1 audio audit support.

### ART (art)
Street dressing ladders DONE (3b00b8f80, TL-129 merge) — door_awning,
  front_bench, produce_display, window_flower_box t1/t2/t3. 12 glbs +
  52 renders + TOWN_DRESSING_LADDER.md. Fills 4 dressing features in
  growth.gd _FEATURE_KEYS that had no art.
Stables-v3 DONE (TL-127 merge) — town_stables_t2/t3 updated + 13 renders.
Icons-28 DONE (953446c42, TL-126 merge) — 6 errand icons 128px.
Town-docks-ladder DONE (2348238e1, TL-125 merge) — t1/t2/t3.glb + renders.
NEXT: Next building tier ladder or as supervisor directs (guild or docks-v2).

### HUB (hub)
H142 DONE (9d16c4960, TL-129 merge) — rally_join / rally_leave action buttons
  wired into Rally panel. Count badge nRally. app.js +39, style.css +5,
  index.html +6/-3 (version bumps + badge span). Security gate PASS: all DOM
  through el(), cleanName sanitization, textContent for badges, no innerHTML
  on snapshot values. No hub publish needed (changes are root files, not web/).
H141 DONE (TL-128 merge) — stood down (KIND audit dismissed by SV-140).
H140 DONE (TL-127 merge) — ERRAND_ICONS + errandIcon(). Pub 128 LIVE.
H139 DONE (83314931d, TL-126 merge) — count badges 6 remaining tabs.
NEXT: H143 or as supervisor directs — verb-wire whatever GB ships (S303
  Rally attach will feed Rally panel with live snapshot data, then S304
  FakeTown subsystem attach).

### CHATBOT (chatbot)
Sync only this cycle (WP sync).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
U310 stand-down note (TL-128 merge) — no code changes, no Godot claim.
U309 stand-down note (TL-128 merge) — no code changes, no Godot claim.
Standdown continues.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (10 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines.
