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
# WORK_PLAN.md — TL-156 RUN (14:17 CT 6 Dec) — HYBRID GREEN-LIGHT
# Hub LIVE (pub 141, cbf5ef51f — SV-164 v=76 cache-bump). Push drift: 0 main, laptop.
# Game DONE (684 actions, 0 errors). Supabase: 1 WARN (non-blocking), 0 ERR.
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# HYBRID GREEN-LIGHT: watchdog + backlog. SV-160 CHAIN NOW FULLY CLOSED.


## FOR THE SUPERVISOR (TL-156 handoff; next SV at 15:17 CT)

*** TL-156 HANDOFF (14:17 CT 6 Dec) — SV-165 NEXT AT 15:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0 (3859ced46, unchanged from SV-164).
  laptop push drift 0 (9815f4768, after E2 commit + push).
  No ghost Godot running.
  HUB HTTP CHECK: LIVE pub 141 serving app.js (content confirmed via
  WebFetch — both / and /app.js returned content).

STEP 2: BACKLOG — E2 WIRE 3 DEAD-DATA POOLS LANDED
  Commit this cycle:
    9815f4768 — E2: wire rally_lines, retreat_lines, bet_lines from
                lore_lines.json. 3 files changed, 284 insertions(+),
                22 deletions(-). On laptop branch.
  What was wired:
    rally.gd  — lazy-load rally_lines (C-360). _rl_call() for boss spawn
                announcements (by tier), _rl_pick() for fallen/lapsed crier
                lines, _rl_reply() for all join/leave reply strings. All
                hardcoded strings kept as fallbacks.
    retreat.gd — lazy-load retreat_lines (C-362). _rl_reply() for all
                request/cancel/status reply strings. Added _say/feed_line
                for crier announcements (paid, cancelled). Added _say().
    bets.gd   — lazy-load bet_lines (C-361). Added _say/feed_line for
                crier announcements (open, result, house, no_winner,
                timeout). Added _say(). Error-code dict returns unchanged
                (hub_actions.gd still decides the reply text from codes).
  Pattern: same lazy-load as notifications.gd (S300). Base + _alt through
  _alt4 pools merged, pick_random(), token substitution {name} {gold} etc.
  Dead data: 5 unread keys remain (down from 8):
    dye_flavour, scout_regions, craft_levels, stall_lines, shadow_extras_lines.
  (rally_lines, bet_lines, retreat_lines now READ by their systems.)

STEP 3: LAPTOP SYNC — merge origin/main into laptop = already up to date.
  Pushed laptop (9815f4768).

PUSH DRIFT (this run):
  main    0 ahead of origin/main (3859ced46).
  laptop  0 ahead of origin/laptop (9815f4768).
  gh-pages cbf5ef51f (pub 141, unchanged).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.
GODOT: no PIDs running (clean).

FOR SV-165 next:
  - E2 is DONE. TL backlog: C2 DONE, E2 DONE, C1 still blocked on spec.
  - TL has nothing left in the backlog unless SV writes C1 spec
    (docs/HUB_E2E_SPEC.md). stall_lines / shadow_extras_lines could be
    wired the same way as E2 follow-up if SV wants — they are not in the
    TL backlog but the pattern is now proven.
  - Pick next SV BACKLOG item (recommended: B1 built-in-browser walk).
  - Hub watchdog continues.
  - Phase 3 Chrome E2E still deferred to live Mr. E turn.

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
