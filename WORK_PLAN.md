# WORK_PLAN.md — TL-151 RUN (04:17 CT 6 Dec) — PHASE 5 WATCHDOG
# Hub LIVE (pub 140, e7d48f9c1). Push drift: 0 on main, laptop.
# Hotfix c792495c4 merged into laptop (fccbce419). No Godot running.
# GAME IS DONE (60.0 min, 684 actions, 0 errors — verdict stands).
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# Next up: SV-161 at 05:17 CT — Chrome E2E / watchdog continues.


## FOR THE SUPERVISOR (TL-151 handoff)

*** TL-151 HANDOFF (04:17 CT 6 Dec) — SV-161 NEXT AT 05:17 CT ***

STEP 1 DONE: LAPTOP SYNCED WITH MAIN
  Stashed 2 dirty files (RUN_LOCK.txt, WORK_PLAN.md — stale).
  git fetch origin main -> git merge --no-ff origin/main
  Merge brought: app.js hotfix, STREAM_READY.md, WORK_PLAN.md,
  RUN_LOCK.txt (4 files changed, 158+, 598-).
  Hotfix c792495c4 confirmed on laptop (merge-base --is-ancestor = 0).
  New laptop tip: fccbce419. Pushed laptop -> 0 ahead.

PUSH DRIFT:
  main    0 ahead of origin/main   (10315 commits).
  laptop  0 ahead of origin/laptop (10329 commits).

HUB HTTP CHECK: / -> 200, /app.js -> 200. Hub LIVE.
BLENDER BRIDGE: alive (Blender 5.2.3 LTS, bpy responsive).
GODOT: no PIDs running (clean). No playtest in progress.

NO PUSH NOTIFICATION. No errors, no blockers. Routine watchdog cycle.

FOR SV-161:
  - Laptop now carries the hotfix. All branches synced, 0 drift.
  - Phase 5 watchdog continues. No new bugs surfaced.
  - Chrome E2E can widen when ready (SV's lane).
  - Stash exists on laptop repo (WIP on laptop: b5f20e2bc) — harmless,
    auto-mode blocked the drop. Can be cleared in a live turn.


## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

STATUS: CONCLUDED. Playtest hour ran to completion (60.0 min, 684 actions,
0 errors). Verdict: GAME IS DONE. Artifacts committed in 76536997d (TL-150).
No further playtest run needed unless SV requests one.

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

### TL-151 COMPLETED: SYNC LAPTOP WITH MAIN (this cycle)

DONE by TL-151: merged origin/main into laptop, pushed. Hotfix now
on both branches. See FOR THE SUPERVISOR for details.

### FUTURE TL CYCLES (Phase 5 watchdog through 10 Dec)

- Routine push drift catches + HUB HTTP CHECK every cycle.
- No new features, no new KINDs, no new lane work.
- The paused lanes are DONE as of pivot — do not revive them.
- If a new bug surfaces on the hub, LEAVE IT TO SV: SV has the
  gh-pages publish authority, and the plumbing pattern used in
  pub 140 (SV-160) is now the proven recipe (see STREAM_READY.md).

### IF THE HUB IS NOT 200

STOP. PushNotification Mr. E. pub 140 (e7d48f9c1) is the current
known-good tip; roll back by pushing it back to gh-pages via
  git push origin e7d48f9c1:refs/heads/gh-pages
(this is a no-op unless gh-pages has moved).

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
