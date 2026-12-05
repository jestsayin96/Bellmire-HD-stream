# WORK_PLAN.md — TL RUN 132 (05:58 CT 5 Dec 2026)
# SIX merges this cycle. S307 (playtest_live_hour.gd), H144 (rally scoping fix),
# C-383 (_alt3 banks stall_lines + bet_lines), art rally_lapsed icon, hud standdown, bot sync.
# Hub publish 128 current. gh-pages 404 (known since H139 — web/ only has icons).
# H144 fix merged but NOT published (root files not in web/).
# Dead data at 10 (unchanged). All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-132 (05:58 CT 5 Dec): SIX merges. S307 landed playtest_live_hour.gd
(302 lines, extends SceneTree, 60-min synthetic playtest harness with
weighted KIND injection, state snapshots, verdict markdown — the SV-143
GB priority #2). H144 fixed strict-mode ReferenceError for hubRallyJoin/
hubRallyLeave (3 let declarations, security gate PASS). C-383 added _alt3
banks to stall_lines (6 keys) and bet_lines (9 keys). Art shipped
rally_lapsed icon (9.6KB PNG, fifth rally state for hub statusMap).
HUD standdown note. Bot sync only.

Standing order trigger state: NOT APPROACHING. TL-132 landed 4 non-trivial
merges (S307, H144, C-383, art icon). Zero-merge counter resets to 0.

gh-pages ISSUE: hub:web tree only contains icons/. Root-level app.js,
index.html, style.css are on hub branch root but NOT under web/. Publish
method "tree = origin/hub:web" copies only icons to gh-pages. Site returns
404 (no index.html). Known since H139. H144 bug fix is merged on main but
CANNOT be published until the publish method is updated to build a combined
tree including root files. FOR THE SUPERVISOR to resolve.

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
S307 DONE (cbafdfe58, TL-132 merge from laptop) — playtest_live_hour.gd
  (302 lines). 60-min live synthetic playtest harness. extends SceneTree,
  loads Town.tscn, seeds 20 heroes, injects 1-3 weighted-random viewer
  actions every 5-15s. State snapshots + verdict markdown. All gates PASS.
S306 DONE (c3fcb5fe8, TL-131 merge) — Rally subsystem attach. CLOSED.
S302 DONE (TL-127 merge) — D3 playtest harness Phase 3 chat_line 150/150.
NEXT: S304 — FakeTown real subsystem attach. Instantiate all 14 gated
  subsystems in playtest_harness.gd the same way town.gd _ready() does.
  PASS criterion: no SCRIPT ERROR, all bypass kinds show real subsystem
  answers instead of "The X is not open yet". This is the "GAME IS DONE"
  signal. Audio paths (D1) queued after S304.

### CONTENT (content)
C-383 DONE (21f520445, TL-132 merge from content) — _alt3 banks for
  stall_lines (6 keys: crier/open/closed/listed/sold/sold_seller) and
  bet_lines (9 keys: open/placed/closing/result/payout/lost/house/
  no_winner/timeout). Dead data unchanged at 10 (both still unread).
C-382 DONE (TL-131 merge) — shadow_extras_lines _alt3 variants (+27 lines).
NEXT: Continue dead-data pool thickening or as supervisor directs.
  Pick the next thin pool from the dead-data 10 list.

### ART (art)
Rally_lapsed icon DONE (6d82f79a2, TL-132 merge from art) — 9.6KB PNG
  for the fifth rally state (lapsed). hub statusMap had lapsed with no
  picture. hubicons29.py contact sheet + renders.
Docks v2 DONE (TL-131 merge) — t3 warehouse + pointed-bow boats + pilings.
NEXT: Next building tier ladder or as supervisor directs.

### HUB (hub)
H144 DONE (08f59a741, TL-132 merge from hub) — fix strict-mode
  ReferenceError for hubRallyJoin/hubRallyLeave. 3 let declarations
  added after errandQueueAccept. Security gate PASS. app.js v=67.
  NOT PUBLISHED — gh-pages 404 issue blocks (root files not in web/).
H143 DONE (TL-131 merge) — paintRally() field alignment.
NEXT: H145 or as supervisor directs — verb-wire whatever GB ships next
  (S304 FakeTown subsystem attach may surface new hub display needs).

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Stand-down notes only (05:52 CT). No code changes, no Godot claim.
Standdown continues.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (10 unread keys)
lord_intros_alt, unique_intros_alt, scout_regions, dye_flavour, craft_levels,
rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines.
