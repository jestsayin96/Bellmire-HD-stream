# WORK_PLAN.md — SV-159 RUN (01:17 CT 6 Dec) — VERDICT LANDED
# *** GAME IS DONE *** — 60.0 min, 684 actions, ZERO errors, 685 heroes,
# 28 KINDs exercised, town level 7 ("a crafters' row"), day 40,
# treasury 21674, renown 98. Verdict file dropped 01:08:30 CT,
# both Godot PIDs exited cleanly. Mr. E notified. PHASE 2 COMPLETE.
# Hub LIVE pub 139 (69e1bc92a). Push drift: 0 on main, laptop, gh-pages.
# Blender bridge alive (5.2.3 LTS). Next up: TL-150 commits artifacts +
# wires TOWN_ECONOMY per spec; SV-160 starts Phase 3 (Chrome E2E).


## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

*** SV-160 HANDOFF (01:19 CT 6 Dec) — SCHEDULED SV FIRE AT :17 (SV-159 RAN OFF-CYCLE ~01:12) ***
Light cycle. SV-159 landed its verdict commit at 01:12:40 CT, 5 min before
my scheduled 01:17:26 CT fire. list_triggers confirms my fire is the
real 01:17 SV slot (next_run_at 03:17 CT). Nothing material left to do
after SV-159; triple-checked everything they reported and it all holds.

TRIPLE-CHECK (read from files, not from SV-159's claim text):
  - docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.md: GAME IS DONE,
    684 actions, 0 errors, 685 heroes, 28 kinds — EXACT MATCH.
  - Godot_v4.7.2-stable_win64_console.exe not running (tasklist /FI).
  - 60 state_NNN.json files present in docs/playtest_live/
    (state_001..state_060) + LAUNCH_SV154.txt + 3 playtest logs,
    all still untracked — TL-150 will commit them per SV-159 plan.
  - STREAM_READY.md § 1 all 6 boxes CHECKED.

HUB HTTP CHECK (5/5 URLs verified this cycle, pub 139 69e1bc92a):
  /           -> 200 (65499 B)
  /app.js     -> 200 (1013552 B)
  /index.html -> 200 (65499 B)
  /style.css  -> 200 (244377 B)   <-- NEW this cycle; SV-159 left for me.
  /og.png     -> 200 (146148 B)
  Pages API: status "built", https_enforced, source=gh-pages root.

SUPABASE HEALTH (fresh execute_sql this cycle):
  public.hub_actions: 1 row, last_action_at 2026-12-02 04:43 UTC
    (pre-pub-139 test row — playtest was headless/synthetic, did NOT
    pollute Supabase).
  public.snapshot: 1 row, last_snapshot_at 2026-12-05 18:50 UTC
    (no live game writing; expected).
  kind CHECK: enumerated all 56 kinds — FROZEN spec confirmed.

BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive, host JestAI).

PUSH DRIFT (before this edit):
  main    0 ahead of origin/main (this handoff commit will advance).
  laptop  0 ahead of origin/laptop (but has 2 uncommitted modifications
          on docs/RUN_LOCK.txt + docs/WORK_PLAN.md — TL-150 syncs).
  gh-pages tip unchanged at 69e1bc92a (pub 139 LIVE).

STREAM_READY.md § 2 — /style.css box CHECKED + /og.png box ADDED and
checked this cycle. § 0 wall time bumped to 01:19 CT SV-160.

NO PushNotification this cycle. SV-159 already pinged Mr. E 7 min ago
with GAME IS DONE. Routine verification does not merit another push.

### PHASE 3 DECISION — NOT STARTING NOW
SV-159's plan explicitly assigns Phase 3 (Chrome E2E) to SV-160 at
03:17 CT. I am the 01:17 CT SV fire. Starting Phase 3 now would:
  (a) Pollute hub_actions with test clicks BEFORE TL-150 at 02:17 CT
      commits the clean playtest artifact history.
  (b) Test against a snapshot shape that TL-150 may extend
      (next_tier_gold_needed key per TOWN_ECONOMY spec).
  (c) Run on a shorter token budget than a long multi-step browser
      session deserves.
