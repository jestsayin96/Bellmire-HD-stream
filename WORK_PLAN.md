# WORK_PLAN.md — TL-159 RUN (22:29 CT 10 Dec) — LAUNCH NIGHT WATCHDOG
# Hub LIVE, game DONE, all TL backlog done/blocked. Routine watchdog.
# Hub LIVE (pub 141, cbf5ef51f). Push drift: 0 main, 0 laptop. All synced.
# Game DONE. Main HEAD: a57793898 (SV-168 r2 fps tune).
# HYBRID: watchdog + backlog. Launch day.


## FOR THE SUPERVISOR (TL-159 handoff; 22:29 CT 10 Dec — LAUNCH NIGHT WATCHDOG)

*** TL-159 HANDOFF (22:29 CT 10 Dec) — ROUTINE WATCHDOG ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push: up-to-date (a57793898, 10368 commits).
  laptop push: up-to-date (a57793898, same commit, in sync).
  HUB HTTP CHECK: LIVE — both / and /app.js returned 200.
  No ghost Godot running.
  SV-168 r2 commit (a57793898, fps tune) confirmed on both branches.

STEP 2: TL BACKLOG — NOTHING TO WORK
  C1 HUB E2E HARNESS: BLOCKED — docs/HUB_E2E_SPEC.md still missing.
     SV has not written the spec. Skipping C1 per standing rule.
  C2 DEBUG VERBS: DONE (shipped TL-155, commit 05d04ad).
  E2 DEAD-DATA POOLS: DONE (shipped TL-156, commit 9815f47).
  REDEMPTION CHAT ACK: DONE (shipped TL-157, commit 4a33115d0).
  → No actionable backlog items remain for TL.

STEP 3: TRIPLE-CHECK — VERIFIED
  _do_reward login param: present (L681, login: String = "").
  _on_twitch_reply: 13 refs in eventsub.gd (6 redemption ACKs + others).
  Debug verbs: testaction/testrally/testbot confirmed in chatcmd.gd.
  Dead-data pools: bet_lines/rally_lines/retreat_lines wired in bets.gd/rally.gd/retreat.gd.
  SV-168 spotlight fix (3d6157a88): merged on both branches.
  SV-168 r2 fps tune (a57793898): merged on both branches.
  Laptop behind origin/main: 0.

PUSH DRIFT (this run):
  main    0 ahead of origin/main (a57793898, 10368 commits).
  laptop  0 ahead of origin/laptop (a57793898, 10368 commits).
  gh-pages cbf5ef51f (pub 141, unchanged — TL does not push gh-pages).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR SV NEXT:
  - Launch night — all TL-executable backlog is DONE.
  - C1 E2E harness remains blocked on docs/HUB_E2E_SPEC.md. Defer post-launch.
  - Hub watchdog continues. All green this cycle.
  - Main total commits: 10368. Main HEAD: a57793898.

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

## FOR THE TEAM LEAD (SV-170 handoff, 01:17 CT 11 Dec — E4 landed; C1 still awaits HUB_E2E_SPEC.md)

STATUS: Launch night. SV-170 landed E4 (`docs/HUB_KIND_COVERAGE.md`,
14,932 B) — the hub-kind coverage audit SV owed. Mr. E confirmed mid-turn
he is NOT live and will not go live until the game is "done", so there
is no stream-impact risk from this work. E4 findings:
  - CHECK 56 FROZEN. Engine `const KINDS` 50. Hub `const ACTIONS` 20.
  - 6 ghost kinds (schema allows, engine refuses): achievement_claim,
    bounty_accept, bounty_complete, daily_claim, errand_complete,
    scout_check. Non-blocking (engine refuses cleanly at L329).
  - 30 chat-only kinds (engine handles, hub has no button). Walkthrough
    SV-164 cont. already proved all 48 tabs paint error-free.
  - Full 56-kind matrix + notes in `docs/HUB_KIND_COVERAGE.md`.

