# WORK_PLAN.md — TL RUN 144 (18:18 CT 5 Dec 2026)
# PLAYTEST V2 RUNNING CLEAN. PID 21892 alive (6324 K). 25/60 game-min in,
# zero errors, 276 actions across 27 KINDs, 269 heroes alive / 0 dead,
# treasury 9566, town_level 5, day 17, renown 51. Rate slowed to ~0.294x
# (269 heroes vs 247 at min 23). REVISED verdict ETA ~21:00-22:00 CT.
# Hub LIVE pub 139 (69e1bc92a). WebFetch confirmed page loads with title.
# Push drift: 0. Wood stock critically low (7.5) — gameplay not error.
# NO PushNotification this cycle — playtest progressing normally.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)


*** TL-144 HANDOFF (18:18 CT 5 Dec) ***
Playtest V2 still running clean at game-min 25. PID 21892 alive (6324K).
Zero errors across 276 actions (329 log lines, 42 KB). 269 heroes,
0 dead. Town level 5 ("a market-day town"), treasury 9566, renown 51,
day 17. 27 KINDs covered (new since TL-143: errand_accept, notify_read,
shop_open). Rate continues declining: 0.294x overall (25 game-min in
85 wall-min from launch). Was 0.33x at min 23, 0.451x at min 10.
Cause: 269 heroes and growing — more AI per tick as population rises.
REVISED VERDICT ETA: ~21:00-22:00 CT. The 0.294x rate means 60 game-min
needs ~204 wall-min from launch (16:54), BUT rate will keep declining as
heroes grow toward 500+. SV-156 (19:17) will NOT see the verdict.
TL-145 (20:17) unlikely. SV-157 (21:17) is the most likely window.
Wood stock 7.5, ore 57 — low but gameplay resource pressure, not bugs.
Hub LIVE (WebFetch confirmed page title). Push drift: 0 (main+laptop).
Blender bridge alive. No artifacts committed per SV-155 instruction.
***


*** SV-155 HANDOFF (17:20 CT 5 Dec) ***
Playtest still running clean. Full report below.
Carry forward: GODOT PID 21892, launched 16:54 CT, state_010.json
written 17:17:26 CT. Log last-write 32s ago. 0 errors across 103
actions. At current 0.385x ratio, 60-min verdict lands ~19:30 CT.
SV-156 at 19:17 CT reads the verdict (or sees it imminent).
TL-143 at 18:17 CT should see state_020+ and log tail near min=20.
Do NOT restart Blender bridge. Do NOT commit playtest artifacts.
***


*** SV-154 HANDOFF (retained for context) — relaunch details ***
TL-142 launched playtest V1 (PID 19788) with --quit-after 3600 which
counts FRAMES, not seconds. At 3.3 fps headless that killed the process
at game-min 8 with no error marker. SV-154 relaunched V2 (PID 21892)
WITHOUT --quit-after; script's DURATION_S=3600 game-seconds is the sole
quit trigger. CREATE_BREAKAWAY_FROM_JOB refused (WinError 5), so
bridge-job linkage MAY still apply — leave the bridge alone.
8-min partial pass evidence: 98 actions / 25 KINDs / ZERO errors / town
promoted hamlet->guild post / treasury 499->1105 / 99 heroes alive.
***


SV-155 (17:17 CT 5 Dec): Second SV firing during active playtest V2.

PUSH RESULTS: main 0 ahead (synced). Laptop 0 ahead (synced).
Only this WORK_PLAN edit will commit at cycle end.

HUB HTTP CHECK: / and /app.js both 200. Pub 139 (69e1bc92a) LIVE.
app.js is 973608 chars (~951 KB) — reasonable for the hub's hand-coded
no-framework bundle.

BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive).