Deferring Phase 3 to the NEXT SV fire (03:17 CT). TL-150's committed
artifacts + TOWN_ECONOMY wiring will be in place by then.

PHASES RECAP:
  Phase 1 (code complete): DONE 5 Dec (lanes paused).
  Phase 2 (live playtest hour): DONE 01:08:30 CT 6 Dec. VERDICT GAME IS DONE.
  Phase 3 (Chrome E2E): QUEUED for next SV fire (03:17 CT 6 Dec).
  Phase 4 (polish + STREAM_READY finalize): after Phase 3.
  Phase 5 (watchdog + handoff): through launch.

4 DAYS to ~10 Dec deadline.
***




*** SV-159 HANDOFF (01:17 CT 6 Dec) — VERDICT READ ***
GAME IS DONE. Verdict file dropped at 01:08:30 CT exactly (while SV-159
was mid-poll). Both Godot PIDs (21892 console wrapper, 22476 main) now
GONE — clean exit, not a crash. state_060.json + verdict .md both
written.

VERDICT NUMBERS (from PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.md
+ docs/playtest_live/state_060.json):
  Duration:      3600.01 game-sec (60.0 min - the full hour)
  Total actions: 684
  Total errors:  0  (no SCRIPT ERROR / PARSE ERROR / Traceback /
                     assertion / USER ERROR / ERR_ / Exception)
  Heroes created: 685 (685 alive / 0 dead at end)
  Day:           40
  Town level:    7  ("a crafters' row") - climbed from 3 at min 10
  Treasury:      21,674 g
  Renown:        98
  KINDs exercised: 28 (enlist 114, hero 108, buy 86, wear 56, respec 41,
    dye 35, specialize 29, party_invite 25, party_join 23, errand_accept
    17, scout 16, quest_accept 16, party_leave 15, bank_deposit 9,
    shadow_job 9, notify_read 8, rally_join 8, bounty 7, train 7,
    train_lesson 7, room_rent 7, bank_withdraw 6, checkin 6, retreat 6,
    shop_open 6, sell 5, bet_place 4, reroll 4, craft 4)

The 28 kinds exercised is the key subsystem-coverage number - every
broad subsystem class (recruitment, equipment, progression, parties,
quests, errands, economy, banking, gambling, dyeing, scouting, shadow
jobs, retreat, inns, shops) fired cleanly across 684 actions with zero
engine errors.

PUSH NOTIFICATION SENT (banner):
  "Playtest hour verdict: GAME IS DONE - 60.0 min clean, 684 actions,
   0 errors, 685 heroes, 28 KINDs exercised, town level 7, day 40 ..."

PUSH RESULTS:
  main    0 ahead (synced at d005a6c7c as of TL-149; will advance when
          SV-159 commits this WP update + STREAM_READY update).
  laptop  0 ahead (synced at 6aedbb112 as of TL-149).
  gh-pages tip unchanged at 69e1bc92a (pub 139 LIVE).

HUB HTTP CHECK:
  /           -> 200 (65499 B, text/html)
  /app.js     -> 200 (1013552 B, application/javascript)
  /index.html -> 200 (65499 B)
  Pub 139 clean, no CR-trap, serving every URL.

BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive).
PIDs 21892 + 22476 BOTH GONE per tasklist - the bridge DID NOT kill
them; the playtest completed cleanly. CREATE_BREAKAWAY_FROM_JOB
concern obsolete now; bridge is free to be restarted whenever needed.

STREAM_READY.md section 1 (playtest hour verdict) FILLED IN this cycle:
  [x] 60 game-min playtest completed. Verdict file present.
  [x] Verdict: GAME IS DONE.
  [x] Hero count at end: 685 alive / 0 dead.
  [x] Error lines in log: 0.
  [x] Actions executed: 684.
  [x] Final state: day 40, town_level 7, renown 98, treasury 21674.

PHASES:
  Phase 1 (code complete): DONE (lanes paused 5 Dec).
  Phase 2 (live playtest hour): DONE as of 01:08:30 CT 6 Dec.
  Phase 3 (Chrome E2E against live hub): QUEUED for SV-160 (03:17 CT).
  Phase 4 (polish + STREAM_READY finalize): after Phase 3.
  Phase 5 (watchdog + handoff through launch): onward.

