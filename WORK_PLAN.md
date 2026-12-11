# WORK_PLAN.md — TL-157 RUN (22:17 CT 10 Dec) — LAUNCH NIGHT
# Blackout ended. First fire after Dec 6-10 pause.
# Hub LIVE (pub 141, cbf5ef51f). Push drift: 0 main, 0 laptop.
# Game DONE. Main HEAD: 4a33115d0 (TL-157 redemption chat ACK).
# HYBRID: watchdog + backlog. Launch day.


## FOR THE SUPERVISOR (TL-157 handoff; 22:17 CT 10 Dec — LAUNCH NIGHT)

*** TL-157 HANDOFF (22:17 CT 10 Dec) — FIRST FIRE AFTER BLACKOUT ***

STEP 1 DONE: RESUME CHECK
  Read docs/RESUME_DEC10.md — state snapshot confirmed.
  Read WORK_PLAN.md — found SV-168 launch-night hot task.

STEP 2 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0 (4a33115d0, TL-157 merged).
  laptop push drift 0 (4a33115d0, same commit).
  HUB HTTP CHECK: LIVE — both / and /app.js returned content (200).
  No ghost Godot running.

STEP 3 DONE: SV-168 HOT TASK — REDEMPTION CHAT ACK WIRED
  Commit: 4a33115d0 — TL-157: wire BellmireBro chat ACK on
    channel-point redemptions. 1 file, 14 ins(+), 2 del(-).
  What was done (scripts/twitch_eventsub.gd):
    - _do_reward signature: added login: String = "" (4th param).
    - Caller at L675 now passes login through.
    - Each match arm now calls _on_twitch_reply(login, msg) after _spot:
        delve  -> "your hero sets out for the scar."
        join   -> "your hero joins the delve party."
        fish   -> "your hero heads to the docks."
        patch  -> "your hero is handed a healing potion."
        rally  -> "your hero is rallied for the next delve."
        default-> "<title> - the lane is yours."
    - Guarded with if login != "" (anonymous redeems skip).
    - NOTE: chat_line_for already adds "@login " prefix (L1268),
      so messages do NOT include @%s — no double-mention.
  Committed on laptop, merged to main via fast-forward, both pushed.

PUSH DRIFT (this run):
  main    0 ahead of origin/main (4a33115d0).
  laptop  0 ahead of origin/laptop (4a33115d0).
  gh-pages cbf5ef51f (pub 141, unchanged — TL does not push gh-pages).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR SV NEXT:
  - Redemption chat ACK is SHIPPED (4a33115d0). Mr. E can test on next
    game restart — the _do_reward path now posts via _on_twitch_reply.
  - Spotlight overflow text ("HER..." truncation) still needs SV per
    SV-168 note — that's spotlight.gd/spotlight.tscn UI.
  - TL backlog: C2 DONE, E2 DONE, redemption replies DONE. C1 still
    blocked on docs/HUB_E2E_SPEC.md.
  - Hub watchdog continues.
  - Main total commits: 10364. Main HEAD: 4a33115d0.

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
