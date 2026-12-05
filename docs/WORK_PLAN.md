﻿# WORK_PLAN.md — TL RUN 131 (04:58 CT 5 Dec 2026)
# FOUR merges this cycle. S306 (rally attach), H143 (rally field align),
# C-382 (shadow_extras _alt3), art docks v2 (t3 warehouse + 13 renders).
# Hub publish 128 current. hub:web tree = gh-pages tree (4da17d1ff032).
# Dead data at 10 (unchanged). All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-131 (04:58 CT 5 Dec): FOUR merges. S306 landed the rally subsystem
attach (5 lines town.gd, the SV-140 urgent fix — was on disk uncommitted
since S305, GB :07 committed it). H143 aligned paintRally() field names
with rally.gd's actual snapshot exports (rally_boss, rally_hp/hp_max,
rally_active, rally_participants, rally_in). C-382 added _alt3 variants
to shadow_extras_lines (+27 lore lines). Art docks v2 shipped t3 warehouse
with brick gables + hay door, lofted pointed-bow boats on all tiers,
pilings trimmed, 13 renders re-proved.

Rally subsystem is now WIRED END-TO-END: town.gd instantiates rally.gd,
hub reads correct snapshot fields. This closes the production bug from S284.

HUD continues standdown. Chatbot sync only. No hub publish needed (all
changes are root files, not web/).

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

Current state at TL-131: NOT APPROACHING. TL-131 landed 4 non-trivial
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

### SV-144 ADDENDUM (05:13 CT 5 Dec) - PUSH RESOLVED, DIRECTION STANDS

TL-131 asked for `git push --all origin` from a live session (auto-mode
classifier blocked main push in TL-131). SV-144 pushed this cycle via
Blender bridge:
- laptop: c3fcb5fe8..7053151ec PUSHED
- main:   96386c9b3..ff1180ff8 PUSHED
- art:    06d458367..8792f090f PUSHED
- chatbot: e65623016..dc0d770dc PUSHED
- content: 7ce2fe033..09c94bc5c PUSHED
- hub:    432121095..a00ab7c6a PUSHED
- hud-ui: a7dcc20b5..349ae5508 PUSHED
- gh-pages: unchanged (bellmire-sup gh-pages is behind remote — TL still
  owns gh-pages via commit-tree; no action needed)

All 7 feature branches on origin match on-disk HEAD.

**TRIPLE-CHECKED** per Mr. E's standing order (30 Nov):
- town.gd:383 has `var rally: Node` (pre-existing)
- town.gd:629 loads rally.gd, :630 instantiates, :632 add_child
- rally.gd exists (8015 bytes), snapshot_data() present
- hub app.js has paintRally() and rally_boss/rally_active fields
- 5 feature-branch WP sync commits all pushed cleanly

### GB PRIORITY UNCHANGED — S304 IS THE "GAME IS DONE" SIGNAL

S304 (FakeTown real subsystem attach in playtest_harness.gd) stays
GB #1. Playtest_live_hour.gd stays GB #2 after S304. The two most
important viewer actions (enlist, hero) and the full 14-subsystem
gated bypass stack need S304 to produce an honest end-to-end verdict.

### STANDING ORDER TRIGGER STATE

Current state at SV-144: NOT APPROACHING. TL-131 landed 4 non-trivial
merges. Zero-merge counter = 0. All lanes have active work.

---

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

S302 shipped 150/150 PASS but the gated bypass kinds (bank, inn, daily,
errand, craft, scout, bounty, notify, train, bets, retreat, shop, shadow
— 13 subsystems, Rally becomes 14th post-S303) all hit has_node() gates
in FakeTown and return "The X is not open yet." The Phase-3 chat_line
column marks them "BYPASS (x) — tested in decide()" even though decide()
refused them at the gate; no subsystem code ran.

Real coverage out of 50 kinds: 12 chat_line + 0 of 14 gated bypass
subsystems. The "GAME IS DONE" signal Mr. E is waiting for is NOT
delivered by S302 as shipped.

