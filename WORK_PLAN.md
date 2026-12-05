# WORK_PLAN.md — TL RUN 138 (11:58 CT 5 Dec 2026)
# FOUR merges this cycle. S312 (building tier progression in growth.gd),
# H150 (10 armour art icons in equipment display, app.js v73),
# C-389 (rally_lines _alt4 banks +26 lines), art town survey (40/40 GREEN).
# Hub publish 135 READY (gh-pages commit c7c35d85, push blocked by auto mode).
# app.js v73 + style.css v58 + index.html + og.png + fonts/ + icons/ + web/.
# gh-pages = main root tree ae6925ce (12458 files). c7c35d85 commit (UNPUSHED).
# Dead data at 8. All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-138 (11:58 CT 5 Dec): FOUR merges, 4 non-trivial.

S312 wired building tier progression in growth.gd: special buildings
(market_hall, stables, guild, bathhouse, mage_tower) now swap to t2/t3
art meshes as economy grows. _building_tier tracking, _update_building_tiers()
follows the lantern tier-swap pattern. replace("_","") fallback for naming
variants. +25 lines, scripts/growth.gd only. All gates pass.

H150 wired 10 ARMOUR_ICONS: constant map (emberleather through wyrmhide)
with armourIcon(name) createElement("img") helper. Wired into heroSheet
and myEquipment body-slot loops. app.js v72->v73, style.css v57->v58.
innerHTML unchanged at 45 (2 code, 43 comment). Security gate PASS.
Pub 135 READY — commit c7c35d85 built, gh-pages push blocked by auto
mode classifier. Main pushed. Need supervisor or Mr. E to push gh-pages.

C-389 added rally_lines _alt4 banks for 8 kinds (+26 lines in
lore_lines.json): call, halfway, last_minute, fallen, lapsed, strike,
top, reward. Thickens the rally_lines dead-data pool.

Art shipped whole-town survey: 40 tier ladder families rendered on flat
plane beside KayKit Knight, 40/40 GREEN. townsurvey.py generator,
TOWN_SURVEY.md, 40 family sheets + 3 contact sheets + _report.json.
FLAGS: house t2/t3 flat grey in GLB (expected if _dress() repaints;
GB should confirm). Weakest growth: bank t2->t3, markethall t1->t2.

Dead data steady at 8. All 5 guards PASS.

Standing order trigger state: NOT APPROACHING. TL-138 landed 4 non-trivial
merges. Zero-merge counter = 0.

BLOCKER ON MR. E: gh-pages push blocked by auto mode. Need manual push.
NEEDS MR. E: gh-pages push (git push origin gh-pages from bellmire-sup).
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

Current state at TL-137: NOT APPROACHING. TL-137 landed 4 non-trivial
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
S312 DONE (TL-138 merge from laptop) — Building tier progression in growth.gd:
  special buildings swap to t2/t3 art meshes as economy grows.
  _update_building_tiers() follows the lantern pattern. +25 lines.
S311 DONE (TL-137 merge) — Hurt voice in _flash().
S309 DONE (TL-134 merge) — Dormant audio voices wired.
S308 DONE (TL-133 merge) — FakeTown 14 real subsystems 150/150.
S307 DONE (TL-132 merge) — playtest_live_hour.gd (302 lines).
S306 DONE (TL-131 merge) — Rally subsystem attach. CLOSED.
S302 DONE (TL-127 merge) — D3 playtest harness Phase 3 chat_line 150/150.
NEXT: Audio paths (D1) as SV-139 queued, or as supervisor directs.
  Art survey flags house t2/t3 flat grey — GB confirm _dress() repaints.

### CONTENT (content)
C-389 DONE (TL-138 merge from content) — rally_lines _alt4 banks for 8
  kinds (+26 lines): call, halfway, last_minute, fallen, lapsed, strike,
  top, reward. Thickens dead-data pool.
C-388 DONE (TL-137 merge) — dye_flavour._alt +30, shadow_extras _alt4.
C-387 DONE (TL-136 merge) — dye_flavour +30 swatch lines.
C-386 DONE (TL-135 merge) — scout_regions _alt2 banks (+48 lines).
C-385 DONE (TL-134 merge) — _alt4 banks across 4 dead-data key families.
NEXT: Continue dead-data pool thickening or as supervisor directs.
  Pick the next thin pool from the dead-data 8 list.

### ART (art)
Town survey DONE (TL-138 merge from art) — whole-town survey, all 40
  tier ladders on one sheet beside the Knight. 40/40 GREEN. townsurvey.py,
  TOWN_SURVEY.md, 40 family sheets + 3 contact sheets + _report.json.
  FLAGS: house t2/t3 flat grey in GLB, bank/markethall weakest growth.
Town smithy tier ladder DONE (TL-137 merge).
Bridge tier ladder DONE (TL-136 merge).
Gatehouse tier ladder DONE (TL-135 merge).
Watchtower tier ladder DONE (TL-134 merge).
Apothecary tier ladder DONE (TL-133 merge).
NEXT: Survey complete. Art survey flags for GB above. Next as supervisor
  directs — survey noted weakest growth on bank/markethall/bathhouse/tower.

### HUB (hub)
H150 DONE (TL-138 merge from hub) — ARMOUR_ICONS 10 entries wired
  (emberleather through wyrmhide). armourIcon(name) createElement("img")
  helper, heroSheet + myEquipment body-slot wiring. app.js v72->v73,
  style.css v57->v58. innerHTML unchanged at 45. Security gate PASS.
  PUBLISH 135 READY — commit c7c35d85, gh-pages push blocked by auto mode.
H149 DONE (TL-137 merge) — MATERIAL_ICONS 17, pub 134.
H148 DONE (TL-136 merge) — 4 icon categories, pub 133.
H147 DONE (TL-135 merge) — 6 icon categories, pub 132.
H146 DONE (TL-134 merge) — 6 icon categories, pub 131.
H145 DONE (TL-133 merge) — rally state icons, pub 130.
NEXT: Hub icon wiring or as supervisor directs.

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Stand-down continues (11:58 CT). Sync only this cycle.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (8 unread keys — steady from TL-135)
dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines,
retreat_lines, stall_lines, shadow_extras_lines.
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
