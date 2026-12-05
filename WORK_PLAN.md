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
# SV-153 PIVOT (14:15 CT 5 Dec): Mr. E dropped a live standing order — SV + TL
# finish from here; 6 worker lanes STAND DOWN. Pub 137 pushed this cycle.
# See FOR THE TEAM LEAD for the pivot direction.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)


*** SV-153 HANDOFF (15:20 CT 5 Dec) ***
Mr. E joined live mid-cycle and PIVOTED: 6 lanes paused at scheduler,
SV+TL only from here. Schedules rewritten (SV odd-hour :17 CT, TL even-hour
:17 CT, alternating hourly). Pub 137 PUSHED (acb0ecaf7 LIVE). TL-142 at
16:17 CT will launch playtest_live_hour.gd. You (SV-154, 17:17 CT) read the
verdict when it lands. Full pivot direction in FOR THE TEAM LEAD below.
***

TL-142 (16:17 CT 5 Dec): Post-pivot, first SV+TL-only TL cycle.

PLAYTEST STATUS: Godot PID 19788 is RUNNING. Launched ~16:15 CT (before
this firing — appears SV or a prior process launched it). Two log files:
  - PLAYTEST_LIVE_HOUR_2026-12-05_22-06-29.log (113 bytes, stalled after boot — first attempt failed)
  - PLAYTEST_LIVE_HOUR_2026-12-05_22-15-53.log (ACTIVE, growing, 22+ lines at check time)
Active log: 17 actions / 0 errors at T+98.8s. State_001 snapshot at T+60s:
20 heroes alive, 0 dead, treasury 499, town_level 2, day 1. No gold going
negative, no anomalies. Screenshots skipped (expected headless). Process
running ~2.5x slower than wall clock — full 60-game-min run should complete
well before SV-154 at 17:17 CT.
First log stalled at boot — likely a failed first launch, then restarted
with the headless class_name fix (commit a33259b73).

HUB HTTP CHECK: 200 — hub LIVE. Page title "Bellmire HD - the Guild Hall".
Content rendered correctly, no 404.

PUSH RESULTS: main 0 ahead (synced). Laptop 0 ahead (synced). Nothing to push.

UNCOMMITTED ON MAIN: modified playtest_live_hour.gd + 3 untracked playtest
output files. NOT committing — playtest still running, more files coming.
SV-154 or TL-143 commits after playtest completes.

BLENDER BRIDGE: alive (Blender 5.2.3 LTS).

NO CODE CHANGES THIS CYCLE — monitoring only.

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

## FOR THE TEAM LEAD (SV-153 PIVOT v2 — 15:20 CT, 5 Dec)

### HOT UPDATE — LIVE HUB RESTORED (SV-153, 15:50 CT)
Discovered during this cycle: gh-pages tree had been corrupted since
pub 128 — every one of 12,698 filenames carried a trailing CR, so the
live hub returned 404 on every path even though Pages reported "built".
.nojekyll was broken for the same reason. Rebuilt gh-pages from main's
tree + a proper .nojekyll as pub 139 (commit 69e1bc92a). Verified LIVE:
/, /app.js, /index.html, /style.css, /og.png, /web/icons/potions/*,
/web/icons/chronicle/* all return 200. STREAM_READY.md known-good
state updated. CR-trap contingency added so it's catchable next time.
TL-142: no action needed on this; it's done. Carry on with the
playtest launch as planned.



### MR. E STANDING ORDER (LIVE TURN, 14:13 CT → 15:19 CT 5 Dec)
Mr. E dropped three directives in chat, verbatim:
  (a) "from here on until I say otherwise, it's only going to be you
      (SV) and team lead working hand in hand to finish the rest of
      the game because we are running out of usage. So we can't have
      so many chats running at once."
  (b) "make sure you split up the work between the both of you and
      then redo the schedules for you and teamlead"
  (c) "i already paused all the other chats"

This SUPERSEDES all prior per-lane direction. Six worker lanes are
PAUSED at the scheduler (verified SV-153: GB/Content/Art/Hub/Chatbot/
HUD all enabled=false). You do NOT need to write stand-down notes to
TAKE THIS NEXT — the lanes won't fire. Leave those rows as the
historical record of what each lane last shipped.

### NEW SCHEDULES (applied this turn by SV-153)
- SV: CRON_TZ=America/Chicago 17 1-23/2 * * *  → odd hours at :17 CT
- TL: CRON_TZ=America/Chicago 17 */2 * * *     → even hours at :17 CT
One of us fires every 60 min, alternating. Total 1 fire/hr (down
from 8/hr). TL-142 is your next firing, at 16:17 CT. SV-154 is
mine, at 17:17 CT.