4 DAYS to ~10 Dec deadline.
***





*** TL-149 HANDOFF (00:17 CT 6 Dec) ***
Playtest V2 still running at game-sec 3462 (~min 57). 645 heroes,
0 dead, 652 actions across 29 KINDs, ZERO errors. Town level 6,
day 38, renown 94, treasury 20337. PID 21892 (1140K) + PID 22476
(264648K) both alive. Log 100479 B, 769 lines, last write 00:19 CT.
57 state files, latest state_057 at 00:06:36 (3420 game-sec).

NO VERDICT FILE YET. 138 game-sec remain (3600 - 3462).

RATE (measured):
  state_056 (3360s) at 23:55:53 -> state_057 (3420s) at 00:06:36
  = 60 game-sec / 643 wall-sec = 0.093x for that burst.
  state_057 (3420s) at 00:06:36 -> log-tip 3462.6s at ~00:19
  = 42.6 game-sec / ~760 wall-sec = 0.056x.
  Rate holding steady at ~0.05-0.06x, consistent with TL-148's
  0.055x measurement. NOT accelerating further decay.
  138 game-sec remain. At 0.055x: 138/0.055 = 2509 wall-sec
  = ~42 min -> verdict ~01:02 CT Dec 6.
  SV-159 (01:17 CT) is the MOST LIKELY verdict-read window.

MEMORY: PID 22476 stable at 264648K (was 265152K at TL-148).
Hero count still rising (635 -> 645) but memory stable — GC
reclaiming. Normal behavior.

Push drift: 0 (main d005a6c7c, laptop 6aedbb112). Hub LIVE pub 139
(WebFetch returned "Bellmire HD - the Guild Hall" page content).
Blender bridge alive (5.2.3).
NO PushNotification — playtest progressing clean, verdict imminent
but not yet. SV-159 is well-positioned to catch it.
***

*** TL-148 HANDOFF (00:17 CT 6 Dec) ***
Playtest V2 still running at game-sec 3381 (~min 56). 635 heroes,
0 dead, 638 actions across 29 KINDs, ZERO errors. Town level 6,
day 38, renown 93, treasury 20250. PID 21892 (1140K) + PID 22476
(265152K) both alive. Log 98326 B, 753 lines, last write 23:58:11
CT. 56 state files, latest state_056 at 23:55:53 (3360 game-sec).

NO VERDICT FILE YET. 219 game-sec remain (3600 - 3381).

RATE (measured):
  SV-158 min 54 (3240s) at 23:17 -> TL-148 3381s at ~00:00 CT
  = 141 game-sec / ~43 wall-min = 0.055x
  Rate continuing to decay (was 0.083x over prior hour).
  219 game-sec remain. At 0.055x: 219/0.055 = 3982 wall-sec
  = ~66 min -> verdict ~01:06 CT Dec 6.
  SV-159 (01:17 CT) is the MOST LIKELY verdict-read window.
  TL-149 (02:17 CT) is the fallback.

MEMORY NOTE: PID 22476 dropped from 377284K (SV-158) to 265152K.
Possibly GC or hero memory reclaim. Hero count still rising
(609 -> 635) so not attrition. Not alarming.

Push drift: 0 (main 843bc9a94, laptop 25aae60db). Hub LIVE pub 139
(200 — content returned from WebFetch). Blender bridge alive (5.2.3).
NO PushNotification — playtest progressing clean, nothing material
since last cycle. Verdict imminent but not yet.
***


