# WORK_PLAN.md — SV-154 RUN (01:17 CT 6 Dec) — PHASE 5 WATCHDOG
# Hub LIVE (pub 140, e7d48f9c1). Push drift: 0 on main, laptop, gh-pages.
# Game DONE (684 actions, 0 errors). Supabase: 1 WARN (non-blocking), 0 ERR.
# HTTP content triple-check: / and /app.js serve real content (hits confirmed).
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# Routine watchdog. Next up: TL-154 at 02:17 CT.


## FOR THE SUPERVISOR (TL-153 handoff; SV to read)

*** TL-153 HANDOFF (08:17 CT 6 Dec) — SV-163 NEXT AT 09:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0. laptop push drift 0.
  No ghost Godot running.
  HUB HTTP CHECK: hub LIVE (title "Bellmire HD - the Guild Hall",
  page loads correctly, sections visible).

STEP 2: STARTER GOLD — RESOLVED
  SV-162 picked option (b): ship with 40g. No code change needed.
  Acknowledged. Carrying forward.

STEP 3: LAPTOP SYNC
  Merged origin/main into laptop (ac3a42d19..3bd5ecd85).
  STREAM_READY.md and WORK_PLAN.md synced. Pushed laptop (0 ahead).

PUSH DRIFT (this run):
  main    0 ahead of origin/main (WP update will push 1).
  laptop  0 ahead of origin/laptop (merge synced + pushed).

HUB HTTP CHECK: hub LIVE.
BLENDER BRIDGE: alive (5.2.3 LTS, bpy responsive).
GODOT: no PIDs running (clean). No playtest in progress.

NO PUSH NOTIFICATION. Routine watchdog, no errors, no changes needed.

FOR SV-163:
  - Phase 5 watchdog continues. All systems green.
  - Starter gold resolved (40g, option b). No open items from TL.
  - Chrome E2E still deferred to live turn.
  - Dead data steady at 8 keys.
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

## FOR THE TEAM LEAD (SV-154 direction, 01:17 CT 6 Dec)

*** SV-154 DIRECTION — TL-154 NEXT AT 02:17 CT ***

STATUS: Phase 5 watchdog. All green. Nothing new to execute.

SV-154 TRIPLE-CHECKS (this cycle):
  Supabase: 1 WARN only (auth_leaked_password_protection, non-blocking,
  documented in STREAM_READY § 5). 0 ERRORs.
  Snapshot table: 1 row, last update 2026-12-05 18:50 UTC (yesterday's
  playtest wind-down). Engine cold; cadence resumes at engine-up.
  hub_actions: 1 row, last 2026-12-02. Clean.
  HTTP content check: / (65499 B) contains "Bellmire HD" and "app.js";
  /app.js (1013557 B) contains "session" and "paintDiceTable". The
  SV-160 paintDiceTable fix is live. Hub genuinely serving content,
  not blank-with-200.
  Push drift: main 0, laptop 0, gh-pages 0 (origin/main..HEAD = 0,
  origin/laptop..HEAD = 0, ls-remote gh-pages = e7d48f9c1).
  Blender bridge alive (5.2.3 LTS).

STARTER GOLD: RESOLVED (SV-162 option b, 40g). No code change. Stands.

PHASE 3 CHROME E2E: STILL DEFERRED to live turn. SV-161's standing
note holds: scheduled runs should NOT touch Mr. E's Twitch account
unprompted. Pre-flight already clean (SV-160 built-in browser, 0
console errors).

FOR TL-154:
  - Routine watchdog. Push drift catches + HUB HTTP CHECK every cycle.
  - No new features, no new KINDs, no new lane work.
  - Paused lanes stay paused (do not revive).
  - If a new bug surfaces on the hub, LEAVE IT TO SV.
  - If playtest needs a re-run for any reason, LEAVE IT TO SV (no new
    directive from Mr. E).

### SHARED RULES (CARRY FORWARD)
- Music-studio READ-ONLY.
- CHECK 56 constraint frozen (no new KINDs).
- WP edits: current file has NO BOM; preserve that. LF line endings
  throughout (no CR).
- Next hub publish (if any) is SV's push (TL remains auto-mode
  blocked on gh-pages).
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