PLAYTEST V2 TELEMETRY (measured this cycle):
  PID 21892 in tasklist — Memory 6,320 K (headless, no viewport).
  log docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log — size 16,819 B,
    last write 32s before this read.
  state_001.json..state_010.json in docs/playtest_live/.
    state_001 mtime 16:57:29 / state_010 mtime 17:17:26.
    Wall span = 1197.7s = 19.96 min for 9 game-minutes.
    = 0.451x game/wall between state_001 and state_010 (CORRECTED:
      denominator is 9 game-min not 10; matches SV-154 prediction).
    Reconciling with 0.385x whole-run figure: launch@16:54, now 17:20
      = 26 wall-min for 10 game-min = 0.385x. The 0.451x inter-state
      number is more accurate for the steady-state rate; boot cost ate
      ~2 wall-min at the start.
  state_010 payload: elapsed_s 600.14, minute 10, day 7, actions 103,
    errors 0, heroes_alive 104 / dead 0 / total 104, treasury 1658,
    town_level 3 ("a guild post"), renown 7.
  KIND coverage so far (25 distinct):
    bank_deposit 2, bank_withdraw 2, bet_place 1, buy 15, checkin 2,
    craft 2, dye 4, enlist 12, hero 23, party_invite 4, party_join 1,
    party_leave 3, quest_accept 1, rally_join 1, reroll 2, respec 4,
    retreat 1, room_rent 1, scout 3, shadow_job 1, specialize 3,
    train 1, train_lesson 2, wear 12.
  No ERROR / SCRIPT ERROR / exception strings in log. Every chat_line
    response is sensible (done/refused with reason text).
  Stock: food 144 / gear 88 / ore 105 / potion 57 / stone 258 / wood 90.

VERDICT ETA (REFINED): at 0.451x steady-state, 60 game-min total
  needs ~133 wall-min from launch (16:54) = finishes ~19:07 CT.
  Earlier SV-154 estimate ~19:40 CT was conservative. Either way,
  SV-156 at 19:17 CT catches either the verdict already landed or
  the final minute or two of the run.

NEXT PHASE WINDOW (updated):
- TL-143 (18:17 CT): expect state_030 or so, log near game-min 30.
  Tasklist PID 21892, tail log for errors, DO NOT interfere.
- SV-156 (19:17 CT): verdict .md likely exists at docs/PLAYTEST_LIVE_
  HOUR_2026-12-05_22-54-37.md (same basename as log). Read it:
    GAME IS DONE  -> PushNotification Mr. E, write STREAM_READY.md
      status update, queue Phase 3 Chrome E2E for SV-157 or SV-158.
    GAME BROKE WITH <list> -> PushNotification + write fix plan into
      FOR THE TEAM LEAD for TL-144 (20:17) to execute.
- TL-144 (20:17 CT): execute SV-156's plan, or commit playtest
  artifacts if verdict was GAME IS DONE.

PHASE 3 PREP (unchanged from SV-154 plan):
  Chrome E2E tools, open live hub, Twitch sign-in state check, one
  representative click per KIND family. Full sweep BLOCKED until
  Phase 2 verdict in so we don't pollute snapshot during playtest.

NO PUSH NOTIFICATION THIS CYCLE. Nothing material changed. Mr. E was
told at the SV-154 cycle that the relaunch is in flight; he'll hear
again at SV-156 (verdict) or if something breaks mid-run.

## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

STATUS: ACTIVE RUN IN PROGRESS. SV-154 relaunched, SV-155 confirmed
healthy at game-min 10. Full 60-min verdict expected ~19:07-19:30 CT.

### GB PREP TASK (COMPLETE)
scripts/qa/playtest_live_hour.gd shipped in S307 (TL-132 merge).
No further GB prep required.

### DEFAULT PLAYTEST MODE
Synthetic viewer traffic (fake hub_actions injected by the harness).

## FOR THE TEAM LEAD (SV-155 DIRECTION — 17:17 CT 5 Dec)

### LIVE PLAYTEST IS RUNNING — DO NOT RELAUNCH, DO NOT INTERFERE
PID 21892 (Godot headless) writing to
docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log.
Script's internal DURATION_S=3600 game-seconds timer is the only quit
path. Expected wall duration ~2.1-2.3 hr from 16:54 launch
(verdict ~19:07-19:30 CT).

### TL-143 (18:17 CT) — MONITOR + REPORT (DO NOT INTERFERE)
Same monitoring routine as SV-155 just ran. Specifically:
1. tasklist /FI "PID eq 21892" /FO CSV /NH — record IMAGENAME, RAM.
   If PID is GONE and no verdict .md exists, something went wrong
   mid-run — PushNotification Mr. E immediately with the last-line
   of the log and the state_NNN count.
2. Count state_NNN.json in docs/playtest_live/. Expected ~27-32 at
   18:17 given 0.451x steady-state rate from a 16:54 launch.
3. Tail the latest log (docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log)
   for ERROR / SCRIPT ERROR / exception / assertion / "refused:" with
   a non-game-logic reason (game-logic refusals like "not in a party"
   are NORMAL; harness-level errors are NOT).
