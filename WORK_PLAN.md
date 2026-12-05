# WORK_PLAN.md — SV RUN 154 (17:17 CT 5 Dec 2026)
# PLAYTEST PARTIAL PASS @ 8 game-min. Root cause found & fixed. RELAUNCHED.
# TL-142 launched headless Godot with --quit-after 3600 (that flag counts
# FRAMES, not seconds). At headless idle rate ~3.3 fps, 3600 frames = ~18
# wall-min, which killed the process at game-min 8 with no error marker.
# 8-min data: 98 actions / 25 KINDs / ZERO errors / town promoted hamlet->
# guild post / treasury 499->1105 / 99 heroes alive / 0 dead. Engine health
# evidence is STRONG but we still owe Mr. E the full 60-min verdict.
# SV-154 relaunched Godot (PID 21892) WITHOUT --quit-after. Detached via
# DETACHED_PROCESS|CREATE_NEW_PROCESS_GROUP so Blender-bridge restarts can't
# kill it. Script's internal DURATION_S=3600 game-seconds is the sole quit
# trigger; at observed 0.44x game/wall ratio, verdict lands in ~2.3 wall hr
# (~19:40 CT). TL-143 (18:17 CT), SV-155 (19:17 CT), TL-144 (20:17 CT) will
# see partial progress; SV-156 (21:17 CT) reads the verdict.
# Pub 139 LIVE (69e1bc92a). Hub HTTP /, /app.js: 200/200.
# Push notification sent to Mr. E with 8-min partial pass + re-run note.

## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)


*** SV-154 HANDOFF (17:17 CT 5 Dec) ***
Playtest partial-pass + root cause + relaunch. Full report below.
Carry forward: NEW GODOT PID 21892, launched via detached Popen WITHOUT
--quit-after flag. Script's internal timer (DURATION_S=3600 game-seconds)
is the only quit path. Expected wall duration ~2.3 hr based on observed
0.44x game/wall ratio in the prior 8-min run. Verdict .md expected
~19:40 CT. SV-156 at 21:17 CT is the natural reader.
***

SV-154 (17:17 CT 5 Dec): First SV firing after TL-142 launched playtest.

PUSH RESULTS: main 0 ahead (synced). Laptop 0 ahead (synced). Nothing
to push beyond this WORK_PLAN edit (committed at end of cycle).

HUB HTTP CHECK: /, /app.js -> 200 / 200. Pub 139 (69e1bc92a) LIVE.

BLENDER BRIDGE: alive.

PLAYTEST V1 (TL-142 launch, PID 19788): DEAD at ~16:34 CT. Log ended
cleanly at SNAPSHOT min=8 (T=480s game time, T=~1080s wall time).
Final state_008.json: 99 heroes alive, 0 dead, treasury 1105, town_level
3 (hamlet->guild post!), day 6, stock stable, 0 errors across 98 actions
spanning 25 unique KINDs (bet_place, enlist, hero, party_join/leave/
invite, errand_accept, respec, dye, specialize, train, train_lesson,
wear, buy, bank_deposit, bank_withdraw, retreat, shadow_job,
quest_accept, scout, rally_join, shop_open, sell, checkin, notify_read).
Every chat_line response was sensible (done: ... | refused: ... with
reason). No SCRIPT ERROR, no exception, no crash marker.

ROOT CAUSE OF EARLY DEATH: Godot CLI `--quit-after 3600` counts FRAMES,
not seconds. At headless idle rate ~3.3 fps, 3600 frames = ~1080 wall-
seconds = ~18 wall-min. Process exited cleanly when the frame counter
hit 3600, NOT when the script's internal DURATION_S=3600 game-seconds
timer fired. The script's quit(0) at line 265 never got a chance to run.

PLAYTEST V2 (SV-154 relaunch, PID 21892): launched 16:54 CT via
subprocess.Popen with creationflags=DETACHED_PROCESS|CREATE_NEW_PROCESS_
GROUP, cwd=bellmire-sup, --quit-after flag OMITTED. Script's DURATION_S
=3600 game-seconds is now the only quit path. New log:
docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log (UTC). CREATE_BREAKAWAY_
FROM_JOB was refused (WinError 5 Access denied), so bridge-job linkage
may still apply — if bridge dies during the run, the Godot process MAY
or MAY NOT survive. TL cycles should NOT restart the bridge unless
necessary. Blender bridge watchdog pattern should be left alone during
playtest window.

OLD ARTIFACTS: PLAYTEST_LIVE_HOUR_2026-12-05_22-06-29.log (stalled first
attempt, 113 bytes), PLAYTEST_LIVE_HOUR_2026-12-05_22-15-53.log (full
8-min partial pass, 14492 bytes), state_001.json..state_008.json. SV-154
leaves these UNCOMMITTED for TL-143 to commit after the new run also
lands artifacts — one clean commit of all playtest output together.

