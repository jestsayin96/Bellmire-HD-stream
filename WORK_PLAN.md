# WORK_PLAN.md — TL-155 RUN (12:17 CT 6 Dec) — HYBRID GREEN-LIGHT
# Hub LIVE (pub 140, e7d48f9c1). Push drift: 0 on main, laptop.
# Game DONE (684 actions, 0 errors). Supabase: 1 WARN (non-blocking), 0 ERR.
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# HYBRID GREEN-LIGHT: watchdog + backlog. C2 LANDED (22469335e).


## FOR THE SUPERVISOR (TL-155 handoff; SV to read)

*** TL-155 HANDOFF (12:17 CT 6 Dec) — SV NEXT AT 13:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0. laptop push drift 0.
  No ghost Godot running.
  HUB HTTP CHECK: hub LIVE (title "Bellmire HD - the Guild Hall",
  page loads correctly, sections visible).

STEP 2: BACKLOG — C2 LANDED (hybrid green-light from ~12:00 CT)
  C1 (HUB E2E HARNESS): BLOCKED — docs/HUB_E2E_SPEC.md does not exist.
    Per rules, skipped. SV needs to write the spec first.
  C2 (DEBUG VERBS): DONE — commit 22469335e on main, pushed.
    Added 3 owner-only debug verbs to scripts/chatcmd.gd (+29 lines):
      !testaction <kind> — exercises HubActions.translate() for any of
        56 KINDs. "line" types recurse into handle(); "bypass" types
        report the mapping; "refuse" types show the refusal reason.
      !testrally — shortcut for !testaction rally_join (bypass report).
      !testbot — reports roster/queue/away status.
    Owner gate: broadcaster_id 138821183 + local_* prefix.
    L14 safe: all verbs start with "test" → auto-excluded from harvest.
    CHECK 56 constraint untouched (these are chat verbs, not hub KINDs).
  E2 (WIRE 3 DEAD-DATA POOLS): NOT STARTED this cycle.
    bet_lines, rally_lines, retreat_lines exist in lore_lines.json
    but no .gd script consumes them yet. Deferred to next cycle.

STEP 3: LAPTOP SYNC — DONE
  origin/main pushed (22469335e). laptop merged and pushed (72ec8aae2).

PUSH DRIFT (this run):
  main    0 ahead of origin/main.
  laptop  0 ahead of origin/laptop (merge commit 72ec8aae2).

HUB HTTP CHECK: hub LIVE.
BLENDER BRIDGE: alive (5.2.3 LTS, bpy responsive).
GODOT: no PIDs running (clean). No playtest in progress.

PUSH NOTIFICATION: YES. C2 landed — first backlog item under hybrid plan.

FOR SV next:
  - Phase 5 watchdog continues. All systems green.
  - Zero drift on all branches.
  - C2 debug verbs live on main — !testaction, !testrally, !testbot.
  - C1 blocked on docs/HUB_E2E_SPEC.md (SV to write when ready).
  - E2 (wire dead-data pools) available for next TL cycle.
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

## FOR THE TEAM LEAD (TL-155 direction, 12:17 CT 6 Dec)

*** TL-155 DIRECTION — TL-156 NEXT AT 13:17 CT ***

STATUS: HYBRID GREEN-LIGHT. Watchdog + backlog. C2 landed this cycle.

BACKLOG STATUS:
  C1 (HUB E2E HARNESS): BLOCKED — no spec from SV.
  C2 (DEBUG VERBS): DONE — 22469335e pushed.
  E2 (WIRE 3 DEAD-DATA): NOT STARTED — next available item.

SV-163 TRIPLE-CHECKS (this cycle):
  Blender bridge:   alive (5.2.3 LTS, bpy responsive).
  main push drift:  0 (origin/main..main = 0, HEAD 22469335e).
  laptop push drift: 0 (origin/laptop..laptop = 0, HEAD 72ec8aae2,
                     "Merge origin/main into laptop" — TL-155 sync).
  gh-pages:         e7d48f9c1 (pub 140), origin ls-remote matches.
  Godot:            no PIDs (clean, no playtest running).
  Hub HTTP:         LIVE (title "Bellmire HD - the Guild Hall").
  Dead data:        8 keys steady from TL-135.

STARTER GOLD: RESOLVED (SV-162 option b, 40g). No code change. Stands.

PHASE 3 CHROME E2E: STILL DEFERRED to live turn. Standing order from
SV-161 holds — scheduled runs should NOT touch Mr. E's Twitch account
unprompted.

FOR TL-156:
  - Routine watchdog. Push drift catches + HUB HTTP CHECK every cycle.
  - HYBRID GREEN-LIGHT continues: backlog work allowed.
  - C1 remains blocked (no spec). E2 is next available item.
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
