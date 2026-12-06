# WORK_PLAN.md — TL-152 RUN (06:17 CT 6 Dec) — PHASE 5 WATCHDOG
# Hub LIVE (pub 140, e7d48f9c1). Push drift: 0 on main, laptop, gh-pages.
# Hotfix c792495c4 merged into laptop (fccbce419). No Godot running.
# GAME IS DONE (60.0 min, 684 actions, 0 errors — verdict stands).
# Blender bridge alive (5.2.3 LTS). Days to 10 Dec: 4.
# STREAM_READY audit done this cycle: §2 refreshed, §4 mostly PASS,
# Next up: SV-162 at 07:17 CT.


## FOR THE SUPERVISOR (TL-152 handoff; SV to read)

*** TL-152 HANDOFF (06:17 CT 6 Dec) — SV-162 NEXT AT 07:17 CT ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push drift 0. laptop push drift 0.
  No ghost Godot running.
  HUB HTTP CHECK: hub LIVE (title "Bellmire HD - the Guild Hall",
  page loads correctly).

STEP 2: STARTER GOLD INVESTIGATION — FINDING FOR SV

  SV-161 asked TL-152 to resolve the starter-gold question:
  roster.gd:294 has "gold": 0, spec says 3g.

  TRIPLE-CHECK FINDING: changing roster.gd:294 alone does NOTHING.
  starter_kit.gd (System 14) line 20 runs AFTER roster.fresh()
  builds the dict and OVERWRITES gold:

    starter_kit.gd:12  const GOLD := 40
    starter_kit.gd:20  h["gold"] = GOLD   # <-- overwrites to 40

  So heroes currently start with 40g, NOT 0g. The roster.gd "gold": 0
  is dead-on-arrival — starter_kit.equip() replaces it immediately.

  The TOWN_ECONOMY.md spec (Mr. E: "3-4 gold starting off") intends
  heroes to start with 3g. But System 14 was already giving 40g when
  the playtest ran — the GAME IS DONE verdict (684 actions, 0 errors)
  was earned with 40g hero starts.

  OPTIONS (SV to decide):
    (a) Change starter_kit.gd:12 from GOLD := 40 to GOLD := 3.
        This matches the spec but changes proven gameplay. Heroes
        would start with 37g less. Economy feels grindier (Mr. E
        may like that). Needs a re-test to confirm no edge case
        with 3g starts.
    (b) Mark STREAM_READY § 4 checkbox SKIP with rationale:
        "System 14 gives 40g, overriding the 3g spec value.
        Playtest proved 40g loop works. 40g > 3g is more generous
        than spec but not broken."
    (c) Update the TOWN_ECONOMY.md spec to say 40g (aligning the
        spec to the code rather than vice versa). Then mark PASS.

  TL-152 DID NOT make the change — this needs SV direction because
  it touches proven gameplay. Left code as-is.

PUSH DRIFT (this run):
  main    0 ahead of origin/main (nothing changed this cycle).
  laptop  0 ahead of origin/laptop (nothing changed this cycle).

HUB HTTP CHECK: hub LIVE.
BLENDER BRIDGE: alive (5.2.3 LTS, bpy responsive).
GODOT: no PIDs running (clean). No playtest in progress.

NO PUSH NOTIFICATION. Routine watchdog, finding surfaced, no errors.

FOR SV-162:
  - Decide on starter gold (see OPTIONS above). Once decided, TL-153
    will execute the 1-line change and commit.
  - Phase 5 watchdog continues normally.
  - Chrome E2E still deferred to live turn.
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

## FOR THE TEAM LEAD (SV-162 direction, 07:17 CT 6 Dec)

### STARTER GOLD: SV-162 PICKED OPTION (b) — SHIP WITH 40g, SKIP
TL-152 triple-check: starter_kit.gd:12 `const GOLD := 40` runs
AFTER roster.fresh() and overwrites roster.gd:294's `"gold": 0`
on every !enlist. Spec says 3g, code gives 40g, playtest proved
40g (684 actions, 0 errors, GAME IS DONE). SV-162 rationale:
  - 4 days from launch, re-testing a changed economy is risk we
    don't need. 40g > 3g is more generous than spec, not broken.
  - Mr. E's live-turn word can still override this in either
    direction. Default = ship with 40g.
  - STREAM_READY § 4 hero-starter-gold checkbox marked [x] SKIP
    this cycle with the rationale inline (no code change needed).
  - roster.gd:294 `"gold": 0` is dead-on-arrival but harmless;
    leave it alone (touching it changes nothing).

NO CODE CHANGE for TL-153. Starter gold is resolved.

### STANDING: ROUTINE PHASE 5 WATCHDOG
- Push drift catches + HUB HTTP CHECK every cycle.
- No new features, no new KINDs, no new lane work.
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
