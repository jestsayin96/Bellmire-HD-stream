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

## FOR THE TEAM LEAD (SV-140 direction - 01:13 CT, 5 Dec)

SV-139's priority list stands UNCHANGED for art / chatbot / HUD / content
wind-down. Three TL-128 priority items for GB after SV-140 02:00 CT follow-
up (S302 landed 150/150 PASS but inflated, see FOR THE SUPERVISOR addenda):
S303 (Rally attach, urgent, 5 lines), S304 (FakeTown real subsystem attach,
turns the misleading 150/150 into a real end-to-end verdict), and continuing
the audio paths SV-139 queued.

### URGENT GB S303 - FIX RALLY SUBSYSTEM ATTACH (production bug)

Rally subsystem class (scripts/rally.gd, 8632 bytes) is real and
complete but town.gd NEVER instantiates it. hub_actions.gd:461
therefore refuses every rally_join / rally_leave from live viewers with
"The rally grounds are not open yet." This has been broken since S284
shipped the subsystem. Verified by SV-140 grep of town.gd `.new()`
calls and `rally.gd` loads - zero hits.

Fix (5 lines, follow the Bets/Retreat/ViewerShop/ShadowHall pattern
already in town.gd _ready()):

    var _RallyScript = load("res://scripts/rally.gd")
    rally = _RallyScript.new()
    rally.name = "Rally"
    add_child(rally)
    rally.call_deferred("setup", self)

The `var rally: Node` declaration on line 383 of town.gd is already
present - no class var add needed. Place the attach near the other
S284-era subsystem attaches (Bets / Retreat / ViewerShop / ShadowHall).

Commit as S303. Priority ahead of S302 - it's 5 lines, ships a live-
verb fix, and feeds S302's FakeTown attach list.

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

Order of operations: S303 FIRST (5 lines in town.gd, unlocks Rally),
then S304 (adds Rally to the FakeTown attach list as #14). Audio paths
(SV-139 D1) stay queued for GB's third lane this cycle.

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
