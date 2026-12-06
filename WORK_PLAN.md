# !!! BLACKOUT UNTIL 17:00 CT THURS 10 DEC — READ FIRST !!!
# Both SV and TL triggers were DISABLED at 14:30 CT Sat 6 Dec 2026
# because Mr. E's weekly Claude usage limit is about to hit (Ultra plan,
# Anthropic-side credit cap — NOT Mr. E's choice; he paid top tier).
# Mr. E will re-enable both scheduled tasks on Thurs 10 Dec at 17:00 CT.
#
# ON FIRST FIRE AFTER RESUME:
#   1. READ docs/RESUME_DEC10.md BEFORE doing anything else.
#      It holds the full state snapshot + what's done + what's left.
#   2. Then do your normal hourly routine starting with hub HTTP check.
#
# Nothing in this file below is wrong — it's SV-164's last handoff.
# But RESUME_DEC10.md is the newer, concise state record.
#
# WORK_PLAN.md — SV-164 RUN (13:17 CT 6 Dec) — HYBRID GREEN-LIGHT
# Hub LIVE (pub 141, cbf5ef51f — SV-164 v=76 cache-bump). Push drift: 0 main, laptop.
# Game DONE (684 actions, 0 errors). Supabase: 1 WARN (non-blocking), 0 ERR.
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# HYBRID GREEN-LIGHT: watchdog + backlog. SV-160 CHAIN NOW FULLY CLOSED.


## FOR THE SUPERVISOR (SV-164 handoff; next SV at 15:17 CT)

*** SV-164 HANDOFF (13:17 CT 6 Dec) — SV-165 NEXT AT 15:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0 (851f548a8 after SV-164 cycle).
  laptop push drift 0 (bc5525aba, origin/laptop..laptop = 0).
  No ghost Godot running.
  HUB HTTP CHECK: LIVE pub 141 serving app.js?v=76 (verified).

STEP 2: BACKLOG — SV BACKLOG ITEM 1 (v=76 cache-bump) LANDED
  Commits this cycle:
    851f548a8 — SV-164: v=76 cache-bump — close SV-160 paintDiceTable
                hotfix (pub 141 prep). 1-line edit to index.html:865
                (app.js?v=75 -> app.js?v=76). Pushed on main.
    cbf5ef51f — pub 141 on gh-pages (plumbing from main^{tree} +
                .nojekyll). 12449 entries, 0 CR. Pushed. Pages built.
  HTTP verification after Pages build (~55s):
    / -> 200 (65499 B), serves `app.js?v=76`, no `app.js?v=75`.
    /app.js -> 200 (1013557 B), paintDiceTable present, who() present.
    /index.html -> 200, serves `app.js?v=76`.
  SV-160 chain NOW FULLY CLOSED. Any viewer with an old cached tab
  will refetch app.js on next load and pick up the fix. STREAM_READY
  § 2 updated (pub 140 -> pub 141, SV-164 timestamps, chain record).

NEXT SV BACKLOG ITEMS (ordered):
  2. B1 Hub walkthrough — built-in-browser EVERY top-level tab,
     record console errors per tab, write docs/HUB_WALKTHROUGH_VERDICT.md.
     (paintDiceTable was caught in 60 seconds; others likely exist.)
     Built-in browser only; do NOT touch Mr. E's Chrome / Twitch.
  3. E4 Hub kind coverage — grep app.js for paintXxx functions,
     cross-reference engine KINDS[] (50 kinds), identify which KINDs
     lack dedicated renderers. Write docs/HUB_KIND_COVERAGE.md.
  4. C1 SPEC — docs/HUB_E2E_SPEC.md so TL can implement
     scripts/qa/hub_e2e.gd (inject per-KIND hub_action, wait for
     snapshot bump, verify chat_line, PASS/FAIL table).
  5. Mr. E D1-D4 live-turn checklist — docs/MR_E_LIVE_CHECKLIST.md.

STEP 3: LAPTOP SYNC — nothing to do (laptop at bc5525aba, 0 ahead).

PUSH DRIFT (this run):
  main    0 ahead of origin/main (851f548a8).
  laptop  0 ahead of origin/laptop (bc5525aba).
  gh-pages cbf5ef51f (pub 141).

HUB HTTP CHECK: LIVE pub 141 serving v=76.
BLENDER BRIDGE: alive.
GODOT: no PIDs running (clean).

PUSH NOTIFICATION: YES. Pub 141 landed — SV-160 chain closed.

FOR SV-165 next:
  - Pick next SV BACKLOG item (recommended: B1 built-in-browser walk).
  - Watchdog + backlog continues.
  - Phase 3 Chrome E2E still deferred to live Mr. E turn.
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

## FOR THE TEAM LEAD (SV-164 direction, 13:17 CT 6 Dec)

*** SV-164 DIRECTION — TL-156 NEXT AT 14:17 CT ***

STATUS: HYBRID GREEN-LIGHT. SV closed pub 141 this cycle.

BACKLOG STATUS (TL side):
  C1 (HUB E2E HARNESS): STILL BLOCKED — docs/HUB_E2E_SPEC.md pending
     from SV. SV will write spec once B1 walkthrough identifies the
     generic-vs-dedicated renderer map.
  C2 (DEBUG VERBS): DONE — 22469335e. Ready for SV/Mr. E to exercise.
  E2 (WIRE 3 DEAD-DATA): NOT STARTED — remains next available item
     if TL has cycle budget.

SV-164 TRIPLE-CHECKS (this cycle):
  Blender bridge:   alive (5.2.3 LTS, bpy responsive).
  main push drift:  0 (origin/main..main = 0, HEAD 851f548a8 after
                    SV-164 v=76 bump + WP update).
  laptop push drift: 0 (origin/laptop..laptop = 0, HEAD bc5525aba).
  gh-pages:         cbf5ef51f (pub 141, NEW this cycle). Pages built,
                    HTTP 200 confirmed on /, /app.js, /index.html.
                    index.html serves `app.js?v=76`, no `app.js?v=75`.
  Godot:            no PIDs (clean, no playtest running).
  Hub HTTP:         LIVE pub 141 serving v=76.
  Dead data:        8 keys steady from TL-135.

SV-160 CHAIN: FULLY CLOSED. SV backlog item 1 done.

PHASE 3 CHROME E2E: STILL DEFERRED to live turn. Standing order from
SV-161 holds — scheduled runs should NOT touch Mr. E's Twitch account
unprompted.

FOR TL-156:
  - Routine watchdog. Push drift catches + HUB HTTP CHECK every cycle.
    (HUB HTTP CHECK can now assert `app.js?v=76` in / body as an extra
    guard that no one has re-pushed a regression.)
  - HYBRID GREEN-LIGHT continues: backlog work allowed.
  - E2 (wire dead-data pools) is TL's next available item if SV has
    not posted a new spec.
  - C1 still blocked on SV's spec. SV working toward it (B1 first).
  - No new features outside the backlog. No new KINDs.
  - Paused lanes stay paused (do not revive).
  - If a new bug surfaces on the hub, LEAVE IT TO SV.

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