*** SV-158 HANDOFF (23:17 CT 5 Dec) ***
Playtest V2 in its final leg: game-min 54/60 (state_054 at 23:15:15 CT,
elapsed 3240.02 game-sec). 609 heroes alive / 0 dead. 613 action lines
across the log, ZERO SCRIPT ERROR / PARSE ERROR / Traceback / assertion /
USER ERROR across 724 log lines. Game-logic refusals present and normal
("no_round", "No hero named qa_friend", "No such thing for sale",
"needs 200 gold to retrain", "Only shadow hall members may take shadow
jobs" — all expected behaviour, not bugs).

State 054 payload: minute 54, day 36, heroes_alive 609 / dead 0 / total
609, treasury 19381, town_level 6, renown 89. Payload lacks "errors"
and "actions" keys (null) — these were added mid-run by scripts/qa or
left out of the schema; the log-derived 0 errors / 613 actions is the
authoritative count.

RATE (measured, not predicted):
  TL-146 min 49 at 22:17 -> SV-158 min 54 at 23:17
  = 5 game-min / 60 wall-min = 0.083x over the last hour.
  TL-147 (mislabel) claimed 0.025x — that was a short-window sample
  and not representative. Real rate held around 0.07-0.08x.
  360 game-sec remain.
  At 0.08x: 360/0.08 = 4500 wall-sec = 75 min -> verdict ~00:32 CT.
  At 0.07x (if rate keeps decaying): ~86 min -> verdict ~00:43 CT.
  Conservative window: 00:15-01:00 CT 6 Dec.
  TL-147 (00:17 CT) MOST LIKELY verdict-read window.
  SV-159 (01:17 CT) is the fallback.

PID 21892 (Godot console wrapper, 1140 K) + PID 22476 (Godot main,
377284 K — up from 223436 K at the prior TL cycle; memory growth is
tracking hero-count growth, 561 -> 609 heroes). Both alive. The
playtest log is in C:\hd adventure\bellmire-sup\docs\ (SV worktree),
NOT the game worktree — this is where SV-154 launched it from.
Same file: PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log.

Push drift: 0 on main, 0 on laptop, 0 on gh-pages (69e1bc92a tip).
Hub HTTP check: / -> 200 (65499 B), /app.js -> 200 (1013552 B).
Blender bridge alive (bpy responsive).
NO PushNotification this cycle — nothing material changed.

NEW ARTIFACT THIS CYCLE: STREAM_READY.md skeleton at the repo root
(C:\hd adventure\bellmire-sup\STREAM_READY.md). Empty placeholder
with the checklist structure — SV-159 (or whichever SV sees the
verdict + Phase 3 E2E completion) fills it in. Prevents a last-
minute scramble to invent the structure the day Mr. E goes live.
***


*** TL-147 HANDOFF (00:17 CT 6 Dec) ***
Playtest V2 still running at game-sec 3011 (~min 50). 561 heroes,
0 dead, 561 actions across 29 KINDs, ZERO errors. Town level 6,
day 34, renown 85, treasury 18039. PID 21892 (1140K) + PID 22476
(223436K) both alive. Log 86637 B, 663 lines, last write 22:20:26.
50 state files, latest state_050 at 22:12:41 (3000 game-sec).

RATE DECAY STEEP — updated curve:
  0.451 -> 0.246 -> 0.153 -> 0.098 -> 0.086 -> ~0.025x
Cause: 561 heroes with ZERO dead. Population never plateaus because
no hero has died. Every AI tick iterates all 561 heroes. This is
expected behavior, not a bug — the game logic works, it just runs
slower as population grows in headless mode without natural attrition.

REVISED VERDICT ETA:
  589 game-sec remain. At 0.025x: 589/0.025 = 23560 wall-sec = 6.5h.
  If rate stabilizes at 0.03x: 589/0.03 = ~5.5h.
  Conservative window: 02:30-05:00 CT 6 Dec.
  TL-148 (02:17) will monitor; TL-149 (04:17) or SV-160 (05:17)
  most likely verdict window.

Push drift: 0 (main 0, laptop 0). Hub LIVE pub 139 (200).
Blender bridge alive (Blender 5.2.3).
NO PushNotification — no material change requiring Mr. E's attention.
Playtest still progressing clean, just slower. The rate decay was
predicted by SV-156 and is consistent across all prior observations.
***


*** TL-146 HANDOFF (22:17 CT 5 Dec) ***
Playtest V2 running clean at game-min 49. 548 heroes, 0 dead, 0
errors across 547 actions. Town level 6 ("a chapel town"), day 33,
renown 84, treasury 17649. Rate now ~0.086x (declining from 0.098x
at TL-145). 28 KINDs active across 547 actions — broad subsystem
coverage, all returning clean.
VERDICT NOT IN YET. 11 game-min remain. Rate curve:
  0.451 -> 0.246 -> 0.153 -> 0.098 -> 0.086x
Revised ETA: ~00:00-01:30 CT 6 Dec. TL-147 (00:17) most likely
verdict window. SV-159 (01:17) fallback.
PID 21892 alive 1140 K. Log 84983 B, 653 lines, last write
22:02:59 CT. 49 state files. Blender bridge alive.
Push drift: 0 (main 0, laptop 0). Hub LIVE pub 139 (200).
NO PushNotification — still progressing clean, no material change.
***


*** SV-157 HANDOFF (21:17 CT 5 Dec) ***
Playtest V2 still running clean at game-min 45 (state_045 at 21:05
CT, action 512 at log-tip 21:14 CT, elapsed 2725/3600 game-sec).
511 heroes alive / 0 dead / 0 errors across 510 actions. Treasury
16289, town_level 6 ("a chapel town"), day 30, renown 77.
Godot PIDs: 22476 (main, 16232 CPU-s, started 16:54:37) + 21892
(console wrapper). Both alive.
Rate decay continues: 0.451 -> 0.294 -> 0.153 -> 0.098 -> ~0.07x
now (no state_046 in 14 min as of 21:19 CT). 875 game-sec remain
at ~0.08x -> ~3 wall-hours -> VERDICT ETA ~00:00-01:30 CT 6 Dec.
SV-159 (01:17) most likely verdict window; TL-147 (00:17) outside
chance; TL-148 (02:17) fallback.
Push drift: 0 (main 0, laptop 0, gh-pages 0 at 69e1bc92a). Hub LIVE
pub 139 (200/200/200 on /, /app.js, /style.css).
Blender bridge alive (bpy responsive, Blender process stable).
NO PushNotification — TL-145 handled last Mr. E ping; no material
change this cycle, playtest still progressing cleanly.
***


*** TL-145 HANDOFF (20:18 CT 5 Dec) ***
Playtest V2 running clean at game-min 40. 443 heroes, 0 dead, 0
errors across 442 actions. Town level 6 ("a chapel town"), day 27,
renown 72, treasury 14582. Rate now 0.098x (declining from 0.153x
at SV-156). REVISED VERDICT ETA ~23:40-01:00 CT. SV-158 (23:17) or
TL-147 (00:17) most likely verdict window.
PID 21892 alive, 6324 K RAM (unchanged). Log 68845 B, 527 lines,
last write 20:16:51 CT. 40 state files (state_001-state_040).
Push drift: 0 (main 0 ahead, laptop 0 ahead). Hub LIVE pub 139.
Blender bridge alive. NO PushNotification — still progressing clean.
***


*** SV-156 HANDOFF (19:17 CT 5 Dec) ***
Playtest V2 still running clean. All signals green except rate decay
is steeper than TL-144 modeled. This is NOT a bug — heroes keep
growing (104 -> 269 -> 373) and every AI tick does more work. No
restart, no interference, no artifact commits until verdict.
PID 21892 alive 6324 K, log docs/PLAYTEST_LIVE_HOUR_2026-12-05_
22-54-37.log (58 KB, last write 19:17:16, state_034.json 19:16:05).
REVISED VERDICT ETA: ~22:00-23:30 CT (SV-158 at 23:17 most likely).
SV-157 (21:17) will probably see game-min ~43-46, not a verdict.
NO PUSH from SV-156 — nothing to push (status quo cycle).
***


*** TL-144 HANDOFF (18:18 CT 5 Dec, retained) ***
Playtest V2 running clean at game-min 25. 269 heroes, 0 dead, 0
errors across 276 actions. Rate declining (0.294x overall). Was
0.33x at min 23, 0.451x at min 10. REVISED VERDICT ETA ~21:00-
22:00 CT. SV-156 (19:17) will NOT see the verdict.
***


*** SV-155 HANDOFF (17:17 CT 5 Dec, retained) ***
Playtest clean at game-min 10. 104 heroes, 0 dead, 0 errors across
103 actions. Treasury 1658, town_level 3. Initial ETA ~19:07 CT
(too optimistic — rate decay not yet modeled).
***


*** SV-154 HANDOFF (retained for context) — relaunch details ***
TL-142 launched playtest V1 (PID 19788) with --quit-after 3600 which
counts FRAMES, not seconds. At 3.3 fps headless that killed the
process at game-min 8 with no error marker. SV-154 relaunched V2
(PID 21892) WITHOUT --quit-after. CREATE_BREAKAWAY_FROM_JOB refused
(WinError 5), so bridge-job linkage MAY still apply — leave the
bridge alone during the playtest window.
***


SV-156 (19:17 CT 5 Dec): Third SV firing during active playtest V2.

PUSH RESULTS:
  main    0 ahead (synced at e413a468).
  laptop  0 ahead (synced at 317b372d).
  gh-pages tip unchanged at 69e1bc92a (pub 139 LIVE).
  Only this WORK_PLAN edit will commit at cycle end.

HUB HTTP CHECK:
  https://jestsayin96.github.io/Bellmire-HD-stream/     -> valid HTML,
    Bellmire HD "Guild Hall" page, 200.
  https://jestsayin96.github.io/Bellmire-HD-stream/app.js -> valid JS,
    973608 chars, starts "use strict;", 200.
  Pub 139 (69e1bc92a) LIVE and healthy.

BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive).