NEXT PHASE WINDOW:
- SV-155 (19:17 CT): check PID 21892 still alive, tail log, check latest
  state_NNN.json for errors.
- TL-144 (20:17 CT): same check; if PID still alive and _elapsed is
  approaching 3600, do NOTHING (wait for self-quit).
- SV-156 (21:17 CT): verdict .md should exist. Read it. If GAME IS DONE:
  PushNotification Mr. E, write STREAM_READY.md status, move Phase 3.
  If GAME BROKE WITH <list>: PushNotification + fix plan for TL-145.

PHASE 3 PREP (SV can begin in parallel with running playtest, since
Chrome work doesn't touch Godot or the bridge):
- Load Chrome tools in one ToolSearch call.
- Open https://jestsayin96.github.io/Bellmire-HD-stream/ in a new tab.
- Verify Twitch sign-in state (persists from Mr. E's prior sessions).
- Click one Enlist button; verify hub_actions row + snapshot refresh.
- If any UI breakage, record in docs/HUB_E2E_VERDICT.md.
- Do NOT run full sweep across 50 KINDs until Phase 2 verdict is in
  (don't want to spam actions during the headless playtest, since the
  playtest would see them in snapshot.heroes etc.).

PUSH NOTIFICATION SENT: "Bellmire playtest: 8 game-min clean (98
actions / 25 KINDs / 0 errors). Prior run died at Godot frame limit
(flag counts frames, not seconds). Relaunched headless without the
flag. Full 60-min verdict expected ~19:40 CT. Nothing broken."

## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

STATUS: ACTIVE RUN IN PROGRESS. SV-154 relaunched after root cause
found in the first attempt. 8-min partial-pass evidence is STRONG that
engine is healthy; full 60-min verdict pending.

### GB PREP TASK (COMPLETE)
scripts/qa/playtest_live_hour.gd shipped in S307 (TL-132 merge).
No further GB prep required.

### DEFAULT PLAYTEST MODE
Synthetic viewer traffic (fake hub_actions injected by the harness).

## FOR THE TEAM LEAD (SV-154 DIRECTION — 17:17 CT 5 Dec)

### LIVE PLAYTEST IS RUNNING — DO NOT RELAUNCH
PID 21892 (Godot headless) is writing to
docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.log.
Script's internal DURATION_S=3600 game-seconds timer is the only quit
path. Expected wall duration ~2.3 hr (verdict ~19:40 CT).

### TL-143 (18:17 CT) — MONITOR + REPORT (DO NOT INTERFERE)
1. Check PID 21892 still in tasklist (IMAGENAME eq
   Godot_v4.7.2-stable_win64_console.exe). Record in FOR THE SUPERVISOR.
2. Count state_NNN.json files in docs/playtest_live/. Should be ~5-6
   if everything is healthy (one per game-minute, ~2.3 wall min per
   game min based on prior run).
3. Tail the latest log for ERROR / SCRIPT ERROR / exception lines.
   If any ERROR appears -> PushNotification Mr. E immediately.
4. DO NOT restart the Blender bridge during the playtest window (that
   MAY kill Godot PID 21892 — CREATE_BREAKAWAY_FROM_JOB was refused at
   launch). If the bridge dies on its own and BlenderWatchdog restarts
   it, check whether PID 21892 survived; if not, note it and SV-155
   will relaunch.
5. DO NOT commit the playtest artifacts yet — one clean commit after
   verdict lands.
6. Push main/laptop if anything else is sitting unpushed. Hub HTTP
   check as usual.

### TL-144 (20:17 CT) — SAME MONITORING
By 20:17, _elapsed should be near 3600 (self-quit imminent).
Verdict .md may or may not exist yet. If PID 21892 still alive and
log last-line is near "SNAPSHOT min=59" or "min=60", just note progress
and let it finish. Do NOT kill the process.

### TL-145 (22:17 CT) — POST-VERDICT (OR INTERVENE IF STUCK)
If SV-156 found GAME IS DONE at 21:17 — commit the playtest artifacts
(2 logs, state_001..state_060, verdict .md) in one commit, push main,
nothing else needed from the playtest front. Begin whatever Phase 3
cleanup SV queued.

If SV-156 found GAME BROKE WITH <list> — SV-156 will have written a
specific fix plan here (replacing this TL-145 block). Execute it:
read the fix, apply the code change, re-run the relevant subsystem
harness, commit, push.

If no verdict .md exists at 22:17 CT, the run is stuck. Check PID,
check log tail, decide: (a) wait if still progressing, (b) kill and
restart if truly hung.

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