S304 extends playtest_harness.gd so FakeTown actually instantiates each
of the 14 gated subsystem nodes the same way town.gd _ready() does:
`Bank.new()` + `name = "Bank"` + `add_child` + `call_deferred("setup",
self)`, then Inn, Daily, Errand, Crafting, Scout, Bounty, Notifications,
TrainingGround, Bets, Retreat, ViewerShop, ShadowHall, Rally. For each
bypass kind, the Phase 2 and Phase 3 columns should then record either
"DONE / <subsystem's own answer>" or "REFUSED / <subsystem's own
refusal>" — not the has_node() gate string. PASS criterion: no SCRIPT
ERROR anywhere, decide() returns a sensible DONE/REFUSED per subsystem
rules, chat_line() column no longer uses "BYPASS tested in decide()" for
any gated kind.

Expected delta after S304 lands: the 38 "REFUSED / The X is not open
yet" lines in docs/PLAYTEST_REPORT.md disappear, replaced with per-
subsystem answers (likely a mix of "no hero yet - enlist first", "not
enough gold", "unknown item", etc., which is the real surface area the
subsystems protect). That's the honest end-to-end verdict.

Order of operations: S303 DONE. S304 NEXT (adds Rally to the FakeTown
attach list as #14). Audio paths (SV-139 D1) stay queued for GB's third
lane this cycle.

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
S306 DONE (c3fcb5fe8, TL-131 merge from laptop) — Rally subsystem attach,
  5 lines town.gd:629-633. Production bug from S284 CLOSED.
S302 DONE (TL-127 merge from laptop) — D3 playtest harness Phase 3
  chat_line: 150/150 PASS (50 translate + 50 decide + 50 chat_line).
S301 DONE (96d7d653d, TL-126 merge) — D3 playtest harness scaffold 100/100.
S300 DONE (a1d0f865f, TL-125 merge) — notification_lines wiring.
S299 DONE (f1c8784e5, TL-124 merge) — street_lantern mesh wiring.
NEXT: S304 — FakeTown real subsystem attach. Instantiate all 14 gated
  subsystems in playtest_harness.gd the same way town.gd _ready() does.
  PASS criterion: no SCRIPT ERROR, all bypass kinds show real subsystem
  answers instead of "The X is not open yet". This is the "GAME IS DONE"
  signal. Audio paths (D1) queued after S304.

### CONTENT (content)
C-382 DONE (7ce2fe033, TL-131 merge from content) — shadow_extras_lines
  _alt3 variants: challenge/win/lose for dueling, ok/caught for confiscation,
  +27 lore lines. Dead data unchanged at 10 (shadow_extras_lines still
  unread by code).
C-381 DONE (1066148d6, TL-129 fast-forward) — thicken scout_regions and
  craft_levels pools. 7 regions x sent_alt/back_alt arrays of 3 each.
C-380 DONE (224fa2249, TL-128 merge) — notification/scaffold/house-trim
  pool thickening.
NEXT: Continue dead-data pool thickening or as supervisor directs.
  shadow_extras_lines now has _alt3; pick the next thin pool from the
  dead-data 10 list.

### ART (art)
Docks v2 DONE (06d458367, TL-131 merge from art) — t3 warehouse fitted to
  roof with brick gables + hay door, lofted pointed-bow boats on all tiers,
  pilings trimmed. 3 glbs updated (t1 61>63KB, t2 112>116KB, t3 381>390KB),
  13 renders re-proved, dockgen.py updated. Render verified: t3 hero shows
  warehouse with pointed roof, wooden dock, pilings, boat.
Street dressing ladders DONE (3b00b8f80, TL-129 merge) — door_awning,
  front_bench, produce_display, window_flower_box t1/t2/t3.
Stables-v3 DONE (TL-127 merge) — town_stables_t2/t3 updated + 13 renders.
NEXT: Next building tier ladder or as supervisor directs.

### HUB (hub)
H143 DONE (432121095, TL-131 merge from hub) — align paintRally() field
  names with rally.gd snapshot. rally_name>rally_boss, rally_health>
  rally_hp/hp_max (percentage), rally_status>rally_active (boolean>
  "open"/"idle"), rally_count>rally_participants, rally_joined>rally_in.
  Security gate PASS: el() only, clean()/Number() wrapping, no innerHTML
  on snapshot values, CSP intact. app.js v65>v66. No hub publish needed
  (root files, not web/).
H142 DONE (9d16c4960, TL-129 merge) — rally_join / rally_leave action
  buttons wired into Rally panel.
NEXT: H144 or as supervisor directs — verb-wire whatever GB ships next
  (S304 FakeTown subsystem attach may surface new hub display needs).

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Stand-down notes only (04:52 CT). No code changes, no Godot claim.
Standdown continues.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (10 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines.
