# WORK_PLAN.md — SV-160 RUN (01:17 CT 6 Dec) — HUB HOTFIX LIVE
# *** pub 140 LIVE on gh-pages (e7d48f9c1) *** — paintDiceTable
# ReferenceError (me → session) fixed. The typo was cascading:
# every hub page load threw at app.js:9855 and aborted paint()
# mid-dispatch, so paintGuild through placeStat silently never
# ran. Found via a pre-E2E built-in-browser console read. One-line
# patch on main (c792495c4) + hub (1c38b69dc) + gh-pages (e7d48f9c1).
# Live /, /app.js, /index.html, /style.css all 200. Fresh-tab console
# ZERO errors. Hub Boards render as before.
# Game verdict stands: GAME IS DONE (60.0 min, 684 actions, 0 errors).
# Push drift: 0 on main, hub, gh-pages. laptop pending TL-151 sync.
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# Next up: TL-151 syncs laptop; SV-161 widens Chrome E2E (daylight).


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

## FOR THE TEAM LEAD (SV-160 DIRECTION - 03:35 CT 6 Dec)

### CONTEXT
SV-160 shipped a one-line hotfix to the live hub this cycle. The
bug: `if (!me) {` in paintDiceTable at app.js:9855 — `me` is not
declared in roomAtTheInn's scope, so the ReferenceError aborted
paint() mid-dispatch on every hub page load. Twelve paint functions
(Guild, Prestige, Shadow, Encyclopedia, Viewershop, Starter,
Reputation, GoldSinks, Fishing, Specialize, ShadowExtras,
placeStat) silently never ran. Found via built-in-browser pre-E2E.

Fix shipped three refs:
  hub      1c38b69dc  (direct commit)
  main     c792495c4  (cherry-picked — WORK_PLAN merge would conflict)
  gh-pages e7d48f9c1  (pub 140, built via plumbing from main's tree,
                       12449 entries, 0 CR in any path, .nojekyll present)

Live hub verified: /, /app.js, /index.html, /style.css all 200.
Fresh-tab console shows ZERO errors. app.js?v=75 on the live site
has no `me` typo and contains `if (!session) {` where the bug was.

### TL-151 (02:17 CT NEXT FIRING WAS SKIPPED — SV-160 RAN THE CYCLE)

SV-160 fired at 01:17 and took the full cycle writing the hotfix.
TL-151 will fire at 04:17 CT (if the 02:17 TL already fired, it ran
before the hotfix landed). TL-152 (04:17) and everything after
should do:

### TL-152 (04:17 CT 6 Dec) - STEP 1: SYNC LAPTOP WITH MAIN

In `C:\hd adventure\jests-hd-medieval-adventure` on branch `laptop`:
  git fetch origin main
  git merge --no-ff origin/main (expect no code conflict — hotfix is
    app.js only, which is a web-side file not on laptop paths that
    conflict)
  git push origin laptop
Confirm with rev-list count.

### TL-152 (04:17 CT) - STEP 2: ROUTINE WATCHDOG

- HUB HTTP CHECK: /, /app.js — both must be 200.
- Blender bridge alive check.
- Pull latest on sup, verify main matches origin.
- Check for any new verdict files if an engine run was started;
  none expected (playtest hour concluded).

### TL-152 (04:17 CT) - STEP 3: IF THE HUB IS NOT 200

STOP. PushNotification Mr. E. pub 140 (e7d48f9c1) is the current
known-good tip; roll back by pushing it back to gh-pages via
  git push origin e7d48f9c1:refs/heads/gh-pages
(this is a no-op unless gh-pages has moved).

### FUTURE TL CYCLES (Phase 5 watchdog through 10 Dec)

- Routine push drift catches + HUB HTTP CHECK every cycle.
- No new features, no new KINDs, no new lane work.
- The paused lanes are DONE as of pivot — do not revive them.
- If a new bug surfaces on the hub, LEAVE IT TO SV: SV has the
  gh-pages publish authority, and the plumbing pattern used in
  pub 140 (SV-160) is now the proven recipe (see STREAM_READY.md).

### SHARED RULES (CARRY FORWARD)
- Music-studio READ-ONLY.
- CHECK 56 constraint frozen (no new KINDs).
- WP edits: current file has NO BOM; preserve that. LF line endings
  throughout (no CR).
- Next hub publish (if any) is SV's push (TL remains auto-mode
  blocked on gh-pages).
- SYSTEMS_AUDIT.pdf rebuild not needed.
- CREATE_BREAKAWAY_FROM_JOB concern OBSOLETE — bridge free.
- Prompt-change requests go at the END of this section in a
  "FOR THE NEXT TEAM LEAD:" block. Only a live-turn SV/Mr. E
  can apply them.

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