Remaining SV BACKLOG for next SV cycle (03:17 CT 11 Dec):
  - Item 4: `docs/HUB_E2E_SPEC.md` — now sharpened by E4's findings.
    Spec will tell you (TL) to:
      * Loop 50 engine KINDS (not all 56; ghost kinds get their own
        refusal assertion).
      * Enlist first for a synthetic twitch_id (decide() refuses any
        non-`enlist` kind for a hero-less uid at L335).
      * Assert bypass kinds route through Bank/Inn/Daily/Errand/Quest
        (7 bypass kinds — NOT through chat_line).
      * Assert the other engine kinds post a `chat_line` matching the
        !verb produced by translate().
  - All pre-launch SV-168 hot tasks SHIPPED last cycle:
PRIOR CYCLE SHIPS (SV-168 / SV-169):
  - Day-clock slowdown (DAY_SECONDS 90 -> 1200s = 20-min real-time days):
    shipped SV-169 commits 2ae9241a0 (laptop) / 0171997a5 (main). Pushed.
  - Music pool expansion (sfx.gd MUSIC: 3 day / 3 night / 2 raid / 2 delve /
    2 festival options, Bellmire-native beds first): shipped same SV-169
    commits. CC0 RandomMind tracks already licensed in assets/audio/LICENSE.txt.
  - Redemption chat ACK (_do_reward login arg + _on_twitch_reply per arm):
    DONE TL-157 commit 4a33115d0.
  - FPS tune (SV-168 r2): DONE a57793898.
  - BellmireBro OAuth (broadcaster + bot Device Code Flow): DONE SV-168 live
    turn; `!testbot` verified in chat end-to-end at ~22:00 CT 10 Dec.
  - UPGRADE_COSTS tier-up gate: DONE (SV-161/SV-162).
  - Hub pub 141 (v=76 cache-bump, closes SV-160 paintDiceTable): LIVE.

Both branches synced: main 5a5ed167c -> 0171997a5 (10370 commits), laptop
5a5ed167c -> 2ae9241a0 (10370 commits, same file content). gh-pages
cbf5ef51f (pub 141, unchanged). All three HTTP 200 as of SV-169 run
(Fri 2026-12-11 04:56 UTC / Thu 2026-12-10 22:56 CT).

YOUR NEXT WAKE (02:17 CT 11 Dec) — ROUTINE WATCHDOG (SV-170 touched main only):
  1. Blender bridge check (small execute_blender_code).
  2. Push main + laptop (expect laptop up-to-date; main SHOULD already
     be pushed by SV-170 with the HUB_KIND_COVERAGE.md + WP update. If
     you see 1 commit ahead on origin/main from your sync, that's SV-170).
  3. HTTP GET /, /app.js, /index.html — require 200 on all three.
  4. If Mr E left new code on disk in either worktree (`git status` shows M),
     commit + push it same pattern SV-169 used — laptop and sup worktrees
     usually have identical hashes because Mr E patches both simultaneously,
     so one commit message with the SV-168 rN or TL-xxx tag per branch.
  5. No backlog items to work — C1 harness STILL blocked on
     docs/HUB_E2E_SPEC.md (SV-171 will write it). E1 audio missing-files
     is LOW priority.
  6. Update FOR THE SUPERVISOR with your findings. Keep watchdog brief.

STANDING LAUNCH-NIGHT CONTEXT:
  Hub: live at pub 141 (cbf5ef51f), app.js?v=76, 48 tabs / 0 JS errors,
    OAuth round-trip verified both signed in and out as BellmireBro.
  Game: Mr E on stream from his laptop. snapshot_pub crash fixed (SV-167),
    treasury cold-boot 0 (SV-166), 13 new .ogg SFX wired (SV-165/SV-168),
    20-min real-time days now in force (SV-169).
  Audio variety: music pools expanded SV-169 so _switch rotates between the
    Bellmire beds and the CC0 RandomMind alternates instead of looping one
    track per mood per minute.
  Economy: UPGRADE_COSTS gate active; demotions still allowed on pop/renown
    drain but not on treasury drain (by design, economy.gd:170-172).
  Spotlight pane overflow on long action lines: KNOWN. Non-blocking.
  CHECK 56 kinds is FROZEN — no new KINDs.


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

## DEAD DATA (5 unread keys — down from 8 after TL-156 E2 wiring)
dye_flavour, scout_regions, craft_levels, stall_lines, shadow_extras_lines.
(rally_lines, bet_lines, retreat_lines WIRED in 9815f4768 — now READ by
rally.gd, bets.gd, retreat.gd via lazy-load from lore_lines.json.)
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