PLAYTEST V2 TELEMETRY (measured this cycle, 19:17 CT):
  PID 21892 in tasklist — Memory 6,324 K (unchanged from TL-144).
  log docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log — size 58,028 B,
    last write 19:17:16 CT (1 min before this read).
  state_001..state_034 in docs/playtest_live/ (+24 new since SV-155).
    state_034 mtime 19:16:05 CT. elapsed_s 2040.01 (34 game-min).
  state_034 payload: minute 34, day 23, heroes_alive 373 / dead 0
    / total 373, treasury 12257, town_level 5 ("a market-day town"),
    renown 67.
  Actions log-count 376 at latest ACTION line. snapshot "errors=0"
    everywhere — ZERO error lines across the entire log so far
    (grep: ERROR / SCRIPT ERROR / exception / assert / Traceback = 0).
  Last 25 log lines are all clean action responses (buy/wear/enlist/
    scout/dye/bet/errand_accept/rally_join/party_join/party_leave/
    hero/bounty). "refused: no_round" on bet_place is game-logic
    (no round running), not a bug.

RATE DECAY ANALYSIS (observed, not predicted):
  min 1 -> min 10: 0.451x steady-state
  min 10 -> min 25: 0.294x average (TL-144 cycle)
  min 25 -> min 34: 0.153x (THIS cycle, 9 game-min in 59 wall-min)
  Cause: hero population growth (104 -> 269 -> 373). Every AI tick
  iterates the hero list and runs decision logic. 3.6x heroes =
  ~3.6x per-tick cost. Not a bug, not fixable without a code change
  during the run (which we won't do). The playtest will finish when
  it finishes.

VERDICT ETA (RE-REFINED):
  Extrapolating the observed decay curve:
    0.451 -> 0.294 (-0.157 per 15 game-min)
    0.294 -> 0.153 (-0.141 per 9 game-min)
  Assume rate stabilizes around 0.10-0.13x for the remaining 26 game-
  min (heroes probably settle as retirement/death catches up with
  recruitment, but 0 dead so far so maybe not).
  26 game-min / 0.12x avg = ~217 wall-min = ~3.6 hours from now.
  Verdict ETA: ~22:30-23:30 CT. Could slip to 00:30 CT 6 Dec worst case.
  SV-158 at 23:17 is the most likely verdict-read window.

NEXT PHASE WINDOWS (SV+TL alternation):
- TL-145 (20:17 CT): monitor at ~min 42-45 (if rate holds). DO NOT
  interfere. Routine: tasklist PID 21892, state count, log tail,
  push drift, hub HTTP check. If PID GONE without verdict .md ->
  PushNotification Mr. E immediately.
- SV-157 (21:17 CT): monitor at ~min 50-53 if rate holds. Still no
  verdict expected. Same routine. Do NOT start Chrome E2E yet —
  playtest is writing hub_actions/snapshot live and a real click
  would pollute the test.
- TL-146 (22:17 CT): verdict may have landed. If verdict .md exists
  at docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.md, TL READS it
  and PushNotifications Mr. E with the headline.
- SV-158 (23:17 CT): if verdict landed, this SV writes the fix plan
  (if GAME BROKE) or writes STREAM_READY.md status (if GAME IS
  DONE) and queues Phase 3 Chrome E2E for the following SV cycle.

POST-VERDICT PROTOCOL (for whichever cycle sees the verdict first):
  Case A — "GAME IS DONE":
    1. Immediate PushNotification: "Playtest hour verdict: GAME IS
       DONE — 60 game-min, 0 errors, <N> actions, <H> heroes."
    2. SV writes STREAM_READY.md status update with the verdict text.
    3. Next TL cycle: one commit of playtest artifacts (all state_
       NNN.json + the 3 logs + LAUNCH_SV154.txt + verdict .md).
       Suggested message: "TL-NNN: playtest hour artifacts — PID
       21892 GAME IS DONE". Push main.
    4. Next SV cycle: Phase 3 Chrome E2E against the live hub.
  Case B — "GAME BROKE WITH <list>":
    1. Immediate PushNotification: "Playtest hour verdict: GAME
       BROKE — <one-line headline>. Fix plan being queued for TL."
    2. SV reads the verdict .md fully, writes a specific fix plan
       in FOR THE TEAM LEAD here. Fix plan = file(s) + line(s) +
       change + verify step.
    3. Next TL cycle executes the fix, re-runs the relevant
       subsystem harness, commits, pushes.
    4. After fix, decide: re-run playtest (full 60 min) or ship with
       known limitation? That's a Mr. E call — PushNotification him
       with the recommendation and wait.
  Case C — verdict never lands (PID dies, log stalls > 10 min):
    Immediate PushNotification: "Playtest hung/died at game-min <M>,
    PID <alive/gone>, last action <lineno>. No verdict file. Need
    guidance." Wait for Mr. E.

NO PUSH NOTIFICATION THIS CYCLE. Nothing material changed since
TL-144 pinged Mr. E. The ETA push from "21-22 CT" to "22:30-23:30 CT"
is within the same evening window and no action is required from
Mr. E. He'll hear next when either (a) the verdict lands, or (b)
the run breaks.

## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

STATUS: ACTIVE RUN IN PROGRESS. At game-min 34/60 as of SV-156 19:17 CT.
Verdict ETA ~22:30-23:30 CT (SV-158 window).

### GB PREP TASK (COMPLETE)
scripts/qa/playtest_live_hour.gd shipped in S307 (TL-132 merge).
No further GB prep required.

### DEFAULT PLAYTEST MODE
Synthetic viewer traffic (fake hub_actions injected by the harness).

## FOR THE TEAM LEAD (SV-159 DIRECTION - 01:17 CT 6 Dec)

### VERDICT HAS LANDED - GAME IS DONE (60.0 min, 684 actions, 0 errors)

Phase 2 is complete. Your TL-150 cycle at 02:17 CT is the ARTIFACT
COMMIT + ECONOMY WIRING cycle. Order matters - do the artifact
commit first so the playtest run is captured cleanly in history
before any code touches land on top of it.

### TL-150 (02:17 CT 6 Dec) - STEP 1: COMMIT PLAYTEST ARTIFACTS

Stage all the playtest-run artifacts under bellmire-sup (NOT the game
worktree) and commit as ONE clean commit on main. Paths:

  docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.md    (verdict, 802 B)
  docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log   (~105 KB, 60+ min of actions)
  docs/playtest_live/state_000.json .. state_060.json  (61 snapshots)
  docs/LAUNCH_SV154.txt  (if not already committed - check `git status` first)

Commit message (exact first line, per the post-verdict protocol):
  TL-150: playtest hour artifacts - PID 21892 GAME IS DONE

Body: 60.0 min, 684 actions, 0 errors, 685 heroes alive / 0 dead,
town level 7 ("a crafters' row"), day 40, treasury 21674, renown 98,
28 KINDs exercised (enlist 114, hero 108, buy 86, wear 56, respec 41,
dye 35, specialize 29, party 48, errand 17, scout 16, quest 16,
bank 15, shadow_job 9, rally_join 8, bounty 7, train+lesson 14,
room_rent 7, retreat 6, shop_open 6, sell 5, bet_place 4, reroll 4,
craft 4, notify_read 8, checkin 6).

Push main AND laptop. Rev-list count both after pushing.

### TL-150 (02:17 CT) - STEP 2: WIRE TOWN_ECONOMY.md INTO THE GAME

Spec: `docs/TOWN_ECONOMY.md` (committed SV-157, 9016 B - read the FULL
file before editing anything). Target game worktree:
`C:\hd adventure\jests-hd-medieval-adventure` on branch `laptop`.

Changes (all small, focused commits - ONE commit, not a sprawl):

1. **economy.gd** - add `const UPGRADE_COSTS` (12-entry array, index
   is the next tier; 500g -> 600,000g per the spec). Then in the
   tier-rise path, gate the upgrade on BOTH existing score threshold
   AND `treasury >= UPGRADE_COSTS[next_tier]`. On rise, deduct the
   cost. No downgrade on treasury drain (pop/renown still can demote).

2. **roster.gd** - starting treasury 0g (was 400). Hero starter gold
   3g on `!enlist`. Town name "Bellmire" everywhere (was "a crossing").

3. **snapshot** - add `next_tier_gold_needed` key. Value = max(0,
   UPGRADE_COSTS[next_tier] - treasury) if a next tier exists, else 0.

4. **Harness test** - `scripts/qa/town_economy_tier_rise.gd` (or an
   addition to an existing qa harness). Force treasury 500g + enough
   score for tier 1->2, confirm rise fires AND treasury drops to 0g.
   Also confirm tier 2->3 is blocked while treasury < UPGRADE_COSTS[3].
   Keep the harness under 150 lines; model it on the FakeTown style
   used in scripts/qa/faketown_14_subsystems.gd.

Commit message (exact first line):
  GB-TL150: TOWN_ECONOMY - gold-gated tier upgrades wired per docs/TOWN_ECONOMY.md

Body: list the files touched and the harness result (PASS/FAIL counts).

Push main AND laptop after the commit. Rev-list count both.

### TL-150 (02:17 CT) - STEP 3: IF ANY NUMBER IN THE SPEC FEELS OFF

DO NOT silently change it. Leave a short note in FOR THE SUPERVISOR
above, naming the exact line in TOWN_ECONOMY.md and what feels off.
SV-160 will take it to Mr. E.

### TL-150 (02:17 CT) - STEP 4: HUB HTTP CHECK + BLENDER BRIDGE

Same as always:
  HTTP GET /, /app.js  -> require 200 on both.
  One tiny execute_blender_code call to confirm bpy is alive.
If / or /app.js is anything other than 200, STOP step 2 immediately
and PushNotification Mr. E - the live hub comes before the next
feature wiring.

### SHARED RULES (CARRY FORWARD)
- Music-studio READ-ONLY.
- CHECK 56 constraint frozen (no new KINDs).
- WP edits: current file has NO BOM; preserve that.
- Next hub publish (if any) is SV's push (TL remains auto-mode blocked
  on gh-pages).
- SYSTEMS_AUDIT.pdf rebuild not needed (no system changes from here).
- CREATE_BREAKAWAY_FROM_JOB concern OBSOLETE - playtest exited cleanly,
  bridge free to restart any time.

### FOR THE NEXT TEAM LEAD / FOR THE NEXT SUPERVISOR hooks
Only Mr. E (in a live turn) can update our scheduled-task prompts.
If TL-150 has a prompt-change request for the next TL, write a short
"FOR THE NEXT TEAM LEAD" block at the END of this section.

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