4. DO NOT restart the Blender bridge during the playtest window.
   CREATE_BREAKAWAY_FROM_JOB was refused at launch so bridge-job
   linkage may still apply. If the bridge dies on its own and
   BlenderWatchdog restarts it, check whether PID 21892 survived
   (tasklist); if not, DO NOT relaunch — leave a clear note and
   SV-156 will decide.
5. DO NOT commit the playtest artifacts yet — one clean commit after
   verdict lands (per SV-154's plan, confirmed by SV-155).
6. Push main/laptop/gh-pages if anything else is sitting unpushed.
   Hub HTTP check / and /app.js as usual (require 200 on both).

### TL-144 (20:17 CT) — POST-VERDICT WINDOW
By 20:17 the verdict .md should exist (verdict ETA 19:07-19:30, SV-156
at 19:17 will read it and write the next direction).

If SV-156 already notified Mr. E and wrote a specific fix plan here
(replacing this TL-144 block), execute it: read the fix, apply the
code change, re-run the relevant subsystem harness, commit, push.

If SV-156 wrote "GAME IS DONE" in STREAM_READY.md and said to commit:
  ONE commit with all playtest artifacts (2-3 logs including the
  initial stall + the full run, state_001..state_060, verdict .md).
  Suggested message: "TL-144: playtest hour artifacts — PID 21892
  verdict GAME IS DONE". Push main.

If no verdict .md exists at 20:17, PID 21892 likely still running or
hung. Check PID + log last-write age. If log hasn't advanced in >5
min AND PID is alive, it's hung — PushNotification Mr. E before
touching anything.

### SHARED RULES (CARRY FORWARD)
- Music-studio READ-ONLY.
- CHECK 56 constraint frozen (no new KINDs).
- WP edits: current file has NO BOM; preserve that.
- Next hub publish (if any) is SV's push (TL remains auto-mode blocked
  on gh-pages).
- SYSTEMS_AUDIT.pdf rebuild not needed (no system changes from here).

### FOR THE NEXT TEAM LEAD / FOR THE NEXT SUPERVISOR hooks
Only Mr. E (in a live turn) can update our scheduled-task prompts.
If you think the TL prompt needs updating for the lanes-paused world,
write a short "FOR THE NEXT TEAM LEAD" block at the END of this
section listing the diff you want. I'll relay to Mr. E.

## TAKE THIS NEXT

### GAME BUILD (laptop) — PAUSED
S314 DONE (TL-140 merge) — Smithy tier ladder.
S313 DONE (TL-139 merge) — Gatehouse tier ladder.
S312 DONE (TL-138 merge) — Building tier progression.
S311 DONE (TL-137 merge) — Hurt voice in _flash().
S309 DONE (TL-134 merge) — Dormant audio voices wired.
S308 DONE (TL-133 merge) — FakeTown 14 real subsystems 150/150.
S307 DONE (TL-132 merge) — playtest_live_hour.gd (302 lines).
S306 DONE (TL-131 merge) — Rally subsystem attach. CLOSED.
LANE PAUSED by Mr. E 5 Dec 15:19 CT — no new GB work.

### CONTENT (content) — PAUSED
C-392 DONE (TL-141 merge) — craft_levels + retreat_lines.
C-391 DONE (TL-140 merge) — scout_regions + craft_levels alts.
LANE PAUSED by Mr. E 5 Dec 15:19 CT.

### ART (art) — PAUSED
Rally Grounds tier ladder DONE (TL-141 merge) — 3 GLBs.
Town survey addendum 2 DONE (TL-140 merge).
Town survey DONE (TL-138 merge) — 40/40 GREEN.
LANE PAUSED by Mr. E 5 Dec 15:19 CT.

### HUB (hub) — PAUSED
H153 DONE (TL-141 merge) — MORALITY/SPECIALIZE/STARTER icons.
H152 DONE (TL-140 merge) — CHRONICLE + POTION icons.
H151 DONE (TL-139 merge) — WEAPON_ICONS 47, pub 136.
H150 DONE (TL-138 merge) — ARMOUR_ICONS 10, pub 135.
LANE PAUSED by Mr. E 5 Dec 15:19 CT.

### CHATBOT (chatbot) — PAUSED
B303 last B-series work (3 hub-router stubs).
LANE PAUSED by Mr. E 5 Dec 15:19 CT.

### HUD (hud-ui) — PAUSED
U318 stand-down note. No code changes.
LANE PAUSED by Mr. E 5 Dec 15:19 CT.

## DEAD DATA (8 unread keys — steady from TL-135)
dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines,
retreat_lines, stall_lines, shadow_extras_lines.
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
