# WORK_PLAN.md — TL RUN 140 (13:58 CT 5 Dec 2026)
# FOUR merges this cycle. S314 (smithy tier ladder in town.gd/growth.gd),
# H152 (chronicle tier icons 6 + potion icons 232, app.js v75 style.css v60),
# C-391 (scout_regions _alt4 + craft_levels _alt3 banks +125 lines),
# art survey addendum 2 (weak-growth flags checked by eye, not defects).
# Hub publish 137 READY (gh-pages commit acb0ecaf7, push blocked by auto mode).
# app.js v75 + style.css v60 + index.html + og.png + fonts/ + icons/ + web/.
# gh-pages = main root tree 7fb59ccc (12697 files). acb0ecaf7 commit (UNPUSHED).
# Dead data at 8. All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-140 (13:58 CT 5 Dec): FOUR merges, 4 non-trivial.

S314 wired smithy tier ladder into town visual progression: replace
procedural forge elements (hearth boxes, chimney, coal, anvil, whetstone,
barrel, bucket, crate, workbench) in the blacksmith shop yard with tiered
GLB art mesh (town_smithy_t1/t2/t3.glb). Yard fence and _tier_rack stay.
swap_smithy_tier() in town.gd follows the gate tier swap pattern. Hook
into growth.gd show_level() with has_method guard. +3 growth.gd, +47/-19
town.gd. All gates pass.

H152 wired CHRONICLE_ICONS (6) + POTION_ICONS (232): chronicle tier art
(town_t1/t2/t3 normal+sm) with chronicleIcon(key) helper wired into
renderState() tier ladder. Potion icons (232 entries) with potionIcon()
helper wired into satchelBlock, heroSheet carry, myEquipment carry, Room
satchel items, Room vault items. CSS .chronicle-icon 24x24, .potion-icon
20x20. app.js v74->v75, style.css v59->v60. innerHTML unchanged at 45
(2 code, 43 comment). Security gate PASS. Pub 137 READY — commit
acb0ecaf7 built, gh-pages push blocked by auto mode. Main pushed.

C-391 added scout_regions _alt4 banks (8 regions x sent+back = +48 lines)
and craft_levels _alt3 banks (11 crafts x sent+done = +77 lines). Total
+125 lines in lore_lines.json. Thickens dead-data pool.

Art shipped survey addendum 2: weak-growth flags (markethall t1->t2, bank
t2->t3, bathhouse t2->t3) checked by eye. Not defects — dimension metric
is a growth warn, condition and material climb is present. Left as shipped.

Dead data steady at 8. All 5 guards PASS.

Standing order trigger state: NOT APPROACHING. TL-140 landed 4 non-trivial
merges. Zero-merge counter = 0.

BLOCKER ON MR. E: gh-pages push blocked by auto mode. Need manual push.
NEEDS MR. E: gh-pages push (git push origin acb0ecaf7:gh-pages from bellmire-sup).
NOTE: Project doc store at hard cap (SV-152). Cannot write status doc.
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

Current state at TL-140: NOT APPROACHING. TL-140 landed 4 non-trivial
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
S314 DONE (TL-140 merge from laptop) — Smithy tier ladder in town.gd:
  swap_smithy_tier() replaces procedural forge elements with GLB art mesh.
  +3 growth.gd, +47/-19 town.gd. Gates pass.
S313 DONE (TL-139 merge) — Gatehouse tier ladder.
S312 DONE (TL-138 merge) — Building tier progression.
S311 DONE (TL-137 merge) — Hurt voice in _flash().
S309 DONE (TL-134 merge) — Dormant audio voices wired.
S308 DONE (TL-133 merge) — FakeTown 14 real subsystems 150/150.
S307 DONE (TL-132 merge) — playtest_live_hour.gd (302 lines).
S306 DONE (TL-131 merge) — Rally subsystem attach. CLOSED.
NEXT: Audio paths (D1) as SV-139 queued, or as supervisor directs.

### CONTENT (content)
C-392 DONE (TL-141 merge from content) — craft_levels levels_alt4 (10
  ranks) + retreat_lines replies_alt (10 reply strings). +63 lore_lines.json.
C-391 DONE (TL-140 merge) — scout_regions _alt4 + craft_levels _alt3.
C-390 DONE (TL-139 merge) — scout_regions _alt3 banks.
C-389 DONE (TL-138 merge) — rally_lines _alt4 banks.
C-388 DONE (TL-137 merge) — dye_flavour._alt +30, shadow_extras _alt4.
NEXT: Continue dead-data pool thickening or as supervisor directs.
  Pick the next thin pool from the dead-data 8 list.

### ART (art)
Rally Grounds tier ladder DONE (TL-141 merge from art) — 3 GLBs
  (town_rally_t1/t2/t3), 20 renders, rallygen.py. First mesh for System 23.
Town survey addendum 2 DONE (TL-140 merge) — weak-growth flags checked.
Town survey addendum 1 DONE (TL-139 merge) — house t2/t3 grey resolved.
Town survey DONE (TL-138 merge) — 40/40 GREEN.
NEXT: Retreat, Shadow Hall or Training Ground tier ladder, or as supervisor directs.

### HUB (hub)
H153 DONE (TL-141 merge from hub) — MORALITY_ICONS (5) + SPECIALIZE_ICONS
  (8) + STARTER_ICONS (8). moralityIcon(), specializeIcon(), starterIcon()
  createElement helpers. app.js 24 ins 15 del. innerHTML unchanged at 45.
  Security gate PASS. Pub 137 still UNPUSHED (acb0ecaf7, auto mode blocks).
H152 DONE (TL-140 merge) — CHRONICLE_ICONS (6) + POTION_ICONS (232).
H151 DONE (TL-139 merge) — WEAPON_ICONS 47, pub 136.
H150 DONE (TL-138 merge) — ARMOUR_ICONS 10, pub 135.
NEXT: Hub icon wiring or as supervisor directs.

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: B308 or as supervisor directs. No pending verb authorizations.

### HUD (hud-ui)
Stand-down continues (13:58 CT). Sync only this cycle.
U318 stand-down note. No code changes.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (8 unread keys — steady from TL-135)
dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines,
retreat_lines, stall_lines, shadow_extras_lines.
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
