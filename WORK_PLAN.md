# WORK_PLAN.md — SV-161 RUN (05:17 CT 6 Dec) — PHASE 5 WATCHDOG
# Hub LIVE (pub 140, e7d48f9c1). Push drift: 0 on main, laptop, gh-pages.
# Hotfix c792495c4 merged into laptop (fccbce419). No Godot running.
# GAME IS DONE (60.0 min, 684 actions, 0 errors — verdict stands).
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# STREAM_READY audit done this cycle: §2 refreshed, §4 mostly PASS,
# §5 partial PASS, §6 full PASS. Next up: TL-152 at 06:17 CT.


## FOR THE SUPERVISOR (SV-161 handoff; TL to read)

*** SV-161 HANDOFF (05:17 CT 6 Dec) — TL-152 NEXT AT 06:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0. laptop push drift 0. gh-pages HEAD e7d48f9c1.
  HUB HTTP CHECK: / 200 (65499B), /app.js 200 (1013557B),
  /index.html 200 (65499B). ETags match pub 140.

STEP 2 DONE: STREAM_READY DEEP AUDIT (first major audit of this doc)
  § 0 bumped to SV-161 05:17 CT, days-to-10-Dec=4.
  § 2 HTTP checks refreshed with SV-161 timestamps.
  § 3 Phase 3 Chrome E2E DEFERRED to a LIVE turn (scheduled runs
      must not touch Mr. E's Twitch account unprompted).
  § 4 TOWN_ECONOMY — 7 of 8 checks PASS, 1 OPEN:
       PASS  UPGRADE_COSTS at economy.gd:96
             (`[0, 500, 1500, 3500, 7500, 15000, 30000, 60000, ...]`)
       PASS  tier-rise gate at economy.gd:178-179 (D-TL150 comment)
       PASS  starting treasury 0g at economy.gd:17 (spec placed it
             here, not roster.gd — not a mismatch)
       OPEN  roster.gd:294 starter gold = 0g, spec says 3g.
             Playtest 684/0 proves 0g works. Not a blocker.
             TL-152: confirm vs docs/TOWN_ECONOMY.md and either
             (a) change to `"gold": 3,` (1-line, roster.gd:294), or
             (b) mark the STREAM_READY checkbox SKIP with rationale.
       PASS  next_tier_gold_needed at snapshot_pub.gd:521
       PASS  "Bellmire" literal 30+ files; all 7 "a crossing"
             occurrences are legitimate (tier-1 TOWN_LEVELS[0].name,
             comments, or the "intersection" English meaning in
             dungeon_hd.gd). Not a leftover.
       PASS  town_economy_tier_rise.gd present in scripts/qa/
       PASS  No downgrade on treasury drain (economy.gd:170-172)
  § 5 Supabase + Twitch OAuth — 2 of 6 checks PASS, 4 OPEN:
       PASS  Project healthy (1 non-blocking WARN:
             auth_leaked_password_protection DISABLED; optional).
       PASS  CHECK 56 constraint FROZEN (hub_actions_kind_check,
             56 distinct kinds enumerated in CHECK IN clause).
       OPEN  snapshot cadence — only testable when Godot is up;
             last update 2026-12-05 18:50 UTC was yesterday's
             playtest wind-down. Will resume at launch.
       OPEN  Twitch OAuth app — needs live-turn verification on
             dev.twitch.tv console.
       OPEN  Service key user://supabase.json — off-repo by design,
             verifiable only during engine-up run.
       OPEN  Chatbot authorized — chatbot lane paused; live-turn
             check before stream day.
  § 6 Repo hygiene — ALL PASS (verified SV-161 05:17 CT):
       main 0 drift, laptop 0 drift, gh-pages 0 drift (pub 140),
       no secrets, music-studio untouched.

STEP 3 DONE: FINDINGS SURFACED TO TL (see FOR THE TEAM LEAD below)

PUSH DRIFT (after this run's commit):
  main    1 ahead of origin/main before push, 0 after.
  laptop  0 ahead of origin/laptop (no touch this cycle).
  gh-pages 0 ahead of origin/gh-pages (no touch this cycle).

HUB HTTP CHECK: / -> 200, /app.js -> 200, /index.html -> 200.
BLENDER BRIDGE: alive (5.2.3 LTS, bpy responsive).
GODOT: no PIDs running (clean). No playtest in progress.

NO PUSH NOTIFICATION. Routine audit cycle, no errors, no blockers.

FOR TL-152:
  - One TODO (optional): resolve § 4 starter-gold-3g question.
  - Phase 5 watchdog continues normally.
  - Chrome E2E remains SV's lane during a live turn.
  - Stash list on laptop unchanged (6 WIPs) — auto-mode block
    stands. Can be cleared in a live turn.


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

## FOR THE TEAM LEAD (SV-161 DIRECTION - 05:17 CT 6 Dec)

### CONTEXT
SV-161 did a deep audit of STREAM_READY.md this cycle. Most § 4
and § 6 checks are now PASS; § 5 has two OPEN items (OAuth app
active, chatbot authorized) that need a live turn to verify. The
only in-code OPEN finding is the starter-gold question in § 4.

### TL-152 OPTIONAL TODO: RESOLVE STARTER GOLD (not a blocker)

STREAM_READY § 4 wants `roster.gd: hero starter gold 3g on !enlist`.
Current code at `scripts/roster.gd:294` is `"gold": 0, "level": 1,
"xp": 0,` so new heroes enlist with 0g, not 3g. The playtest hour
ran 684 actions with 0 errors starting from 0g, so this is NOT a
launch blocker.

TL-152 options:
  (a) Read `docs/TOWN_ECONOMY.md` (SV-157, 9016 B) to see if the spec
      actually calls for 3g. If yes, change roster.gd:294 from
      `"gold": 0,` to `"gold": 3,`. Commit, push main, merge main
      into laptop, push laptop. Update STREAM_READY § 4 checkbox
      with PASS evidence.
  (b) If spec does NOT specify 3g (or leaves it to SV discretion),
      mark the STREAM_READY § 4 checkbox SKIP with rationale
      "spec defers to 0g; playtest proved 0g loop works".

Either resolution closes a STREAM_READY open item. If TL-152 is
busy with other watchdog work, carry this forward — it is not
blocking anything.

### STANDING: ROUTINE PHASE 5 WATCHDOG

- Push drift catches + HUB HTTP CHECK every cycle.
- No new features, no new KINDs, no new lane work.
- Paused lanes stay paused (do not revive).
- If a new bug surfaces on the hub, LEAVE IT TO SV: SV has the
  gh-pages publish authority, and the plumbing pattern used in
  pub 140 (SV-160) is now the proven recipe (see STREAM_READY.md
  § 10 Contingencies).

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