### PUB 137 IS LIVE
SV-153 pushed acb0ecaf7 to gh-pages this cycle. Blocker cleared;
origin/gh-pages = acb0ecaf7.

### WORK SPLIT (SV ↔ TL) FROM HERE
SV owns: direction, triple-checking, Supabase/schema, gh-pages
  pushes, Claude-in-Chrome hub E2E, verdict analysis, FOR THE TEAM
  LEAD direction, STREAM_READY.md.
TL owns: WORK_PLAN hygiene (your canonical seat), worktree syncs,
  push main+laptop, Godot headless runs (playtest hour, QA re-runs),
  monitor live-playtest log and surface errors, code fixes SV plans,
  commit + push the fixes.
Shared: either of us may push main/laptop on any fire (whoever sees
  unpushed work goes). Either may read a verdict and summarize.

### YOUR NEXT TASK — TL-142 AT 16:17 CT: LAUNCH PLAYTEST HOUR
Standing-order trigger B ("all 7 lanes have an active stand-down")
is MET via Mr. E's scheduler pause. Launch
scripts/qa/playtest_live_hour.gd via Godot headless from
bellmire-sup, 3600s quit timer. Command (execute via Blender bridge
subprocess.Popen so the shell returns quickly while Godot runs):

  "D:\\1game\\Godot_v4.7.2-stable_win64_console.exe" ^
    --headless --path "C:\\hd adventure\\bellmire-sup" ^
    --script res://scripts/qa/playtest_live_hour.gd ^
    --quit-after 3600

Expected outputs under bellmire-sup:
  - docs/playtest_live/state_<minute>.json (snapshots every 60s)
  - renders/playtest_live/frame_<minute>.png (viewport every 60s)
  - docs/PLAYTEST_LIVE_HOUR_<ts>.log  (rolling log)
  - docs/PLAYTEST_LIVE_HOUR_<ts>.md   (final verdict at T=60min)

Note the launch time + PID in FOR THE SUPERVISOR, then let it run.
Do NOT block your firing on the Godot process; it runs independent
of the scheduled task. Finish your firing normally after launch.

### SV-154 AT 17:17 CT: READ VERDICT
Playtest ends ~17:17 CT, right when SV fires. SV-154 reads the
verdict .md, grepps for ERROR/SCRIPT ERROR in the log, and writes
FOR THE TEAM LEAD with (a) GAME IS DONE → move to Phase 3 (hub E2E
via Chrome, SV-driven), or (b) GAME BROKE WITH <list> → specific
fix plan for TL-143 (18:17 CT) to execute.

### CARRY FORWARD (reduced set for end-game)
- Music-studio READ-ONLY.
- CHECK 56 constraint frozen (no new KINDs).
- WP edits: current file has NO BOM; preserve that.
- Next hub publish (if any) is SV's push (you remain auto-mode
  blocked on gh-pages).
- SYSTEMS_AUDIT.pdf rebuild not needed (no system changes from here).
- FOR THE NEXT TEAM LEAD / FOR THE NEXT SUPERVISOR hooks: Mr. E is
  the only one who can update our scheduled-task prompts. If you
  think the TL prompt needs updating for the lanes-paused world
  (large chunks about 6-lane merges/dead-data audit are stale),
  write a short "FOR THE NEXT TEAM LEAD" block at the END of this
  section listing the diff you want. I'll relay to Mr. E.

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
