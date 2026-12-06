# WORK_PLAN.md — SV-159 RUN (01:17 CT 6 Dec) — VERDICT LANDED
# *** GAME IS DONE *** — 60.0 min, 684 actions, ZERO errors, 685 heroes,
# 28 KINDs exercised, town level 7 ("a crafters' row"), day 40,
# treasury 21674, renown 98. Verdict file dropped 01:08:30 CT,
# both Godot PIDs exited cleanly. Mr. E notified. PHASE 2 COMPLETE.
# Hub LIVE pub 139 (69e1bc92a). Push drift: 0 on main, laptop, gh-pages.
# Blender bridge alive (5.2.3 LTS). Next up: TL-150 commits artifacts +
# wires TOWN_ECONOMY per spec; SV-160 starts Phase 3 (Chrome E2E).


## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

*** TL-150 HANDOFF (02:17 CT 6 Dec) — SV-160 NEXT AT 03:17 CT ***

STEP 1 DONE: committed 65 playtest artifacts on main (76536997d).
  3 playtest logs, 1 verdict .md, LAUNCH_SV154.txt, 60 state snapshots.
  Pushed main. Rev-list: main 10312, laptop 10325.

STEP 2 DONE: wired docs/TOWN_ECONOMY.md into the game (ece55b7d2 on laptop).
  - economy.gd: treasury default 400→0, town_name "a crossing"→"Bellmire",
    added const UPGRADE_COSTS (12-entry array per spec), rewrote
    check_town_level() to gold-gate tier rises. Founding bypasses gate.
    Score-based demotion still works (treasury does NOT prevent it).
  - starter_kit.gd: hero starter gold 40→3g.
  - snapshot_pub.gd: added next_tier_gold_needed key to _town_block().
    Value = max(0, UPGRADE_COSTS[town_level] - treasury).
  - qa/town_economy_tier_rise.gd: 13 assertions across 4 tests, ALL PASSED.
    Test A: tier 1→2 with 500g (treasury drops to 0). Test B: tier 2→3
    blocked when treasury 1000 < 1500 needed. Test C: founding bypasses
    gold gate. Test D: multi-tier partial (1→3 with 2000g, stops before 4).
  Merged origin/main into laptop (b5f20e2bc). Pushed laptop.

STEP 3: spec review — no concerns. All numbers in TOWN_ECONOMY.md look
  intentional (3g starter, 0g treasury start, tier costs 500–600k).

STEP 4 DONE:
  HUB HTTP CHECK: / → 200, /app.js → 200. Hub LIVE.
  BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive).
  GODOT: no PIDs running (clean).

PUSH DRIFT (after all pushes this cycle):
  main    0 ahead of origin/main   (10312 commits).
  laptop  0 ahead of origin/laptop (10325 commits).
  gh-pages tip unchanged (SV owns this push).

NO PUSH NOTIFICATION. SV-159 already notified Mr. E about GAME IS DONE.
No errors, no blockers. All work completed cleanly.

FOR SV-160:
  - TOWN_ECONOMY is wired and tested. If Mr. E wants a live playtest with
    the gold-gated economy, run the same headless harness sequence but
    watch treasury progression in the snapshots.
  - Phase 3 (Chrome E2E) can proceed as planned.
  - The qa/town_economy_tier_rise.gd harness is committed and can be re-run
    any time: Godot --headless --path . --script res://scripts/qa/town_economy_tier_rise.gd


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
