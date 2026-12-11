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

## FOR THE TEAM LEAD (SV-168 live direction, 10 Dec launch night)

*** SV-168 LAUNCH-NIGHT HOT TASK — TL please take immediately on wake ***

CONTEXT: Mr. E is live, laptop test in progress. BellmireBro OAuth is NOW working
(SV-168 completed broadcaster + bot Device Code Flow; tokens at
user://twitch_token.json + user://twitch_bot_token.json with correct bot_user_id
1609188025). `!testbot` replies in chat verified working end-to-end at ~22:00 CT.
Mr. E tested channel-point redeems: Fishing, Delve, Patch, Rally, Roll all fire
in-game + play sounds. BUT BellmireBro doesn't post a chat ACK on redemption.
Mr. E expects an "@viewer you redeemed <reward>" or similar after each redeem.

YOUR TASK — wire BellmireBro chat replies on reward grants:

File: scripts/twitch_eventsub.gd
Function: `_do_reward(uid: String, want: Dictionary, title: String) -> void:` (around L674)

Each match arm (delve, join, fish, patch, rally, default) currently calls
`_spot(...)` for the spotlight overlay but NOT `_on_twitch_reply(...)`.
Add a `_on_twitch_reply(login, "<message>")` call at the end of each arm with a
short, in-world ACK. The `login` var is already available in `handle_event` where
_do_reward is called — pass it through as a new arg to `_do_reward`.

Signature change:
  OLD: func _do_reward(uid: String, want: Dictionary, title: String) -> void
  NEW: func _do_reward(uid: String, want: Dictionary, title: String, login: String) -> void

And update the one caller (L669 approx) to pass `login`. Then per-arm messages:

  "delve":  "@%s your hero sets out for the scar." % who
  "join":   "@%s your hero joins the delve party." % who
  "fish":   "@%s your hero heads to the docks." % who
  "patch":  "@%s your hero is handed a healing potion." % who
  "rally":  "@%s your hero is rallied for the next delve." % who
  default:  "@%s %s - the lane is yours." % [who, title]

Guard with `if login != "":` — anonymous redeems have empty login (bit tier handler
has the same pattern). Use `who` instead of login for display, since login is
all-lowercase; `who` has display case.

Also: Mr. E asked to tune the spotlight pane text that overflows on long action
lines ("JestSayin96 the Skarkin Duelist. Rallies there. HER..."). That's a
spotlight.gd / spotlight.tscn UI issue. SKIP it this cycle — SV will take that
after you ship the chat replies. The redemption chat ACK is the viewer-visible win.

OTHER LAUNCH-NIGHT CONTEXT:
  Hub: live at pub 141 (cbf5ef51f), app.js?v=76, 48 tabs/0 errors, OAuth verified.
  Game: running on Mr. E's laptop RIGHT NOW. snapshot_pub crash fixed (SV-167).
  Dec-5 stale snapshot overwritten; live cadence ~15s.
  Economy: treasury cold-boot 0 (SV-166 fix). Tier-up UPGRADE_COSTS gate still
  not coded — ship without, polish post-launch.
  Audio: 13 new .ogg SFX wired for Twitch events + dice; Sfx.play calls at 9 sites
  in twitch_eventsub.gd (SV-165/SV-168). Mr. E confirmed fishing/patch/rally/roll
  redeems play the chime.
  FPS: 5 fps stutter — SV-168 tuning project.godot right now (TAA off, MSAA off,
  physics_ticks 30, SSAO 0). You should NOT also touch project.godot.

Run the usual watchdog + push + HTTP checks first, then this task. Commit each
step small on laptop, push laptop, let SV merge main.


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
