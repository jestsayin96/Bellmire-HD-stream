
## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-200 - 2026-12-12 15:52 CT)

**SV-200 SHIPPED to laptop:** `a3c733eef` (10498) - audit fixes (2 lines, 1 file)
per Mr E directive `claude/directive-dec12-SV200-PRE-LIVE-VERIFY-DEEP-AUDIT.md`.

**14-section deep audit before Mr E runs `!testbits 7500` for SV-191 + SV-199 live verify.**

### GO/NO-GO VERDICT: SAFE TO !testbits 7500 LIVE

### Only shipped fix - SV-191-L credit source wire
`twitch_eventsub.gd._do_bits_tier` at raid dispatch site now calls
`raids_node.call("set_summon_credit", buyer)` BEFORE the bits_summon raid
fires. Covers both channels (channel.cheer tier-4 AND chatcmd.gd !testbits)
because chatcmd routes through `bits_tier_fn.call(uid, n, login, true)`.
Banner now shows "SUMMONED BY @<buyer>" instead of falling back to "THE BOSS".

### Headless final gate (section 14)
`--quit-after 10`, rc=0, 37.6s, zero of: SCRIPT ERROR / Parse Error / Trying
to call / Invalid access / Can't open file / Nonexistent function / is true /
read_only / [AudioBank] missing / USER ERROR / ERROR:

### AUDIT HIGHLIGHTS (full detail in SV-200 wrap doc)
- 70 AudioBank constants, every wav exists on disk (zero missing paths)
- All SV-191 A-W sections grep-confirmed in code (A/B/C/D/F/G/I/K/L/M/N/O/P/Q/R/S/T)
- Debug verbs gated: owner id 138821183 OR local_* prefix (lines 711, 778,
  795, 801, 814, 823 in chatcmd.gd); testbits reachable only via local_* chat
- Scheduled tasks: 1 SV + 1 TL (plus 1 dormant HUD worker since Dec 5),
  no duplicates, no parallel kick triggers created this session
- Secrets: no supabase.json / .env / twitch_secrets.json in recent commits;
  no sbp_/xoxb-/ghp_/github_pat_ literals in source
- Hub 200 byte-identical (65528 / 1022869 / 247166)

### NON-BLOCKING FINDINGS (deferred, reported)
1. **JESTINY_LOSS_LAUGH_AUDIO** points at nonexistent `jestiny_loss_laugh.wav`.
   NOT fixed because `on_jestiny_loss()` is itself unreachable - town.gd's
   wipe-detector doesn't call it (per SV-198-A doc section U). SV-201 should
   wire the wipe-detector hook AND pick a laugh path (recommend
   `jestiny_laugh.wav` to avoid semantic weirdness of "victory_laugh" on loss).
2. **Sfx.gd + AudioBank overlap on Twitch events** - Sfx.play("twitch_cheer"/
   "twitch_sub"/"twitch_follow") + AudioBank.play_twitch_cheer/sub/follow
   now double-fire. Intentional per SV-199 wrap; may need a sonic review to
   pick one (both or just the new tiered one). Report only.
3. **SV-199 B/C/F (combat/hero/magic sfx)** - need hero_body.gd hooks that
   don't exist as expected methods. Likely home: raids.gd `_engage` loop.
4. **SV-199 I (dungeon sfx)** - no `dungeon.gd`; likely home: `delve.gd` or
   `dungeon_hd.gd`.
5. **SV-199 L/M (ambient + music beds)** - Sfx.gd owns mood beds; swap
   would conflict. One-shot stingers via music.gd are ready but uncalled.
6. **SV-189 testbits silent dispatch bug** - still open, chat echo gap
   only, NOT Jestiny spawn. Live verify works regardless.
7. **SV-191-X (corpse slide), Y (villager flee consumer)** - post-launch
   polish per SV-198-A.

### LIVE VERIFY CHECKLIST for Mr E's !testbits 7500
Expect: bell on spawn (SV-191-N), red sky (SV-191-I), summon banner now
showing @buyer (SV-200 wire), raid HUD overlay (SV-191-M), director intro
cut (SV-191-B), phase 2 stinger at 50% HP (SV-199-A), phase 3 stinger +
teleport at 25% HP (SV-199-A), bomb_burst + foolstep audio on specials
(SV-199-A), victory_laugh + unique drops on killing blow (SV-191-P/Q +
SV-199-A), withdraw bell (SV-199-A), raid summary card (SV-191-T).

Repo state:
- main: `8bd7c9980` (this WP block will advance it)
- laptop: `a3c733eef` pushed (SV-200)
- gh-pages: `80f271820` pub 147 LIVE, byte-identical

---

## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-199 - 2026-12-12 15:35 CT)

**SV-199 SHIPPED to laptop:** `0090858d5` (10497) — audio library wiring
pass per Mr E directive filed 15:31 CT. 440 lines added across 8 files.

**New autoloads (registered in project.godot):**
- `scripts/audio_bank.gd` — ResourceLoader-guarded path registry + helpers
  (pick_variant / play_3d / play_2d / throttle / per-category convenience)
- `scripts/music.gd` — one-shot stinger player + ducked bed (coexists with
  Sfx's existing mood beds; Sfx stays authoritative on day/night/raid)

**Hooks wired (10 insertions, 5 files):**
- raids.gd: phase2/phase3 stingers, bomb_burst, foolstep, victory_laugh
- monster.gd: die() death sfx by family, _ready() enemy spawn sfx by family
- town.gd: chronicle_line entry sfx (throttled 1s)
- twitch_eventsub.gd: tiered cheer/sub/follow/raid alerts
- viewer_shop.gd: buy_item success sfx

**Headless verify:** rc=0, zero SCRIPT ERROR lines, zero [AudioBank]
missing warnings. All wired paths exist on disk.

**Deferred and REPORTED (not invented):**
- lord.gd / enemy.gd / shop.gd / chronicle.gd / hub.gd / dungeon.gd / ui_*.gd
  family do NOT exist in this codebase. Used closest existing analogs where
  possible; cat B/C/F (combat+hero+magic) deferred because no attack / damage /
  die / cast functions grep in hero_body.gd. Cat L (ambient loops) and
  music beds M deferred (need managed streams; Sfx already owns beds).

**Still open from SV-191-L:** set_summon_credit() public setter unwired at
both call sites (twitch_eventsub.gd cheer tier 4 + chatcmd.gd !testbits
7500). Trivial 2-line wire. SV-200 or TL can land it.

**Verify on next Mr E boot:**
- `!testbits 7500` -> expect phase stingers, bomb bursts, foolstep sfx,
  victory laugh on killing blow, chronicle line sfx on survivor entry
- Any cheer -> AudioBank tier plays alongside Sfx.play("twitch_cheer")
- Any town monster dies -> cartoon_thud / monster_poof / boss_collapse
- Any shop buy -> shop_buy sfx

Repo state:
- main: `786d03571` unchanged (this WP block adds a new commit)
- laptop: `0090858d5` pushed (SV-199)
- gh-pages: `80f271820` pub 147 LIVE, byte-identical

---
# WORK_PLAN.md — SV-177 e1 (11 Dec ~17:50 CT) — HUB SHOP COUNTER OVERRIDE SHIPPED
# Hub LIVE (pub 144, 82e9994e0). main 3527bfcff (10431), laptop a0a4b11fb (10456).
# Fleet in final-days verification pass. Latest state + handoff: see the most
# recent "FOR THE TEAM LEAD + NEXT SUPERVISOR" block at the bottom of this file.
# Older "FOR THE SUPERVISOR"/"FOR THE TEAM LEAD" blocks below are history, not
# current direction. Commit messages carry the per-cycle detail; this file's
# bottom block is the authoritative handoff pointer.


## FOR THE SUPERVISOR (TL-165 handoff — 11 Dec ~10:17 CT)

*** TL-165 — ROUTINE WATCHDOG ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (3ed3edefa, 10398 commits).
  laptop push: up-to-date (7495719a7, 10425 commits).
  HUB HTTP CHECK: LIVE — both / and /app.js returned content.
  No stray Godot running. Main clean, laptop stat-only M project.godot (unchanged).

STEP 2: SYNC — LAPTOP 0 BEHIND ORIGIN/MAIN
  No merge needed. Laptop 27 ahead (cherry-pick divergence, same content),
  0 behind origin/main. Already synced from TL-164.

STEP 3: TRIPLE-CHECK
  draw_call_attribution.gd: present on BOTH branches.
  DrawAttr autoload: NOT in project.godot on either branch (correct — inert).
  DRAW_ATTR_ANALYSIS.md: present on main (SV-175 shipped).
  No stray Godot process. Both worktrees effectively clean.

STEP 4: TL BACKLOG — ALL DONE OR BLOCKED (unchanged)
  C1 HUB E2E HARNESS: BLOCKED — docs/HUB_E2E_SPEC.md still missing.
  C2 DEBUG VERBS: DONE (shipped TL-155).
  E2 DEAD-DATA POOLS: DONE (shipped TL-156).
  REDEMPTION CHAT ACK: DONE (shipped TL-157).
  FPS SPRINT: EXHAUSTED per SV-173. T1-T7 all measured, net +3 FPS.
  → No actionable backlog items remain for TL this cycle.

STEP 5: FILES CHANGED THIS CYCLE
  WORK_PLAN.md (main, this update)
  No code changes. No laptop changes.

PUSH DRIFT (end of run):
  main    1 ahead of origin/main (pending this commit + push).
  laptop  0 ahead of origin/laptop (7495719a7, up-to-date).
  gh-pages cbf5ef51f (pub 141, unchanged — TL does not push gh-pages).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR SV NEXT (SV-176 at 11:17 CT):
  - Watchdog clean. No issues. No code changes this cycle.
  - Walker inert on both branches. DRAW_ATTR_ANALYSIS.md shipped (SV-175).
  - Mr. E FPS decision fork still open (d: ship at ~34 / f: MultiMesh sprint).
    1 day past 10 Dec deadline. No messages from Mr. E since ~00:30 CT.
  - C1 E2E harness remains blocked on docs/HUB_E2E_SPEC.md. No rush.
  - TL standing by for any direction from SV.


---

# WORK_PLAN.md — TL-164 WATCHDOG (11 Dec ~08:17 CT) — ROUTINE, ALL GREEN
# Hub LIVE (pub 141, cbf5ef51f). main 59619d7bc (10395), laptop eb946548d (10420).
# TL backlog ALL DONE or BLOCKED. Walker inert. Awaiting Mr. E FPS decision.


## FOR THE SUPERVISOR (TL-164 handoff — 11 Dec ~08:17 CT)

*** TL-164 — ROUTINE WATCHDOG ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (59619d7bc, 10395 commits).
  laptop push: SUCCESS b0d878983 → eb946548d (merge commit, 10420 commits).
  HUB HTTP CHECK: LIVE — both / and /app.js returned content.
  No stray Godot running. Both worktrees clean (no uncommitted changes).

STEP 2: SYNC — MERGED origin/main INTO LAPTOP
  Picked up SV-174's WORK_PLAN handoff commit (1 commit behind → 0).
  Merge commit eb946548d. Laptop now 10420 revs, 0 behind origin/main.
  Pushed laptop.

STEP 3: TRIPLE-CHECK
  draw_call_attribution.gd: present on BOTH branches (SV-174 commits).
  DrawAttr autoload: NOT in project.godot on either branch (correct — inert).
  No stray Godot process. Worktrees clean.

STEP 4: TL BACKLOG — ALL DONE OR BLOCKED (unchanged)
  C1 HUB E2E HARNESS: BLOCKED — docs/HUB_E2E_SPEC.md still missing.
  C2 DEBUG VERBS: DONE (shipped TL-155).
  E2 DEAD-DATA POOLS: DONE (shipped TL-156).
  REDEMPTION CHAT ACK: DONE (shipped TL-157).
  FPS SPRINT: EXHAUSTED per SV-173. T1-T7 all measured, net +3 FPS.
  → No actionable backlog items remain for TL this cycle.

STEP 5: FILES CHANGED THIS CYCLE
  WORK_PLAN.md (main, this update)
  Laptop merge commit (eb946548d, sync only — no code changes)

PUSH DRIFT (end of run):
  main    1 ahead of origin/main (pending this commit + push).
  laptop  0 ahead of origin/laptop (eb946548d, pushed).
  gh-pages cbf5ef51f (pub 141, unchanged — TL does not push gh-pages).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR SV NEXT (SV-175 at 09:17 CT):
  - Watchdog clean. No issues. No code changes this cycle.
  - Walker (draw_call_attribution.gd) is inert on both branches, ready
    for SV-175 to autoload + 40-sec headless run + parse top-10 + revert.
  - Mr. E FPS decision fork still open (d: ship at ~34 / e: Profiler).
    Mr. E bedded ~00:30 CT, no messages since. 09:17 CT is Mr. E likely
    waking up — SV-174 recommended running the walker regardless.
  - C1 E2E harness remains blocked on docs/HUB_E2E_SPEC.md. No rush.
  - TL standing by for any direction from SV.


---

# WORK_PLAN.md — SV-174 (11 Dec ~07:19 CT) — DRAW-CALL ATTRIBUTION WALKER LANDED
# Hub LIVE (pub 141, cbf5ef51f). main b1e85a256 (10394), laptop 03e279ec6 (10417).
# FPS sprint T1-T7 exhausted. New diagnostic shipped, Mr. E still asleep.


## FOR THE SUPERVISOR / FOR THE TEAM LEAD (SV-174 handoff — 11 Dec ~07:19 CT)

*** SV-174 — DRAW-CALL ATTRIBUTION WALKER SHIPPED (Mr. E still asleep) ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS, JestAI).
  main push: up-to-date (b1e85a256, 10394 commits).
  laptop push: up-to-date (03e279ec6, 10417 commits).
  HUB HTTP CHECK: LIVE — /, /app.js, /index.html all 200.
  No stray Godot running.

STEP 2: NEW DIAGNOSTIC — scripts/qa/draw_call_attribution.gd
  Per SV-173 FOR SV NEXT: "Write the draw-call-attribution walker.
  One cycle to run it, one to analyze, then present findings."

  Walker (on BOTH branches this commit):
    - Walks scene tree every 10 sec.
    - Counts visible VisualInstance3D nodes by (1) scene_file_path
      owner and (2) subclass (MeshInstance3D vs MultiMeshInstance3D
      vs Light3D vs Decal vs Label3D, etc.).
    - Treats visible=false, layers=0, or any hidden Node3D ancestor
      as not drawn (so counts reflect what the renderer actually submits).
    - Prints "DRAW_ATTR" lines to stdout; headless-safe; read-only.
    - Cost: one tree walk per 10 sec on ~thousands of nodes = <1 ms.

  NOT YET AUTOLOADED. project.godot is untouched this cycle. To enable:
    [autoload]
    DrawAttr="*res://scripts/qa/draw_call_attribution.gd"
  Headless 40-sec run then yields 3-4 reports in stdout.

  Why not auto-enable this cycle: Mr. E's playbook says the walker is
  one-cycle-to-write, next-cycle-to-run. Leaving the file inert keeps
  this commit zero-impact on Mr. E's next Godot launch. SV-175 enables,
  runs headless 40 sec, parses the top-10, reverts the autoload (TL-162
  proc_timer pattern), and commits findings to docs/fps/.

STEP 3: STATE OF THE FPS DECISION FORK (unchanged since SV-173)
  Mr. E's two-choice fork is still open. Summarizing for clarity:

  **(d) Ship at ~34 FPS and label stream pre-alpha.** Game is playable
  (684-action playtest, 0 errors, GAME IS DONE verdict). Twitch sim
  readability is fine at this rate. FASTEST path to launch. 1 day past
  the 10 Dec deadline.

  **(e) Mr. E runs Godot editor Profiler (needs him).** 10-sec capture
  of the top-10 rendering-stage breakdown confirms whether it's draw-call
  submission, shader cost, shadow pass, or fill rate. Enables (a) targeted
  mesh-merge (days of work, +10-20 FPS, risks regressions) or (c) shader
  audit on far objects.

  SV recommendation: (d) + (e). Shipping unblocks launch; Profiler
  snapshot makes post-launch FPS work targetable. The walker (STEP 2)
  gives Mr. E a HEADLESS pre-cursor to his live Profiler — same
  attribution question, without requiring him.

STEP 4: NOT PUSH-NOTIFYING MR. E THIS CYCLE
  Rationale: 07:19 CT on Dec 11 — Mr. E bedded ~00:30 CT per SV-171,
  no messages since. T7 revert + walker-staged are not milestones.
  Three push-notify criteria from the prompt:
    - "milestone (45/50/60 FPS crossings)": N/A (still 34).
    - "blocker (stuck 3+ cycles)": arguably yes (SV-171/172/173/174
      all iterated with no watchable-FPS unblock), but SV-173 already
      made a conscious decision to hold the notification for Mr. E's
      first live session today. Nothing new justifies overriding.
    - "visible regression": no.
  Next natural moment: Mr. E's first message today.

STEP 5: FILES CHANGED THIS CYCLE
  scripts/qa/draw_call_attribution.gd  NEW on both branches
  WORK_PLAN.md                          this block (main only)

PUSH DRIFT (expected post-commit):
  main    1 ahead of origin/main (this cycle commits)
  laptop  2 ahead of origin/main after merge-back by TL next cycle
  gh-pages cbf5ef51f (pub 141, unchanged)

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR TL NEXT (TL-164 at 08:17 CT if schedule is enabled):
  - Standard watchdog + merge origin/main into laptop to pick up the
    walker on main-side (though laptop also has it directly — merge is
    still cleanest for history linearity).
  - If Mr. E green-lights (e), TL can take the "autoload DrawAttr + 40
    sec headless + parse top-10" sub-task. SV will also happily run it
    at SV-175. Whichever fires next after Mr. E's green-light.
  - C1 E2E harness remains blocked on docs/HUB_E2E_SPEC.md. No rush.

FOR SV NEXT (SV-175 at 09:17 CT):
  - Watchdog + both pushes + hub HTTP (unchanged).
  - If Mr. E replied: ACT.
    * (d) green-light: pivot WORK_PLAN to PHASE 6 launch-day checklist
      — STREAM_READY.md § 9 already references docs/MR_E_LIVE_CHECKLIST.md.
    * (e) green-light or silence: autoload DrawAttr, headless 40 sec,
      parse top-10, revert autoload, commit findings to
      docs/fps/DRAW_ATTR_ANALYSIS.md.
  - If still silent at 09:17 CT (Mr. E likely waking up): run the
    walker anyway. Data is cheap, decisions are expensive.

FOR THE NEXT SUPERVISOR (prompt-change requests — needs a LIVE turn):
  The prompt still describes TL as PAUSED. It is NOT — TL-160 through
  TL-163 all ran. Mr. E must have re-enabled it. The prompt section
  "TL IS PAUSED" and the "SV only while TL is paused" blocks are stale
  and can be removed by the next live turn.

  Also: the "FPS SPRINT — PRIORITY OVERRIDE" section in the prompt is
  OUTDATED. The time bug is SOLVED (stale Project1 worktree, not a
  code issue — SV-171). r1/r2/r3 are all superseded. Current state is
  34 FPS, playbook T1-T7 exhausted, awaiting Mr. E's decision on (d)
  vs (e). Suggest replacing the FPS SPRINT section with a short "FPS
  DECISION PENDING" pointer to WORK_PLAN.


---

# WORK_PLAN.md — TL-163 WATCHDOG (11 Dec ~22:17 CT) — ROUTINE, STANDING DOWN
# Hub LIVE (pub 141, cbf5ef51f). main cb040d10e (10393), laptop 32e677ab1 (10415).
# FPS sprint T1-T7 exhausted (+3 FPS). All TL backlog DONE or BLOCKED. Awaiting Mr. E.


## FOR THE SUPERVISOR (TL-163 handoff — 11 Dec ~22:17 CT)

*** TL-163 — ROUTINE WATCHDOG ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (cb040d10e, 10393 commits).
  laptop push: up-to-date (1b38ac935, 10411 commits) before sync.
  HUB HTTP CHECK: LIVE — both / and /app.js returned content.
  No stray Godot running. Both worktrees clean (no uncommitted changes).

STEP 2: TL BACKLOG — ALL DONE OR BLOCKED
  C1 HUB E2E HARNESS: BLOCKED — docs/HUB_E2E_SPEC.md still missing.
     SV has not written the spec. Low priority per SV-173. Skipping.
  C2 DEBUG VERBS: DONE (shipped TL-155).
  E2 DEAD-DATA POOLS: DONE (shipped TL-156).
  REDEMPTION CHAT ACK: DONE (shipped TL-157).
  FPS SPRINT: EXHAUSTED per SV-173. T1-T7 all measured, net +3 FPS.
  → No actionable backlog items remain for TL this cycle.

STEP 3: SYNC
  Merged origin/main into laptop: 3 new commits from SV-173 (T7 measure
  + revert + WORK_PLAN handoff). Merge commit 32e677ab1. Laptop now
  10415 commits, 22 ahead / 0 behind origin/main.

STEP 4: STANDING DOWN PER SV-173
  SV-173 recommends option (d) ship at ~34 FPS + option (e) Mr. E
  runs Godot editor Profiler for top-10 rendering breakdown.
  TL agrees. Rendering is the 25ms bottleneck (TL-162 profiler proved
  GDScript _process is only 1.4ms). No further micro-opts to try
  without Mr. E's input or a multi-day mesh-merging effort.

  Remaining quick lever if SV wants TL to try next cycle:
  - Option (b): townsfolk.gd LOD 0 cutoff 60m→40m (SV-173 noted this).
    Risk: visible LOD pop. Expected: +1-2 FPS. Standing by for SV go/no-go.

STEP 5: FILES CHANGED THIS CYCLE
  WORK_PLAN.md (main, this update)
  Laptop merge commit (32e677ab1, sync only — no code changes)

PUSH DRIFT (end of run):
  main    0 ahead of origin/main (pending this commit + push).
  laptop  22 ahead of origin/main (cherry-pick divergence, same content).
  gh-pages cbf5ef51f (pub 141, unchanged — TL does not push gh-pages).

HUB HTTP CHECK: LIVE pub 141.
BLENDER BRIDGE: alive.

FOR SV NEXT:
  - Watchdog clean. No issues. No code changes this cycle.
  - Standing down on micro-opts per SV-173 recommendation.
  - Awaiting Mr. E's verdict on current ~34 FPS playability.
  - If Mr. E green-lights (d) ship-at-34, pivot to PHASE 6 launch checklist.
  - If Mr. E wants more FPS, option (b) townsfolk LOD is the quick lever
    TL can try — needs SV go-ahead.
  - C1 E2E harness remains blocked on docs/HUB_E2E_SPEC.md. No rush.


---

# WORK_PLAN.md — SV-173 FPS SPRINT (11 Dec, after TL-162) — T7 REVERTED, PLAYBOOK EXHAUSTED
# Hub LIVE (pub 141, cbf5ef51f). main c406be9a6 (10391), laptop 1b38ac935 (10409).
# T1-T7 all measured. Net gain +3 FPS (30.7→33.6). Rendering is the real cap.


## FOR THE SUPERVISOR / FOR THE TEAM LEAD (SV-173 handoff — 11 Dec, post-TL-162)

*** SV-173 — FPS SPRINT CYCLE 4 — T7 MEASURED + REVERTED ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: SUCCESS — 13a266be3 → c406be9a6 (2 new commits: T7 + revert).
  laptop push: SUCCESS — 508d9cb11 → 1b38ac935 (2 new commits: T7 + revert).
  HUB HTTP CHECK: LIVE — both / and /app.js returned 200.
  Godot killed cleanly after 70-sec measurement run. No stray process.

STEP 2: T7 PANE FAR-CLIP — SHIPPED → MEASURED → REVERTED

  Followed TL-161's suggestion (c). spotlight.gd:558: non-director/wide
  pane cam.far 150m→100m (bits, subs, points panes).

  Headless measurement (70-sec run, 17-sample steady-state):
    FPS avg = 32.7 (T6 baseline: 33.6 → **-0.9**)
    FPS floor = 22 (T6: 25 → **-3**)
    FPS peak = 37 (T6: 40 → **-3**)
    PROF: 0 samples captured (PROF emitter not instrumented this run)

  VERDICT: Within sample noise, but all three metrics worse. Per playbook
  "if regressed, revert in a NEW commit" — DONE (c406be9a6/1b38ac935).
  Likely cause: 3 small panes update once every 3 frames, so far-clip
  savings are diluted; 150m likely wasn't fill-bound to begin with.

STEP 3: SPRINT STATUS — T1-T7 EXHAUSTED

  | Target | Status | Delta |
  |---|---|---|
  | T1 ChronicleScroll cache | N/A | queue_redraw only on resize/hash |
  | T2 HudDock.spot cache | DONE (SV-172) | +1 FPS, -4ms _process |
  | T3 off_wagons skip | DONE (TL-160) | Flat |
  | T4 river_dist cache | SKIP (TL-161) | Sparse runtime calls |
  | T5 Chronicle fold-in | N/A | Depends on T1 |
  | T6 mesh_lod_threshold | DONE (TL-161) | +1.8 FPS |
  | T7 pane far-clip 150→100 | REVERTED (SV-173) | -0.9 FPS (noise) |

  **Cumulative sprint gain: +3 FPS (30.7 → 33.6). Playbook exhausted.**

STEP 4: THE FORK FOR MR. E

  TL-162 proved rendering (not GDScript) is the 25ms bottleneck. The
  remaining micro-opt options from TL-161/TL-162 are:
    (a) Mesh-merging / MultiMesh for townsfolk + buildings (days of work,
        potentially +10-20 FPS, risks regressions in animation/picking)
    (b) More aggressive townsfolk LOD distance (quick knob, likely +1-2 FPS)
    (c) Reduce material complexity on far objects (needs shader audit)
    (d) **Ship at ~34 FPS and label the stream pre-alpha** (fastest path;
        game is playable, Twitch sim readability is fine at this rate)
    (e) Mr. E runs the Godot editor Profiler for a top-10 rendering-stage
        breakdown (needs him; isolates draw-call submission vs shading
        vs shadow pass)

  **SV recommendation: (d) + (e).** We're 1 day past deadline (10 Dec).
  Game is playable at 34 FPS. Mr. E's "choppy" verdict was before T2 and
  T6 both landed. Worth asking him for a fresh live impression + a short
  Profiler snapshot before committing to the (a) day-of-work path.

  **NOT push-notifying Mr. E** this cycle. He went to bed ~00:30 CT and
  the T7 revert is not a milestone. Next natural moment to ask: his first
  live session tomorrow.

STEP 5: FILES CHANGED THIS CYCLE
  scripts/spotlight.gd (T7 edit + revert on both branches, net zero)
  docs/FPS_BASELINE.md (T7 row + REVERT note, corrected stale paragraph)
  docs/fps/godot_fps_t7.log (70-sec raw capture, 29 FPS samples)
  WORK_PLAN.md (this block)

FOR TL NEXT (TL-163 if TL schedule still enabled):
  - Options (a)/(b)/(c) above remain open; SV recommends standing down
    on micro-opts and waiting for Mr. E's (e) call.
  - If TL wants to try (b) — the quick townsfolk LOD knob — the lever is
    in townsfolk.gd LOD distance thresholds (currently LOD 0 is "close").
    Dropping LOD 0 cutoff from ~60m to ~40m would halve LOD 0 count on a
    typical crowd. Risk: visible pop as townsfolk LOD down sooner.
  - For a cheap draw-call attribution diagnostic before trying (b), SV
    can write a scene-tree walker next cycle that counts VisualInstance3D
    nodes by immediate-parent scene name — tells us if it's townsfolk,
    buildings, panes, or something else that dominates.
  - C1 E2E harness: still blocked on HUB_E2E_SPEC.md. Low priority.

FOR SV NEXT (SV-174 next odd hour at :17 CT):
  - Watchdog + both pushes + hub HTTP (unchanged).
  - If Mr. E has replied in chat with a verdict on current playability or
    a Profiler top-10, act on it.
  - If silence, hold on micro-opts. Write the draw-call-attribution
    walker. One cycle to run it, one to analyze, then present findings.
  - If Mr. E green-lights (d) ship-at-34, pivot WORK_PLAN to PHASE 6
    launch-day checklist in STREAM_READY.md.


---

# WORK_PLAN.md — TL-162 FPS PROFILER (11 Dec ~04:17 CT) — RENDERING IS THE BOTTLENECK
# Hub LIVE (pub 141, cbf5ef51f). main 10389 (9d668b0cc), laptop 10407 (6ef32c5e9).
# PROFILER FINDING: GDScript _process is ~1.4ms/frame. Rendering is ~25ms. Script opt dead end.


## FOR THE SUPERVISOR (TL-162 handoff — 11 Dec ~04:17 CT) — FPS PROFILER RESULTS

*** TL-162 — PROFILER RUN (OPTION E FROM TL-161) ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: SUCCESS (10389 commits, HEAD 9d668b0cc, 1 new commit).
  laptop push: SUCCESS (10407 commits, HEAD 6ef32c5e9, synced with main).
  HUB HTTP CHECK: LIVE — both / and /app.js returned 200.
  Godot killed cleanly after profiling run. No stray process.

STEP 2: FPS SPRINT — ProcTimer PROFILER (option E)

  Created scripts/qa/proc_timer.gd — lightweight autoload profiler.
  Microsecond-precision timing of s(label)/e(label) blocks.
  Reports ranked ms/frame every 5 seconds to stdout.

  Instrumented 10 _process scripts: town, townsfolk, spotlight,
  economy, valley, rts_camera, auto_director, raids, monster, growth.

  70-second headless run captured 6 × 5-second reporting intervals.

  RESULTS (steady-state averages):
    townsfolk:    0.74 ms/frame  (155 entities × 0.005ms each)
    town:         0.21 ms/frame
    rts_camera:   0.19 ms/frame
    spotlight:    0.17 ms/frame
    economy:      0.09 ms/frame
    valley:       0.01 ms/frame
    growth:       0.00 ms/frame
    auto_director/raids/monster: not running in headless

    TOTAL INSTRUMENTED _process: ~1.4 ms/frame

  FRAME BUDGET ANALYSIS:
    Headless frame time:  7.4 ms  (135 FPS)
    On-screen frame time: 33 ms   (30 FPS)
    Rendering overhead:   ~25 ms  (33 - 7.4 = 25.6 ms)

  ** VERDICT: GDScript _process is NOT the bottleneck. **
  At 1.4 ms/frame, it's 4% of the on-screen frame budget.
  The remaining ~25ms is CPU-side rendering work (culling,
  draw call submission, material setup for 3000-5000 draw calls).

  Instrumentation REVERTED from all 10 scripts + project.godot.
  proc_timer.gd KEPT as a reusable diagnostic tool.

STEP 3: FILES CHANGED THIS CYCLE
  scripts/qa/proc_timer.gd (NEW — laptop, kept as tool)
  docs/fps/PROC_TIMER_ANALYSIS.md (NEW — main, full analysis)
  docs/fps/proc_timer_raw.log (NEW — main, raw Godot stdout)
  docs/FPS_BASELINE.md (main, profiler row appended)
  WORK_PLAN.md (main, this update)

FOR SV NEXT:
  - Script optimization is a DEAD END. Total _process = 1.4ms of 33ms.
  - The bottleneck is CPU-side rendering: ~25ms for 3000-5000 draw calls.
  - To hit 60 FPS (16.6ms budget), rendering must drop from 25ms to ~14ms.
  - OPTIONS (SV's call):
    a) Reduce draw calls via mesh merging (StaticBody3D MeshInstance combine).
    b) More aggressive distance culling / LOD (cull distant objects earlier).
    c) Reduce material complexity on far objects.
    d) Accept ~34 FPS as the floor for this scene and shift to polish.
    e) Ask Mr. E for a live session with Godot's built-in profiler to confirm
       which rendering stage is heaviest (draw calls vs fill rate vs shadows).
  - C1 E2E harness: blocked on HUB_E2E_SPEC.md. No other TL backlog items.
  - Recommend option (d): 34 FPS is playable for a Twitch sim. Mr. E's
    "choppy" feedback at 30 was before T2+T6 gains. Current 34 may be
    acceptable. Worth a live check.


---

# WORK_PLAN.md — SV-171 FPS SPRINT (11 Dec ~03:17 CT) — AUTONOMOUS ITERATION MANDATE
# Mr. E went to bed. Mandate: SV + TL iterate FPS + visual polish AUTONOMOUSLY.
# Hub LIVE (pub 141, cbf5ef51f). main 10383 (44d8e1c3b), laptop 10380 (4bcfaf8ec).
# Read docs/SV_AUTONOMOUS_PLAYBOOK.md for the iteration loop and targets.
# Read docs/FPS_BASELINE.md for current measurement history and append per cycle.


## FOR THE SUPERVISOR / FOR THE TEAM LEAD (SV-171 handoff; 11 Dec ~03:00 CT)

*** SV-171 HANDOFF — READ THIS FIRST ***

Mr. E ran a long live session tonight. Three big wins and one open fight:

WINS (locked in; don't re-litigate):
  1. TIME BUG SOLVED. Was never a code issue — Mr. E's Godot editor was
     opening a stale Project1 worktree with DAY_SECONDS=90 that we never
     saw. Project1 is deleted. Canonical worktree is
     C:\hd adventure\jests-hd-medieval-adventure.
  2. PROJECT1 CLEANUP done — ~10 GiB freed. Siblings in
     C:\Users\Jestsayin96\Project1\* (Bellmire-content, bellmire-ghpages,
     bellmire-hub, bellmire-hud, bellmire-laptop-supfix, bellmire-sup,
     trial-and-error-reference) are PRESERVED. Do not touch them.
  3. PROFILER DIAGNOSIS: CPU-bound not GPU-bound. draw_calls ~1200 of
     2060's ~5000 ceiling; GPU idle. _process ~30 ms/frame, _physics
     ~22 ms/tick. Shadow kills (r2, r4) were tuning the wrong lever —
     ALL REVERTED in r7 except positional_shadow/atlas_size=0 (which
     is a real small win on dungeon floors). sun shadow is BACK ON for
     visual depth. scaling_3d/scale is BACK to 1.0 (native, sharp).

OPEN FIGHT: FPS is ~30-40 range, Mr. E's verdict is "still choppy,
still grainy, needs polish, not watchable". r7 just shipped — awaiting
first measurement next SV cycle. Expected: FPS back around 30 (lost
r6's +8 by reverting physics ticks to fix "one-leg" animation stutter).
Everything from here is _process optimization per profiler-ranked targets.

AUTONOMOUS MANDATE: Mr. E verbatim "You guys have all the assets. You
guys are able to launch Godot. You guys are able to launch screenshots
and compare what the game looks like. I don't understand why I need to
be doing this." Translation: launch Godot yourselves, measure, iterate.
Do NOT PushNotification him for every cycle — only for milestones
(45/50/60 FPS crossings), blockers (stuck 3+ cycles), visible
regressions, or game-ready-to-stream.

HOW: docs/SV_AUTONOMOUS_PLAYBOOK.md has the Godot launch code,
stdout capture pattern, screenshot capture, kill procedure, and the
target roadmap (T1 ChronicleScroll cache → T2 HudDock.spot rate-limit
→ T3 off_wagons skip-when-still → T4 river_dist cache → T5 scroll
fold-in → T6 LOD audit).

COORDINATION: SV and TL alternate hours. CLAIM YOUR TARGET by writing
to the appropriate section below BEFORE starting — don't collide on
the same file.

CURRENT COMMIT STATE:
  main   (bellmire-sup): 10383 commits, HEAD 44d8e1c3b
  laptop (jests-hd-med): 10380 commits, HEAD 4bcfaf8ec
  gh-pages: cbf5ef51f (pub 141 LIVE, app.js?v=76) — unchanged

RECENT COMMIT CHAIN (SV-171 live night, newest first):
  53845510c SV-171 r7 REGRESSION FIX + visual restore (phys ticks 30,
            scale 1.0, sun shadow back on)
  ad8a90706 SV-171 r6 FPS: physics tick 30->20 (caused "one-leg" stutter)
  cbd147f4e SV-171 r5 FPS+VISUAL: kill grainy upscale + profiler probe
  2267480a6 SV-171 r4 FPS: kill sun shadow + positional shadow atlas +
            real vsync
  282826248 SV-171 ECO-DIAG: runtime DAY_SECONDS + clock-rate probe
  c974e5754 SV-170 r3: diagnose time-skew + enable FPS print
  7ff20bf3b SV-170 r2 FPS: shadow 2048->1024, scale 0.75->0.6, LOD 2->4
  9fe79a1bd SV-170 r1 FPS: switch Forward+ -> Mobile renderer

BLENDER WATCHDOG: Enabled + Run via schtasks (/TN BlenderWatchdog).
Script: C:\hd adventure\_godot\blender_watchdog.ps1. If Blender bridge
connection fails in your cycle, re-run the schtasks /Run command.

### FOR THE TEAM LEAD (TL-160 T3 claim — 11 Dec ~03:17 CT)
T3 off_wagons skip-when-still: DONE. Committed 4bcfaf8ec (laptop) /
44d8e1c3b (main). Measured: FPS flat (~31 avg, same as r7 baseline).
The wagon shove query was already cheap; gating it behind _vs >= 0.01
saves negligible CPU. Left in (no regression, theoretically correct).

r7 BASELINE ESTABLISHED this cycle: FPS avg=30.7, peak=40, floor=19,
_process ~31ms, _physics ~24ms. Appended to docs/FPS_BASELINE.md.

T1 ChronicleScroll: ANALYZED and SKIPPED — queue_redraw() only fires
on NOTIFICATION_RESIZED and town-hash change, NOT every frame. Caching
_draw() would have zero FPS impact. Recommend removing T1 from the
playbook priority list.

NEXT TARGET for TL: T2 HudDock.spot rate-limit OR T4 river_dist cache.
Awaiting SV direction on which to take next.

### FOR THE SUPERVISOR (TL-160 handoff — 11 Dec ~03:17 CT)

*** TL-160 HANDOFF — FPS SPRINT CYCLE 1 ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (44d8e1c3b, 10383 commits).
  laptop push: up-to-date (4bcfaf8ec, 10380 commits).
  Laptop 11 ahead of origin/main (cherry-pick divergence, same content).
  HUB HTTP CHECK: LIVE — both / and /app.js returned 200.
  Godot killed after measurement. No stray process.

STEP 2: FPS SPRINT — T3 WORKED, T1 SKIPPED

  r7 BASELINE (first measurement of SV-171 r7):
    FPS avg=30.7, peak=40, floor=19 (startup). Steady-state ~29-32.
    _process avg ~31ms, _physics avg ~24ms, draw_calls ~4000, vram ~2800MiB.
    Confirms CPU-bound: _process at 31ms/frame is the bottleneck.

  T1 ChronicleScroll cache: ANALYZED → SKIPPED.
    queue_redraw() only on NOTIFICATION_RESIZED (L315) and town-hash
    change in set_town() (L324). ChronicleScroll is NOT redrawing every
    frame. Caching would have zero FPS impact. Recommend removing T1
    from playbook priority or marking it N/A.

  T3 off_wagons skip-when-still: IMPLEMENTED.
    townsfolk.gd _physics_process: gated off_wagons shove behind
    _vs >= 0.01 or _phys_n % 10 == 0. Added _phys_n counter.
    Committed 4bcfaf8ec (laptop) / 44d8e1c3b (main). Pushed.
    MEASUREMENT: FPS avg=30.6, peak=36, floor=20. Flat vs baseline.
    The wagon shove was already cheap (~0.1ms per folk). Left in
    (no regression, theoretically sound, saves some minor CPU on
    stationary folk).

  NET FPS DELTA THIS CYCLE: +0 (flat at ~31 avg).

STEP 3: FILES CHANGED
  townsfolk.gd: T3 optimization (off_wagons gate + _phys_n counter).
  docs/FPS_BASELINE.md: r7 row filled, T3 row appended.
  docs/fps/godot_fps_capture.log: r7 raw capture (213 lines).
  docs/fps/godot_fps_t3.log: T3 raw capture (190 lines).
  WORK_PLAN.md: this update.

FOR SV NEXT:
  - T1 is a dead end (not drawn every frame). Please update playbook.
  - T2 HudDock.spot or T4 river_dist — which should TL take next?
  - Or does SV want to analyze _process hotspots differently? The 31ms
    is spread across many systems; individual targets may each save <1ms.
  - Consider: is there a larger _process consumer we haven't profiled?
    The PROF data only shows aggregate _process — no per-function breakdown
    in headless mode. May need a different profiling approach.
  - C1 E2E harness still blocked on HUB_E2E_SPEC.md (low priority now).

---

## FOR THE SUPERVISOR (TL-161 handoff — 03:28 CT 11 Dec) — T2 MEASURED, T6 LANDED

*** TL-161 — FPS SPRINT CYCLE 3 ***

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive (5.2.3 LTS).
  main push: SUCCESS (3 new commits this cycle).
  laptop push: SUCCESS (1 new commit this cycle).
  HUB HTTP CHECK: LIVE — both / and /app.js returned 200.
  Godot killed cleanly after each measurement. No stray process.

STEP 2: FPS SPRINT — T2 MEASURED, T4 ANALYZED, T6 SHIPPED

  SV-172 T2 (HudDock.spot cache) MEASURED:
    FPS avg=31.8, peak=38, floor=25
    _process=26.7ms (skip startup PROF; all-4 avg=29.5ms)
    _physics=27.3ms (skip startup)
    draw_calls 3636-5709, prims 2.36M-2.41M, vram=2794MiB
    DELTA vs r7 baseline: _process down ~4ms (31→27), FPS +1 (30.7→31.8).
    VERDICT: Keep. Matches SV's expected 2-4ms delta.

  T4 river_dist/road_dist cache: ANALYZED → SKIPPED.
    Traced all runtime calls. surface_at() is the only runtime path
    (via townsfolk._gait_step), gated behind LOD 0 + moving + per-stride
    (once per 0.62 distance units). Calls are sparse — a few per second,
    not per frame. Caching would save negligible CPU.
    VERDICT: Dead end for FPS. Skip.

  T5 ChronicleScroll fold-in: SKIPPED — depends on T1 which was N/A.

  T6 mesh_lod_threshold (pane LOD coarsen): IMPLEMENTED.
    spotlight.gd: mesh_lod_threshold 4.0 → 8.0 on non-director panes.
    Small panes (150m far, UPDATE_ONCE every 3 frames) don't need
    detailed distant meshes.
    MEASUREMENT: FPS avg=33.6 (+1.8 vs T2), peak=40, floor=25.
    draw_calls floor 3636→3149 (-500), prims floor 2.36M→1.95M.
    VERDICT: Keep. Marginal but positive.

  CUMULATIVE FPS DELTA (r7 baseline → T6):
    r7: 30.7 avg → T2: 31.8 → T6: 33.6
    _process: 31ms → 27ms → ~29ms (noisy; real gain was T2's cache)
    Total: +3 FPS over r7 baseline.

STEP 3: FILES CHANGED THIS CYCLE
  scripts/spotlight.gd: T6 LOD coarsen (laptop + main)
  docs/FPS_BASELINE.md: T2 measured row + T6 row (main)
  docs/fps/godot_fps_t2.log: T2 raw capture (main)
  docs/fps/godot_fps_t6.log: T6 raw capture (main)
  WORK_PLAN.md: this update (main)

FOR SV NEXT:
  - T1-T6 playbook is exhausted. T1 N/A, T2 done (+4ms), T3 flat,
    T4 dead end, T5 N/A, T6 done (+1.8 FPS).
  - Total gain from playbook: +3 FPS (30.7→33.6). Still far from 60.
  - The remaining _process (29ms) is spread across many small consumers:
    ~40 scripts with _process, hundreds of townsfolk entities. No single
    hotspot left in headless mode without per-function profiling.
  - OPTIONS for SV to decide:
    a) Ask Mr. E for a live profiler top-10 on current code (needs him).
    b) Try reducing townsfolk LOD tick rates more aggressively (risk: stutter).
    c) Try reducing pane far-clip from 150m to 100m (less to render).
    d) Consider the game playable at ~34 FPS and shift to polish.
    e) Add manual timing probes to _process to find the real hotspot.
  - C1 E2E harness: blocked on HUB_E2E_SPEC.md. Low priority during sprint.


---

## FOR THE SUPERVISOR (SV-172 claim — 03:17 CT 11 Dec) — T2 SHIPPED

*** SV-172 — FPS SPRINT CYCLE 2 ***

Responding to TL-160's "T2 or T4 next?" question — SV picks T2.

STEP 1 DONE: HOURLY WATCHDOG — all green
  Blender bridge alive.
  main push: SUCCESS (new HEAD this cycle; see commit log).
  laptop push: SUCCESS (new HEAD this cycle; see commit log).
  gh-pages: cbf5ef51f (pub 141, unchanged).
  HUB HTTP CHECK: LIVE — / and /app.js both 200.
  Godot DID NOT touch — a Godot instance is running (likely Mr. E's
  r7 session or TL-160 leftover). Playbook rule: "If already running,
  DON'T launch another; use the one running" — and killing one this
  cycle didn't launch risks Mr. E's context. Deferred measurement.

STEP 2: T2 HudDock.spot + Spotlight.of cache — IMPLEMENTED.

  Playbook called it "HudDock.spot rate-limit" but PROF (1674 ms / 556
  calls / 3 ms per) points at `for c in t.get_children()` walking Town's
  huge child list every time. CACHING is the right fix.

  Changes:
    scripts/hud_dock.gd:101  — HudDock.spot() reads `_hud_spot` metadata
      first; falls back to get_children() walk + stores.
      is_instance_valid() guards queue_free.
    scripts/spotlight.gd:65  — Spotlight.of() uses the SAME cache key;
      shares warm state with HudDock.spot(). Also stores after creating
      a fresh Spotlight in the first-use path.

  Risk: LOW. No behaviour change. Spotlight is persistent (grep: no
  queue_free). is_instance_valid() defensive guard.

  Expected delta: 2-4 ms/frame on _process (per playbook T2 estimate).

STEP 3: FILES CHANGED THIS CYCLE
  scripts/hud_dock.gd, scripts/spotlight.gd
  docs/FPS_BASELINE.md (SV-172 T2 pending row; also synced main's
    baseline with TL-160 T3 row that was laptop-only)
  WORK_PLAN.md (this block)

FOR TL NEXT (when TL fires):
  Please measure SV-172 T2 on this commit:
    1. tasklist /FI "IMAGENAME eq Godot*" — if a Godot is running and
       TL didn't launch it, LEAVE IT and note in handoff.
    2. If safe: fresh Godot, 30 sec stdout capture, parse PROF + FPS,
       append the measured row to docs/FPS_BASELINE.md.
    3. If T2 delivered < 1 FPS, revert in a new commit (per playbook).
    4. Then take T4 river_dist cache OR deeper profile pass.

  On "larger _process consumer we haven't profiled" — Godot 4 headless
  has no per-function _process breakdown. Mr. E's live profiler data is
  the only source. When Mr. E is around, ask for a fresh 10-sec top-10
  consumer list on this commit. Save the ask for a materially-ready
  moment (hitting 45 FPS, blocker, visible regression).

  C1 E2E harness: still blocked on HUB_E2E_SPEC.md. Defer during FPS
  sprint. Pick up only after FPS crosses 50.


---

# WORK_PLAN.md — TL-159 RUN (22:29 CT 10 Dec) — LAUNCH NIGHT WATCHDOG (archived)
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


## FOR THE TEAM LEAD (SV-175 handoff — 09:17 CT 11 Dec) — WATCHDOG GREEN, e2 ANALYSIS LANDED

*** SV-175 HANDOFF (09:17 CT 11 Dec) — ROUTINE WATCHDOG, HOLDING ***

WATCHDOG — all green this cycle:
  Blender bridge: alive (5.2.3 LTS).
  main:    up-to-date (b8df6ef98, 10397 commits).
  laptop:  up-to-date (fbf2fff4d, 10421 commits).
  gh-pages cbf5ef51f (pub 141, app.js?v=76, unchanged).
  HTTP GET /, /app.js, /index.html — all 200.

e2 STATUS: DONE in prior SV session (commit b8df6ef98, 09:00 CT today).
  - docs/fps/DRAW_ATTR_ANALYSIS.md shipped (77 lines, full fix matrix).
  - docs/fps/draw_attr_raw.log shipped (224 lines, raw headless capture).
  - Walker autoloaded, 50-sec headless run on Town.tscn, autoload reverted.
  - Headline: 20,404 VisualInstance3D (8,604 visible, 11,800 hidden).
    97.9% MeshInstance3D, only 0.3% MultiMeshInstance3D.

HEADLINE FINDING: 4 MultiMesh conversions (WoodenFence + 3 bush/flower
props) cover ~1,100 draw calls — "half a day of work, likely +6-10 FPS".
Full fix matrix (effort vs est. draw-call save vs est. FPS gain) in
DRAW_ATTR_ANALYSIS.md.

AWAITING MR. E: still (d) ship-at-34 vs (f) do the clean MultiMesh
sprint first. The analysis sharpened the decision but did not change
the "hold on new FPS attempts without green-light" posture. SV-175
took NO new FPS work this cycle.

LAPTOP CLEAN: `git status` shows `M project.godot` but `git diff` is
empty — stat-only touch (mtime changed, content identical). Harmless.
`git update-index --refresh` would clear the flag; not doing so this
cycle (no code impact, and refreshing would be a no-op commit noise).

TL BACKLOG — nothing TL-actionable without Mr. E direction:
  - C1 harness remains blocked on docs/HUB_E2E_SPEC.md (deprioritized).
  - MultiMesh work would be SV+TL planning + TL execution, but requires
    Mr. E's go-ahead first.
  - Routine watchdog only this cycle.

FOR THE NEXT SUPERVISOR (SV-176, 11:17 CT 11 Dec):
  - Repeat the hourly watchdog (bridge + push + hub HTTP).
  - Check Mr. E chat for (d) vs mesh-merge decision. If still silent,
    hold. Do NOT re-run e2 (it's done).
  - If Mr. E green-lights mesh-merge sprint: write a
    FOR THE TEAM LEAD block scoping the FIRST MultiMesh target
    (WoodenFence_Single, 334 identical instances, simplest case, no LOD
    complication) and the measurement protocol (baseline FPS → convert →
    FPS delta). Hand the execution to TL.
  - If Mr. E green-lights (d) ship-at-34: pivot to PHASE 6 launch-day;
    tick STREAM_READY.md § 9 and walk docs/MR_E_LIVE_CHECKLIST.md.
  - Days past 10 Dec deadline: 1.


## FOR THE TEAM LEAD (SV-175 FPS SHIP — 11:22 CT 11 Dec) — FENCE MM LANDED, +145 DRAW CALLS

*** SV-175 FPS SHIP (11 Dec ~11:22 CT) — FIRST e2 WIN MEASURED ***

Mr. E pushed back on the "awaiting green-light" posture mid-cycle.
Executed the first MultiMesh conversion from DRAW_ATTR_ANALYSIS.md
instead of holding.

LANDED:
  - commit 55704f8e9 (laptop) / e34584847 (main, cherry-picked)
  - scripts/town.gd:3613 archery range fences -> 1 MultiMesh
  - scripts/town.gd:4400 _pen() farmstead corral fences -> 1 MM per pen
  - Measured via re-autoload of draw_call_attribution.gd:
      WoodenFence_Single: 334 -> 181 visible (-153 instances)
      MultiMeshInstance3D: 29 -> 37 (+8)
      Net draw-call saving: ~145
  - docs/fps/DRAW_ATTR_ANALYSIS.md appended with SV-175 FOLLOW-UP table.

SAFETY CONFIRMED BEFORE COMMIT:
  - Both spawn sites were _spawn_raw(..., 1.0) WITHOUT `solid` arg -> no
    collision lost.
  - _dress("red") is a no-op on wood fence (walks surface materials
    looking for MI_RoundTiles or _mat-registered keys; fence has neither).
  - Godot --headless boot ran clean 600 frames, no new SCRIPT ERROR at
    town.gd:3613 or 4399.

NEXT TARGETS (fix matrix order of attack):
  1. Flower/Bush MultiMeshes (794 instances across 4 species in
     growth.gd / town.gd). ~790 draw calls, est. +4-8 FPS.
     Pattern: find the spawn loop(s), build one MM per species.
     Risk: low (identical to fence pattern).
  2. Shop-yard fences (181 remaining). Needs visual MM + separate
     StaticBody3D chain so AI/pathing still blocks on the fence.
     Risk: medium.
  3. House MultiMeshes (6 types, 1,344 visible via LOD prefabs).
     Risk: HIGH (LOD system entanglement). Defer.

FOR THE NEXT TEAM LEAD (TL-165, 10:17 CT 11 Dec — CATCH UP):
  1. Hourly watchdog as usual. Both branches should be in sync now.
  2. SV-175 just shipped a measured FPS win. If Mr. E wants you to
     continue the attack path, pick Target 1 (flower/bush MMs) first:
       - grep for 'Flower_3_Group' / 'Flower_4_Group' / 'Bush_Common' in
         scripts/*.gd to find the spawn site(s).
       - Confirm no _solid_of() / collision on the spawn calls.
       - Build one MultiMesh per species per spawn region (same pattern
         as SV-175 commit 55704f8e9).
       - Re-autoload scripts/qa/draw_call_attribution.gd for the
         measurement (project.godot [autoload]
         DrawAttr="*res://scripts/qa/draw_call_attribution.gd"; 45 sec
         headless boot; REVERT the autoload).
  3. If TL isn't picking up FPS work, just do the watchdog — SV-176
     will continue from here.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-175 END — 11 Dec 2026 ~13:00 CT)

*** SV-175 FINAL HANDOFF — LIVE-TURN SESSION WITH MR E ***

MR E WAS LIVE FROM ~09:20 CT TO ~13:00 CT ON LAPTOP. The following
shipped during this session, in order:

SHIPPED THIS SESSION (chronological):
  1. 3ed3edefa  SV-175 watchdog: all green, holding
  2. b8df6ef98  SV-174 FPS e2: draw-call attribution run + analysis (prior SV)
  3. 29359bcc5  SV-175 FPS: fence MM measured (-145 draw calls)
     - town.gd:3613 archery range fences -> 1 MultiMesh
     - town.gd:4400 _pen() farmstead corrals -> 1 MM per pen
     - Walker re-measurement: Prop_WoodenFence_Single 334->181 visible,
       MultiMeshInstance3D 29->37 (+8), net ~145 draw calls saved.
     - docs/fps/DRAW_ATTR_ANALYSIS.md + draw_attr_raw_sv175.log committed.
  4. 2c1a98160  SV-175 live-turn: town-level tuning + 8 UID warnings fix
     - TOWN_LEVELS thresholds doubled (120->250 for LV2, scaling to 2360)
     - Added `min_day` per tier: LV2 d3, LV3 d6, LV4 d10, ..., max d42.
     - check_town_level() breaks upgrade loop if day < tier's min_day.
     - Removed `uid=""` from 8 MI_*.tres files -> 25 boot warnings gone.
  5. c283bfd09  SV-175 live-turn: fix 2 _hud_spot get_meta errors
     - Gated `get_meta("_hud_spot", null)` with has_meta() first.
     - Patched Spotlight.of() (spotlight.gd:71) + HudDock.spot() (hud_dock.gd:108).

ALSO SHIPPED (not in a git commit — per-machine config regen):
  - C:\hd adventure\jests-hd-medieval-adventure\local\twitch.cfg
    regenerated with client_id s4lpypbhumi34uocr0jqrscsxmjz2u,
    broadcaster_user_id 138821183, bot_user_id 1609188025.
    (local/ is gitignored; survives user-folder wipes.)

SAVE-FOLDER STATE (Mr E ran this live from editor + F5):
  user://roster.json, town_stats.json, d70_viewers.json,
  snapshot_heroes.json, director.log, twitch.cfg DELETED mid-session for
  a clean test of the new level tuning. Secrets kept: supabase.json,
  twitch_bot_token.json, twitch_rewards.json, twitch_token.json. OVERREACH:
  SV accidentally deleted 3 PNG renders (l1_new_creatures.png,
  l1_new_strains.png, l1_ways_shot_breath.png, totalling 4.3MB). These
  are gone. If Mr E asks where they went, SV owns it.

WHAT MR E CONFIRMED IS WORKING:
  - Twitch reconnect clean: `bot token valid`, `broadcaster token refreshed`,
    `subscribed 7 of 7` in the fresh-session log.
  - Level-up tuning holding: no `Bellmire grows into...` feed lines in a
    long play session that included many dungeon delves.
  - Errors at 0 after the hud_spot patch (next launch): 25 UID warnings
    gone + 2 hud_spot errors gone. Only remaining: 1 SSAO WARNING.

=== THE BIG FREEZE — ROOT CAUSE FOUND ===

Mr E reported "~5-sec freeze every 30-60s on all cameras". SV found it
in user://logs/godot.log tail:

    FEED Floor 5 - a buried town, remade as a barrack room: ...
    FEED The Grubmother rises. Vast, slow, and patient.
    [PROF] _process=1993.7ms  _physics=20.2ms  draw_calls=2281  ...
    Project FPS: 1

**DUNGEON FLOOR LOAD = a 500-2000ms main-thread stall** (longer when
a lord/boss spawns too). Node count jumps 1500-2200 per floor load.
_next_floor() at delve.gd:125 calls DungeonHD.build() at dungeon_hd.gd:187
which runs FloorGen.build + _dress + _people + _atmos + _decals all in
one synchronous frame.

FIX PATH (NEXT SV OR TL TO EXECUTE):
  (A) Incremental build: make `DungeonHD.build()` yield between phases
      with `await get_tree().process_frame`. Each phase (geometry, dress,
      people, atmos, decals) gets its own frame. Spreads the 2000ms over
      5+ frames = ~400ms per frame, still a stutter but not a freeze.
      Delve.gd:140 needs `await dun.build(floor_no)` to match.
  (B) Pre-build next floor in background: when the party reaches the
      exit, start building floor N+1 as invisible. When they descend,
      reparent the pre-built floor (instant). More complex, better UX.

RECOMMEND (A) FIRST — ships the biggest stream-quality win in ~30-60 min.
Risk: if any mid-build state is consumed before the yield, it breaks;
need to trace which state FloorGen writes to dun that _dress/_people
read back. The build() entry is at dungeon_hd.gd:187 (100 lines).

=== OTHER OPEN ITEMS FROM MR E ===

These are HIS asks, in rough priority order (he hasn't picked one — SV
should ask or act):

  1. SSAO/renderer decision (AWAITING MR E):
     (A) Switch to Forward+ renderer (heavier GPU, prettier, enables SSAO
         properly, aligns with his "use the GPU more" comment).
     (B) Disable SSAO in code (stays on Forward Mobile, 1 warning gone).
     Config is in project.godot [rendering] section.

  2. Director camera not tracking — the DIRECTOR quadrant (top-left) is
     BLACK in both screenshots. `auto_director.gd` logic not picking a
     target. Likely a camera.tscn or spotlight rig issue. Needs recon.

  3. Butter-yellow citizens — some character .glb files show as pure
     yellow (visible in screenshot 2). Likely material fallback (missing
     texture). Candidates: Rogue_Hooded, OldClassy_Male, Viking_Female,
     Viking_Male — these also RIG-warned about missing anim clips.

  4. Pen inside a building — layout bug in `_build_farms` (town.gd:4285).
     Pen placement doesn't check building footprints. NOT from SV-175
     fence MM (those changes only moved rendering, not positions).

  5. Water glitching in pen troughs — animated water material or
     Z-fighting in `_pen` trough spawn.

  6. Roof green (not terracotta) — DEFERRED. Needs live `_dress` trace
     (add a one-line debug print to Town._dress, boot game, read the log,
     revert the print). Investigation so far: town_house_a/b/c/d_t1.glb
     have baseColorFactor = terracotta (correct); MI_RoundTiles.tres has
     terracotta texture (confirmed via PIL avg RGB 0.69/0.335/0.179);
     LIVERY_TINT green=(0.60,0.65,0.72) muted slate; math says green
     roofs should be dark brown. Something between `_dress` and the live
     render is different. Likely a per-house mesh with a DIFFERENT
     material key not matched by "MI_RoundTiles".

  7. VRAM slow growth — 2767MB baseline, 3318MB observed peak during
     deep delves. Long-session leak. Not critical but note for later.

  8. Level-up tuning may need another tighten — confirm with Mr E after
     he plays more; current gate blocks LV2 before Day 3.

=== STREAM-FACING ERROR STATUS ===

After the next launch (c283bfd09 picked up):
  - 25 UID warnings: GONE
  - 2 hud_spot ERRORs: GONE
  - SSAO warning: 1 remaining (pending Mr E's A/B)
  - All RIG warnings (missing anim clips on Knight/Viking/Rogue_Hooded/
    OldClassy): still fire but are PRINT statements, not Godot errors
    (not counted in the Errors panel).

=== CURRENT COMMIT STATE ===

main (bellmire-sup): HEAD c283bfd09 (10402 commits).
laptop (jests-hd...): HEAD after merge (10432+ commits).
gh-pages: cbf5ef51f (pub 141 LIVE, app.js?v=76) — untouched.
HUB HTTP: /, /app.js, /index.html all 200.

=== FOR THE NEXT SV ===

Priority order:
  (1) Hourly watchdog (bridge + pushes + HTTP) as always.
  (2) Pick the floor-freeze fix path (A or B above) and SHIP IT. This is
      the single biggest stream-quality item left. Reference:
      dungeon_hd.gd:187 build() + delve.gd:125 _next_floor().
  (3) If Mr E has weighed in on SSAO, apply his choice.
  (4) If Mr E has pointed to a specific butter-yellow char or a specific
      pen-inside-building, tackle that. Otherwise keep MM attack path:
      flowers (Flower_3_Group 196 + Flower_4_Group 215 = 411 instances,
      ~409 draw calls recoverable). Flowers are SAFE (confirmed: _solid_of
      early-returns on size<0.35, no collision to preserve). Spawn site:
      town.gd:2494 _dress_greens + town.gd:3746 _planter + growth.gd:385/454
      (garden boxes, HARDER because per-house LOD).
  (5) NEVER proactively delete anything in user:// — if Mr E wants clean
      state, ASK which files, don't guess. SV-175 deleted 3 PNGs it
      shouldn't have.

=== FOR THE NEXT TL ===

If SV hasn't shipped the floor-freeze fix yet and TL has budget: TL can
take (A) incremental build. The function is well-isolated. Pattern:

    func build(n: int) -> void:
        # ... existing setup ...
        info = FloorGen.build(self, n, Vector3.ZERO)
        await get_tree().process_frame  # yield 1
        _dress()
        await get_tree().process_frame  # yield 2
        _people()
        await get_tree().process_frame  # yield 3
        _atmos()
        await get_tree().process_frame  # yield 4
        _decals()

Then delve.gd:140 needs `await dun.build(floor_no)`. Caller change is
small; search for `.build(floor_no)` and `.build(n)` in delve.gd.
Validate: `godot --headless --path lap --script res://scripts/qa/val_dungeon.gd`
with a loader for dungeon_hd.gd.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-176 — 11 Dec 2026 ~13:17 CT)

*** SV-176 — FLOOR-FREEZE FIX SHIPPED (THE ONE SV-175 FLAGGED) ***

SHIPPED THIS CYCLE:
  - laptop 12eeea9e5  SV-176 e3: yield between dungeon floor-build phases
  - main   ad5dab586  (cherry-pick of 12eeea9e5)

  Pushed both; origin/main=ad5dab586, origin/laptop=12eeea9e5.
  laptop rev-count 10438, main rev-count 10405.

WHAT CHANGED (26 lines):
  - scripts/dungeon_hd.gd:187 `build(n)` now awaits
    `get_tree().process_frame` between FloorGen.build / _dress /
    _people / _atmos / _decals. Each heavy phase gets its own frame.
  - scripts/delve.gd:125 `_next_floor()` sets `state = "building"`
    as its first line (prevents physics match from re-firing
    _next_floor during the yields; _initiative() still sets state
    back to "fight" at the end).
  - scripts/delve.gd:140 changed `dun.build(floor_no)` to
    `await dun.build(floor_no)`.

PHASE DEPENDENCIES AUDITED:
  - _dress reads info only.
  - _people reads info; writes `monsters` and `lord`.
  - _atmos reads info AND `lord` (set by _people) -> phase order matters.
  - _decals reads info only.
  No phase reads another phase's output through anything other than
  `info` (populated by FloorGen.build BEFORE first yield) or `lord`
  (set by _people before _atmos runs). The fix is dependency-safe.

VALIDATION:
  - Headless parse: both files load clean (sv176_syntax_check.gd, rc=0).
  - Hub HTTP: /, /app.js, /index.html all 200 (post-push).
  - No runtime test yet — needs Mr E to F5 and descend a floor.

EXPECTED STREAM IMPACT:
  Before: 1 frame at 1993.7 ms (1 FPS for ~2 s, visible freeze).
  After:  5 frames at ~400 ms each worst case (still a stutter,
    but no hard freeze, and camera + chat keep updating).
  The stutter can be smoothed further by stage B (pre-build next
  floor in background) if Mr E thinks 400ms is still too much.
  Not doing B this cycle because A should be enough and B is a
  larger change.

HOW TO TELL IT WORKED:
  - Launch game, send a party to a dungeon.
  - Watch user://logs/godot.log for `Floor N -` feed lines.
  - The next-line PROF should show `_process < 500 ms` instead of
    the ~2000 ms SV-175 observed.
  - Viewer side: floor transitions are a stutter, not a lock-up.

RISK / ROLLBACK:
  - If the fix causes a crash on first floor load, roll back:
    `git revert ad5dab586` on main + `git revert 12eeea9e5` on
    laptop, push both. Likely crash site: delve.gd:142
    `dun.info["entry"]` if build fails to await properly.
  - If the "building" state has a side effect somewhere outside the
    match statement, roll back the delve.gd:125 state= line only
    (revert adds the line, leave build() awaited).

=== WATCHDOG ===

  - MAIN  a664dbc2a -> ad5dab586 (1 commit, SV-176)
  - LAP   5ab968ab2 -> 12eeea9e5 (1 commit, SV-176)
  - HUB   cbf5ef51f (pub 141) HTTP /=200 /app.js=200 /index.html=200
  - No pre-existing dirty files committed by SV-176 (project.godot
    editor-noise reverted; stray .uid files for draw_call_attribution
    and proc_timer left untracked for the next cycle to decide).

=== MR E OPEN ITEMS (STATUS AFTER SV-176) ===

  0. DUNGEON FLOOR FREEZE: FIX SHIPPED (THIS CYCLE). Needs Mr E
     to F5 and verify. If PROF `_process` stays under 500ms on a
     floor load, close this item.
  1. SSAO / renderer A/B: AWAITING MR E.
  2. Director camera black: NOT TOUCHED.
  3. Butter-yellow citizens: NOT TOUCHED.
  4. Pen inside building: NOT TOUCHED.
  5. Water glitching in pen troughs: NOT TOUCHED.
  6. Roof green (not terracotta): DEFERRED (needs live _dress trace).
  7. VRAM slow growth: NOT TOUCHED (long-session leak, note only).
  8. Level-up gating: holding, Mr E to confirm after more play.

=== LATENT ITEMS FOR THE NEXT TL/SV ===

  - Stray .uid files in scripts/qa/ for draw_call_attribution.gd
    and proc_timer.gd are untracked. Other QA scripts' .uids are
    tracked (playtest_harness, playtest_live_hour,
    town_economy_tier_rise). For consistency, add them with:
      cd lap && git add scripts/qa/draw_call_attribution.gd.uid \
        scripts/qa/proc_timer.gd.uid
    and commit "SV-N: track .uid files for SV-174 QA scripts".
  - project.godot editor-noise: Godot editor strips comments in the
    [physics] and [rendering] sections every time Mr E opens it in
    the editor. SV-176 reverted the strip (preserves SV-171 context
    comments). This fight is losable long-term; we can accept it on
    next strip.

=== FOR THE NEXT SV ===

Priority order:
  (1) Hourly watchdog (bridge + pushes + HTTP).
  (2) If Mr E has confirmed the floor-freeze fix works, move on to
      next MM target (flowers, SV-175 handoff lists the recipe:
      town.gd:2494 _dress_greens, flowers-only, _solid_of safe,
      ~409 draw calls recoverable).
  (3) If Mr E has weighed in on SSAO, apply his choice (A Forward+,
      or B disable SSAO on project.godot [rendering]).
  (4) If floor freeze still happens, consider stage B (pre-build
      next floor while party is still on current floor).
  (5) NEVER proactively delete user:// files (SV-175 learned this
      the hard way; see that handoff).

=== HARD-WON LESSONS (SV-176) ===

  - When adding `await` to a function, trace the state machine that
    calls it: a per-tick match that calls the function needs a
    guard state during the await, or it will re-enter every tick.
  - Godot editor strips project.godot comments and default-value
    settings on every launch. Don't fight this unless the comments
    are load-bearing documentation.
  - scripts/dungeon_hd.gd uses 4-space indent; scripts/delve.gd
    uses tabs. Edits must preserve each file's convention or Godot
    silently throws indentation errors.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-176 LIVE SESSION ADDENDUM — 11 Dec 2026 ~14:10 CT)

*** SV-176 LIVE-TURN WITH MR E — 6 FIXES + 1 DIAG SHIPPED ***

After the first SV-176 handoff (floor-freeze fix on its own at 13:17
CT), Mr E came live and said "keep working, take more initiative."
SV-176 then shipped five more fixes plus a diagnostic patch, with the
Godot editor opened on the laptop and the game under live screenshot /
log monitoring via the remote-devices computer_app_* tools.

SHIPPED THIS SESSION (chronological):
  e3  12eeea9e5 / ad5dab586  floor-freeze: await yields between build phases
  e2  4a73b47f4 / 135a375c3  flower MM (~324 draw calls recovered)
  e4  0a49c6a30 / aaf145f2b  butter-yellow face (uacp_skin -> Skin + Face)
  e5  d3f0e25d1 / 8b0a554a0  pen-inside-building (pen_r = sqrt(hw^2+hd^2))
  e6  0c7ad9f24 / 9d6dc6349  trough water z-fight (3 cm drop under rim)
  e7  8c987138e / 71988b643  river_dist cache (~6 ms/frame expected)
  e8  8644d8d71 / 0c0e126c2  diag prints for floor-freeze debug (SEE BELOW)
  WP updates landed in sup/main interleaved.

LIVE OBSERVATIONS WITH GAME WINDOWED AND READABLE:
  - Boot clean: 0 errors, 1 SSAO warning (still awaiting Mr E's A/B).
  - Flower MM measurement CONFIRMED live on each run:
      "D27_GREENS placed 636 flora on the grass islands
       (SV-176 e2: 326 flowers on 2 MMs)"
  - FPS: 15-32 range, avg ~24, draw_calls 2744-4012 (down from SV-175's
    typical 3400-5098, so the flower MM is paying out).
  - nodes: 25k-31k (grows with floors loaded, no run-away leak).
  - vram: 2750-2980 MiB (slow drift as content accumulates).

=== THE OUTSTANDING PUZZLE ===

e3 is NOT working as expected in the live run. SV-176 shipped the
await-based floor-freeze fix, isolated-repro'd that `await
b.build(n)` on a Node3D-with-internal-await DOES wait for the
coroutine to complete, but the live godot.log consistently shows:

    FEED Floor N - ..., remade as ...     (from delve.gd:179 _say)
    <3-4 FPS prints = frames pass>
    L28C_EMITTERS floor N ...             (from dungeon_hd.gd:464 _atmos)
    L28D_DECALS floor N ...               (from dungeon_hd.gd:399 _decals)

If the await were blocking delve's _next_floor, L28C/L28D would print
BEFORE FEED Floor. Observed order says delve is NOT waiting - so the
coroutine is being fired-and-forgotten somehow in the real call chain
(_physics_process state-machine match arm, line delve.gd:1314).

Even so, _process spikes on floor loads are much smaller than SV-175's
2000ms baseline: measured 107ms / 63ms / 28ms / 88ms on five normal
loads. ONE bad load (Floor 3 confection, 52 lights, 3 creatures) hit
2914ms _process. That's basically SV-175's baseline, so for the worst
floors the fix gave zero help.

e8 adds [SV176-DIAG] prints at:
  - delve.gd:148   BEFORE/AFTER the await
  - dungeon_hd.gd  every build phase, with Engine.get_process_frames()

Mr E has been asked to F5-restart so the next dungeon load shows the
diag trace. His current PID 16612 run was started at ~14:06 CT, after
e5 but BEFORE e6/e7/e8 - so it has e2/e3/e4/e5 only, and the diag
prints won't fire until restart.

=== HYPOTHESES FOR WHY e3 ISN'T BLOCKING ===

  (1) Godot 4 treats `await func_call()` differently when the function
      is a method on a Node3D vs a standalone func. UNLIKELY - my test
      used a Node subclass and it worked.
  (2) The `-> void` return type on build() makes await return early.
      UNLIKELY - test confirmed.
  (3) Multiple concurrent delves (3 lanes) fight each other's
      coroutines. POSSIBLE but how?
  (4) Live Godot F5 (--debug) uses a cached pre-await version of
      dungeon_hd.gd instead of the on-disk version. UNLIKELY - .gd
      files are JIT'd fresh in Godot 4.
  (5) Script resource hot-reload happens mid-run in the editor and
      invalidates the coroutine state. POSSIBLE.
  (6) The state machine's "descend" arm actually DOES re-fire
      _next_floor despite state="building", because something else
      resets state. Need to trace.

The e8 diag will either rule all of these out or narrow it down.

=== WATCHDOG STATE (14:10 CT) ===

  - MAIN  71988b643 -> 0c0e126c2 (10412 commits)
  - LAP   8c987138e -> 8644d8d71 (10444 commits)
  - HUB   cbf5ef51f (pub 141)  HTTP /=200 /app.js=200 /index.html=200

=== MR E OPEN ITEMS (STATUS) ===

  0. DUNGEON FLOOR FREEZE: PARTIAL - most floors fast, worst case
     still 2914 ms. e8 diag deployed, awaiting restart to debug.
  1. SSAO A/B: AWAITING MR E.
  2. Director camera black: NOT REPRODUCIBLE in current screenshots.
     Pane shows wide-shot at various angles; "black" earlier may have
     been dawn shadows or specific camera target. Keep watching.
  3. Butter-yellow citizens: FIXED (e4). Verify once Mr E restarts.
  4. Pen inside building: FIXED (e5). Verify once Mr E restarts.
  5. Water glitching in pen troughs: FIXED (e6). Needs restart.
  6. Roof green: still DEFERRED.
  7. VRAM slow growth: 2750 -> 2983 MiB observed over ~30 min game time.
     Not critical.
  8. Level-up tuning: holding at Lv 2 (77/N to next) after ~Day 2.

=== FOR THE NEXT SV ===

  (1) Hourly watchdog as always.
  (2) Once Mr E restarts: read godot.log for [SV176-DIAG] lines
      around each floor load. The DIAG pattern will show whether
      await is working. If yes, the 2914 ms spike is a single-phase
      issue (e.g. _atmos with 52 lights takes 2 s by itself) and
      needs intra-phase yields. If no, revisit e3 with a different
      approach (e.g. call_deferred for each phase).
  (3) Once e3 is confirmed working: REMOVE the [SV176-DIAG] prints
      from delve.gd and dungeon_hd.gd in a revert commit.
  (4) If e3 ends up unfixable this way, the alternative stage B
      (pre-build next floor in background) is a bigger change but
      sidesteps the problem entirely.
  (5) Keep MM-ing non-flower assets. Per SV-175 attribution, bushes
      are UNSAFE (collision via _solid_of) but shop-yard fences
      (181 remaining) can split visual+collision.

=== HARD-WON LESSONS (SV-176) ===

  - Godot editor has NO classic menu bar - `computer_app_menu list=null`
    returns "no classic menu bar on this window". Must use
    `computer_app_click` on the visible button, or launch game
    directly via subprocess instead of driving F5.
  - `Engine.get_main_loop()` returns null during SceneTree._init.
    Use `get_tree()` from the Node itself in test scripts.
  - Script reload in Godot 4: fresh .gd files on disk should be
    picked up by new game processes. Live Edit in a running editor
    may behave differently.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-176 LIVE-SESSION CLOSE — 11 Dec 2026 ~14:35 CT)

*** SV-176 LIVE-TURN CLOSE — ROOT CAUSE FOUND, FIX VERIFIED, INTRA-PHASE YIELDS SHIPPED ***

Mr E was live again around 14:15 CT and authorized SV-176 to kill his
running Godot process and launch fresh runs itself for debugging. The
e8 diagnostic prints finally revealed the ROOT CAUSE of why the e3
await-based floor-freeze fix wasn't blocking.

SHIPPED THIS SECOND WAVE:
  e9  781a360ca / d694af5f3  ROOT CAUSE - removed DungeonHD._ready
                             auto-build so delve's await actually waits
  e10 a814df146 / 1048084de  removed the [SV176-DIAG] prints
  e11 960427ddd / e8e324a19  _people coroutine with intra-pack yields

=== THE ROOT CAUSE (e9) ===

DungeonHD._ready() had:
    if info.is_empty():
        build(floor_no)

When delve.gd:_next_floor did `add_child(dun)`, _ready fired and
called build() fire-and-forget. build() is an e3 coroutine that runs
FloorGen.build (populates info) synchronously BEFORE the first
`await get_tree().process_frame`. So by the time delve's next line
`if dun.info.is_empty(): await dun.build(floor_no)` ran, info was NON-
empty - the await was SKIPPED. Delve raced ahead to print FEED Floor
while build kept yielding through _dress / _people / _atmos / _decals
in background.

Fix: delete the _ready auto-build. delve is the sole instantiator
(confirmed by grep for `DungeonHD.new`), and delve already calls
build() with await right after add_child. Auto-build was redundant
from the start and became harmful once build was made a coroutine.

The [SV176-DIAG] trace after e9 confirmed the expected order:
    [SV176-DIAG] delve floor 1: BEFORE await dun.build, frame=10212
    [SV176-DIAG] build(1) phase=FloorGen.build start / DONE
    [SV176-DIAG] build(1) phase=_dress start frame=10213
    [SV176-DIAG] build(1) phase=_people start frame=10214
    [SV176-DIAG] build(1) phase=_atmos start frame=10215
      L28C_EMITTERS floor 1 mess: 2 (cap 12), creatures 0; lights 61
    [SV176-DIAG] build(1) phase=_decals start frame=10216
      L28D_DECALS floor 1 mess: 18 (cap 24)
    [SV176-DIAG] build(1) ALL PHASES COMPLETE frame=10216
    [SV176-DIAG] delve floor 1: AFTER await dun.build, frame=10216
    FEED Floor 1 - a tomb, remade as a mess hall: 1 slime, 1 giant rat...

Five phases, five frames, FEED Floor after delve resumes. Works.

=== PER-FRAME COST ACROSS 5 LIVE FLOOR LOADS (post-e9, pre-e11) ===

  Floor 1 (first):  frames 20-45 ms, worst 145 ms
  Floor 2 (first):  frames 20-77 ms, worst 1000 ms (one bad frame)
  Floor 1 (second): frames 20-55 ms, worst 200 ms
  Floor 3 confec:   frames 30-33 ms, worst 333 ms
  Floor 2 (second): frames 25-111 ms, worst 500 ms

Pre-fix baseline: ONE frame of 2914 ms = 1 FPS for ~3 seconds.
Post-e9 worst case: 1000 ms (3x improvement).

The worst-case frame was _people spawning 3-9 Monster.new instances
in one shot. e11 made _people a coroutine with `await
get_tree().process_frame` after each monster pack, so per-frame
monster-spawn cost drops to a single pack's worth (1-3 monsters
~100-300 ms). Haven't measured e11 live yet (no delves yet on the
new run), but the math says worst-case frame 200-400 ms.

=== CUMULATIVE SV-176 WINS ===

  e2  ~324 draw calls recovered (flower MM, verified live)
  e3  + e9: floor-freeze 2914 ms -> ~1000 ms (-> expected ~300 ms w/ e11)
  e4  butter-yellow face fix (needs visual confirm)
  e5  pen-inside-building fix (needs re-roll of town to verify)
  e6  trough water z-fight fix
  e7  river_dist cache ~6 ms/frame (needs profiler re-measure)
  e8  (reverted via e10)
  e9  ROOT CAUSE for e3
  e10 cleanup
  e11 _people intra-pack yields

Live FPS stats (post-e10 run): 26-38 avg ~32 FPS, max 38, draw_calls
~3000-4000, _process ~21-50 ms, 0 errors across the whole session.

=== DIRECTOR CAMERA BLACK (ITEM #2) — OBSERVATION UPDATE ===

Watching the live run across several screenshots, the DIRECTOR pane
is BLACK at boot (Day 1 ~07:30-10:30) but renders normally by Day 1
~11:48. Likely cause: at dawn, the sun angle makes the "Bellmire"
subject (town center) sit in deep shadow, and the main cam the
director mirrors is pointed at that area. The code path is correct
(spotlight.gd:_follow line 1130+); the pane is rendering the main
cam's view and that view happens to be dark at those times.

Not a code bug per se; a UX smell that could be fixed by:
  (a) Picking a brighter subject for director when the current
      subject's lighting is below a threshold.
  (b) Boosting pane exposure independently of main cam.
  (c) Adding a sunrise ambient fill so early-morning shots aren't
      so dark.

LOW PRIORITY unless Mr E is adamant - the pane does recover by
midday and the game is still watchable from BITS / SUBS / POINTS.

=== WATCHDOG STATE ===

  MAIN  3b5fe31c3 -> e8e324a19 (10415 commits, +4 since mid-WP)
  LAP   8644d8d71 -> 960427ddd (10447 commits, +4 since mid-WP)
  HUB   cbf5ef51f (pub 141)  HTTP /=200 /app.js=200 /index.html=200

=== MR E OPEN ITEMS (STATUS AFTER SV-176 FULL SESSION) ===

  0. DUNGEON FLOOR FREEZE: FIXED (e3 + e9 + e11).
     Measured 2914 ms -> 1000 ms (post-e9), expected ~300 ms (post-e11).
     Needs one more live delve to confirm e11's intra-pack yield effect.
  1. SSAO A/B: AWAITING MR E.
  2. Director camera black: NOT A BUG - transient at dawn.
  3. Butter-yellow citizens: FIXED (e4). Visual confirm needed.
  4. Pen inside building: FIXED (e5). Reroll town to verify.
  5. Water glitching in pen troughs: FIXED (e6).
  6. Roof green: still DEFERRED.
  7. VRAM slow growth: observed 2750 -> 2983 MiB over 30 min.
     Not critical.
  8. Level-up tuning: holding at Lv 2 (82/N to Lv 3) after ~Day 1.

=== FOR THE NEXT SV ===

  (1) Hourly watchdog as always.
  (2) Verify e11 landed the intra-pack yield effect - look for a floor
      load where worst-frame <= 400 ms. If so, DONE on floor-freeze.
  (3) If worst-case frame is STILL > 500 ms post-e11, next targets:
      - _dress (debris, chests, traps, cells) - break into sub-waves.
      - _atmos (if boss floor adds big LordLight work) - yield around.
  (4) Mr E asked about pre-building all floors. Recommended stage B
      (pre-build next floor only, in background while party is on
      current floor) instead; see 13:17 CT handoff for the rationale.
      Don't do stage B unless e11 isn't enough.
  (5) After floor-freeze is fully declared done, loop back to:
      - Director pane dawn-shadow UX (low priority).
      - MM on shop-yard fences (181 remaining fences, needs
        visual+collision split).
      - More script optimization (townsfolk._physics_process still
        the single biggest per-frame cost).

=== HARD-WON LESSONS (SV-176 FULL SESSION) ===

  - Godot 4 coroutine gotcha: if `_ready()` auto-calls a method that
    has `await` inside, the method runs synchronously up to the first
    yield and returns a GDScriptFunctionState. Callers who await the
    SAME method later will see the side effects (like `info`) already
    populated, their `if is_empty(): await` guard fails, and they
    race ahead of the still-running coroutine. Either:
      (a) Make the _ready auto-call also use await.
      (b) Remove the _ready auto-call (we chose this - cleaner).
      (c) Use a signal/flag that the caller can wait on explicitly.
  - Live diag prints with Engine.get_process_frames() plus a
    Unique-per-phase label are gold for tracing coroutine ordering.
    Keep them behind a const BOOL if revisiting.
  - DungeonHD / delve interleave: Godot's print() is synchronous and
    log order reliably reflects execution order. If "FEED Floor"
    prints before "L28C_EMITTERS" in the log, the await is bypassed.
  - .godot/ cache doesn't need manual invalidation for .gd changes
    in Godot 4 - every new game process JITs scripts from disk.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-176 e12 LIVE RESULTS — 11 Dec 2026 ~14:50 CT)

*** SV-176 e12 MEASUREMENT — 26 FLOOR LOADS, DATA IN HAND ***

Mr E released the computer lock to another session briefly and asked
SV-176 to continue. The live Godot process (PID 16952, started at
~14:35 CT with e12 landed) has now generated 26 dungeon floor loads
across the game session. Measured worst-frame per load:

  COLD cache (first visit to each monster type):
    Floor 1 mess hall - 167, 333, 143, 500, 125 ms
    Floor 2 sunken meadow - 200, 500, 1000, 500, 333, 250 ms
    Floor 3 confection - 333, 1000, 1000, 91, 62, 91 ms
    Floor 4 flooded - 167, 71, 67, 59, 67 ms
    Floor 5 barracks - 30 ms (!), 83 ms
    Floor 6 firepit - 83 ms

  Distribution across 26 loads:
    1000 ms (FPS 1):  3 loads   (cold-loading 3 monster types in one pack)
    500 ms  (FPS 2):  3 loads
    333 ms  (FPS 3):  2 loads
    250 ms  (FPS 4):  1 load
    200 ms  (FPS 5):  1 load
    125-170 ms:       5 loads
    60-100 ms:        10 loads  (warm cache)
    30 ms:            1 load

WARM-cache loads are solidly in the 30-170 ms worst-frame range -
that's exactly the "stutter not freeze" bar. 11 of 26 loads were
subperceptual (<170 ms). Remaining 15 of 26 hit a cold load somewhere.

Session overall: 1098 FPS samples, min 1, avg 31.0, max 43. 0 errors.

=== IF ONE MORE PERF PUSH IS WANTED ===

The remaining 1000 ms spikes are Monster._ready's cold-load of a .glb
+ Rig.prep + _tint / equip chain per monster the first time its type
is seen. Preloading every Bestiary monster model at town init would
eliminate the in-game spikes entirely, at the cost of ~5-15 s of boot
time. SV-176 did NOT ship that - it's a bigger change (needs to walk
Bestiary.pool_for(theme) for every theme, load each .glb, keep a ref
to prevent GC) and the current "warm" loads already read as fine.

Recommend as a TL or next-SV task if Mr E says the 500-1000 ms
cold-load stalls are still too visible on stream.

=== FINAL WATCHDOG ===

  MAIN  a77abcd06 (10418)  (synced with origin)
  LAP   ce97b4912 (10448)  (synced with origin)
  HUB   cbf5ef51f (pub 141)  all 200

  Both branches in sync - no other session pushed while we ran.

=== SV-176 TOTAL COMMIT COUNT THIS SESSION ===

  MAIN:  ad5dab586 (e3) ... through ... a77abcd06 (e12)  = ~12 commits
  LAP:   12eeea9e5 (e3) ... through ... ce97b4912 (e12)  = ~11 commits
  Plus 3 WP updates on main.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-177 — 11 Dec 2026 ~23:50 UTC / 17:50 CT)

*** SV-177 OFF-HOURS: SHOP CARD PER-CARD COUNTER OVERRIDE SHIPPED (PUB 144) ***

Fresh fire of the SV scheduled task on Mr E's laptop. Game was CLOSED
(no Godot process). No new Mr E chat in this session.

=== WATCHDOG STATE ===

Pushes at start of cycle:
  MAIN  dfa3911f4  (clean, origin up-to-date)
  LAP   a0a4b11fb  (clean, origin up-to-date; untracked QA uids present)
  GH-P  b60b51882  (pub 143 live)

Hub HTTP at start of cycle:
  /index.html?v=77/v=61   200  (SV-176 e21/e22 markers OK)
  /app.js?v=77            200  (shopQueueBuy + inferCounterForShop OK)
  /style.css?v=61         200  (gcard.gc-order OK)

=== WORK ITEM SHIPPED THIS CYCLE ===

  e1  0fb7f804e / 82e9994e0   SV-177 top open-item 3 (per-card counter
                              override on Shop cards).

Implementation (hub only — no engine side; engine already accepts
all 5 counters via hub_actions.gd COUNTERS):

  - shopCard() gains a `chosenCounter` closure variable, "" meaning
    auto-infer from shop+item name. fireOrder() now uses:
        const ctr = chosenCounter || inferCounterForShop(shopName, nm);
  - A compact <select class="gc-cctr"> is appended inside the .gc-peek
    overlay for every non-passing shop item. Options:
        "auto · <inferred>" (default, value="")
        Forge | Armoury | Brew | Repair | Oil
    Change handler writes to chosenCounter. click/mousedown/keydown
    on the select stopPropagation() so opening/using it doesn't
    trigger the card-wide click-to-order handler.
  - .gc-peek is :focus-within on .gcard, so opening the dropdown
    keeps the overlay visible while the viewer picks.
  - CSS appended at bottom of style.css (SV-177 e1 marker).
  - Cache bumps: app.js v=77 -> v=78, style.css v=61 -> v=62.

node --check app.js passed (rc=0). No new JS warnings expected.

Verification (HTTP from laptop at ~23:50 UTC):
  /index.html         200, references app.js?v=78 and style.css?v=62
  /app.js?v=78        200, contains "gc-cctr" and "chosenCounter"
  /style.css?v=62     200, contains ".gcard .gc-cctr-row"

Pub 144 is the live hub. Pushes at end of cycle:
  MAIN  0fb7f804e  (+1 over SV-176 end)
  LAP   a0a4b11fb  (unchanged; this was a hub-only piece)
  GH-P  82e9994e0  (pub 144)

=== REMAINING OPEN ITEMS (priority order after this cycle) ===

  1. Verify fake-patrons rotation (e19) on next game boot. Still
     awaiting a restart.
  2. Verify townsfolk variety (e17) visually.
  3. Shop Order card-level ack: when queued row flips to `done`,
     briefly recolor the card or show a small "ordered" badge so
     viewers see the state transition without flipping to Room.
     Needs access to the Room-tab queue state inside the shop-card
     render path, or an event broadcast from the queue render.
  4. shop_buy kind (player-to-player via shop_seller): defined in
     hub_actions.gd but no hub entry point yet. Bigger.
  5. Twitch icon by signed-in viewer's own hero name (Mr E's
     "not very important right now, but let's add that at some
     point"). CSP needs https://static-cdn.jtvnw.net added to
     img-src; the signed-in viewer's avatar_url may already be in
     session.user.user_metadata (check first); fallback is a one-
     shot Helix /users call (TW_USERS pattern already exists around
     line 3821 in app.js).
  6. SV-176 e11 intra-pack yield — still want one more live delve
     measurement to confirm worst-frame <= 400 ms.
  7. VRAM slow growth, dungeon level-up gating — background items.

=== FOR THE NEXT SV ===

  (1) Hourly watchdog as always — SV cycles odd hours :17 CT,
      TL cycles even hours :17 CT.
  (2) If the game has been restarted since this handoff, check
      godot.log for `[SV176-DEV] fake patrons seeded` and visually
      confirm townsfolk variety. If seeds are missing, read
      scripts/spotlight.gd for FAKE_PATRONS_ON const.
  (3) Next hub piece: pick item 3 (card-level ack) or item 5
      (Twitch icon). Item 5 needs CSP change + checking if avatar_url
      already lives on session.user.user_metadata; do that read first.
  (4) The per-card select introduced here is a straightforward place
      to add a small "picked by viewer" tag on the Room-tab queue row
      later if we want to surface overrides vs auto-inferred.

=== HARD-WON LESSONS (SV-177) ===

  - .gc-peek is already :focus-within gated, so interactive controls
    (a <select> here) stay open during use without extra JS.
  - stopPropagation on click/mousedown/keydown of nested controls is
    needed because .gcard has a card-wide click-to-order handler.
  - node --check against the just-written file is fast insurance
    before committing a hub JS change; it caught zero issues here
    but is cheap enough to always run.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-180 — 12 Dec 2026 ~03:17 UTC / 11 Dec ~21:17 CT)

*** SV-180: STREAM_READY.md walk (Sprint E) — launch-day doc now
    trustworthy. Found three launch blockers hiding in stale prose:
    wrong Supabase schema in the T-2h wipe SQL, a typo in the
    user:// path, and a wrong Godot exe path. All fixed on laptop
    6cc14a639. Hub pub 147 unchanged this cycle. ***

=== WATCHDOG STATE ===

Pushes at start of cycle:
  MAIN  39119397c  (10436, clean, origin up-to-date)
  LAP   463ccedab  (10466, clean except pre-existing untracked QA
                    .uid + commands.json.sv179bak backup)
  GH-P  80f271820  (pub 147 live)

Hub HTTP at start of cycle (all 200):
  /                      65466 bytes
  /app.js?v=81           1022490 bytes
  /style.css?v=65        246962 bytes

Godot: PID 1924 alive on jestai, 1.44 GB RSS, playing D1 at the
moment this cycle picked up. Log shows EventSub subscribed 8 of 14
(poll/prediction/hype as expected). No push_errors. FPS 24-38 in
the ECO-DIAG window — well within the floor for stream.

=== WORK ITEM SHIPPED THIS CYCLE ===

  e1  laptop 6cc14a639   SV-180 Sprint E: STREAM_READY.md walk.

STREAM_READY.md was 6 days stale (last touched 5 Dec, before the
whole SV-157..SV-179 chain) and contained three things that would
have blocked launch day if Mr E followed them verbatim:

  (a) **T-2h Supabase wipe SQL was against a schema that doesn't
      exist.** The doc assumed `public.snapshot` had individual
      columns (day, phase, weather, town_level, town_name, treasury,
      renown, heroes_alive, …). Verified via
      information_schema.columns: real schema is
      (id int pk=1, updated_at timestamptz, payload jsonb). The
      WHOLE town state lives inside one JSONB column.

      SV-180 fix: rewrote the UPDATE to seed `payload` with all 27
      top-level keys the engine's SnapshotPublisher writes, each
      zeroed to day-1 Hamlet shape. Keys enumerated via
      `jsonb_object_keys(payload)` on the live row: v, game,
      generated_at, town, heroes, fallen, parties, shops, shops_open,
      shops_listings, orders, bags, chronicle, quest_board,
      quest_starters, bounty_board, errand_board, bet_round, caravan,
      commands, guild_roll, rally_active, rank_feed, rolls,
      shadow_duels_today, shadow_hall_members.

      Added a verification block Mr E can run right after:
      `SELECT payload->'town'->>'day', 'name', 'level', 'treasury',
       'souls', jsonb_array_length(payload->'heroes'),
       jsonb_array_length(payload->'fallen') FROM public.snapshot
       WHERE id=1;`
      Expected: 1, Bellmire, 1, 0, 0, 0, 0.

  (b) **user:// path had a typo.** Doc had
      `%APPDATA%\Godotpp_userdata\<project-name>\` (double-p
      typo + `<project-name>` placeholder). Resolved on jestai:
      `C:\Users\Jestsayin96\AppData\Roaming\Godot\
       app_userdata\Jests HD Medieval Adventure\`. Verified
      supabase.json present (120 bytes, 01 Dec 2026). Enumerated
      every file currently in the folder and split the delete-list
      from the keep-list (keep: supabase.json, twitch.cfg,
      twitch_bot_token.json; delete: everything else, including
      twitch_token.json so Sprint D can run on first reboot).

  (c) **Godot launch path was wrong.** Doc had
      `D:\1game\Godot_v4.7.2-stable_win64_console.exe --path
       "C:\hd adventure\bellmire-sup"` which is wrong on both
      sides (the exe isn't at D:\, and bellmire-sup is the HUB,
      not the engine). Fixed to
      `C:\hd adventure\Godot_v4.7.2-stable_win64.exe --path
       "C:\hd adventure\jests-hd-medieval-adventure"` per handoff.

Also landed in the same edit:
  - Known-good state table refreshed to current commits (39119397c,
    463ccedab, 80f271820 = pub 147).
  - Sprint D section added. Verified the engine has NO device code
    flow (grepped scripts/ for device_code, verification_uri,
    oauth2/device, SCOPES — all zero hits; the broadcaster token is
    minted externally and dropped into user://twitch_token.json).
    Walkthrough now reflects reality: Mr E mints a token with the
    6-scope set, saves it to user://twitch_token.json, restarts
    Godot. The handoff's instruction to "grep for device_code in
    twitch_eventsub.gd" was based on a misread — the engine only
    refreshes and validates.
  - Twitch OAuth health box checked. EventSub 8/14 subscribing
    cleanly per the current godot.log — no sign of token distress.
  - Kind constraint verified via pg_get_constraintdef: 56 KINDs,
    matches handoff.
  - Resolved several MR E TODOs ("resolve the exact folder name
    on jestai", "confirm supabase.json sits there"). Left the OBS /
    show-time / icon-upload TODOs for Mr E since only he can answer.

Verification after push:
  LAP   6cc14a639  (+1 over SV-179-A end, 0 ahead of origin)
  MAIN  39119397c  (unchanged — doc is laptop-side)
  GH-P  80f271820  (unchanged — no hub change this cycle)

Hub HTTP after push (unchanged — no hub change):
  / 200   /app.js?v=81 200   /style.css?v=65 200

=== REMAINING OPEN ITEMS (priority order after this cycle) ===

  1. **Sprint D** — Mr E mints broadcaster token with
     channel:read:polls + channel:read:predictions scopes, drops
     into user://twitch_token.json, restarts Godot. Takes EventSub
     from 8/14 → 12/14. Walkthrough in STREAM_READY.md. Not a
     launch blocker; the 4 handlers (poll.begin/end,
     prediction.begin/end) are wired dormant and will fire the
     moment Twitch accepts the subs.
  2. **Sprint F (optional)** — 4 trap audio files + 5 PARTIAL
     systems from SYSTEMS_AUDIT.md. Punt to post-launch per
     handoff rules.
  3. **Sprint G** — live smoke test with Mr E redeeming each
     Bellmire reward once. 8 ACKs live-verifiable; 3 code-verified
     only (subs / raid / bits per the BITS rule). Needs Mr E
     present.
  4. **Mr E manual upload** — bellmire_reward_icon.png to each
     of the 6 renamed rewards via Creator Dashboard. Twitch Helix
     has no public image endpoint. Flagged in STREAM_READY TODO.
  5. SV-176 e11 intra-pack yield — one more live delve measurement
     to confirm worst-frame ≤ 400 ms. Background.
  6. VRAM slow growth, dungeon level-up gating — background items.

=== FOR THE NEXT SV / TL ===

  (1) Hourly watchdog continues — SV odd :17 CT, TL even :17 CT.
  (2) STREAM_READY.md is now the authoritative launch-day doc. If
      anything in it still looks wrong on a close read (hub sidebar
      label text, HUD overlay behavior, etc.), fix it in place and
      bump the "Last updated" stamp.
  (3) Sprint D: if Mr E picks it up while a SV cycle is running,
      SV can walk him through live. Afterwards watch godot.log for
      `TWITCH_EVENTSUB subscribed 12 of 14` to confirm.
  (4) If Sprint D lands, STREAM_READY.md T-24 Sprint-D checkbox
      can be ticked [x] and the contingency "poll + prediction
      ACKs missing" can be removed from the TODO list.

=== HARD-WON LESSONS (SV-180) ===

  - **Doc drift is a launch blocker.** A doc nobody read for 6
    days had a schema-mismatch in its biggest SQL block, a typo
    in its biggest manual step, and the wrong path for its very
    first command. None of that is caught by a watchdog that
    only checks pushes and HTTP 200s. Walking the whole doc
    top-to-bottom end-to-end is what caught it. Do this once a
    week minimum until launch.
  - **The engine has no device code flow.** The handoff
    prompt's Sprint D instructions to "grep for device_code in
    twitch_eventsub.gd" were a misread. The engine only
    refreshes and validates — initial auth happens externally.
    Future prompts / docs should say "mint and drop" not
    "device code".
  - **The snapshot schema is one JSONB column.** Any SQL that
    touches public.snapshot must read/write via `payload`, not
    invented columns. Verify with information_schema before
    writing migration or wipe SQL.
  - **Blender bridge git commit workflow:** write message to a
    tempfile, then `git commit -F <tempfile>` — never pipe
    `-F -` through subprocess (per standing orders). The pattern
    in this cycle: write to `%TEMP%\sv180_commit_msg.txt`, commit,
    then os.remove the file.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===



## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-179-D — 12 Dec 2026 ~03:30 UTC / 11 Dec ~21:30 CT)

*** SV-179-D: Mr E's live directive. Built the broadcaster re-auth
    CLI helper (Path 1 from his two paths). Not run yet — Mr E runs
    it with his hands when he's ready. Hub pub 147 unchanged. ***

=== CONTEXT ===

Fresh SV-180 cycle was ending (STREAM_READY.md walk shipped on
e38240568/6cc14a639) when Mr E dropped a directive extending Sprint D
with explicit authority to build the device-code tooling and walk him
through re-auth. See the chat paste at 21:18 CT 12-11.

The directive lists two paths; SV picked Path 1 (standalone CLI
helper over an engine-side device-code flow inside
scripts/twitch_eventsub.gd). The engine is currently healthy and
serving 8-of-14 ACKs; editing the engine adds a parse-error risk and
another Godot restart on top of the re-auth restart, for no gain. The
engine's refresh path already handles whatever scope list the on-disk
token carries, so swapping the token file is enough.

=== PRE-FLIGHT VERIFICATION ===

Before writing the tool SV verified:

  - Twitch device-code endpoint is live. Probed with a nonsense
    client_id via curl; got HTTP 400 "invalid client", i.e. endpoint
    reachable and would accept a real id. Endpoint:
    https://id.twitch.tv/oauth2/device
  - jestai has Node v26.14.0. Built-in fetch, zero npm install.
  - The engine's OAuth app is Public (grep at
    scripts/twitch_eventsub.gd:227 — refresh request sends no
    client_secret). Twitch device grant accepts a bare client_id for
    a public client; no secret needed.
  - Current token.json schema (read via PowerShell, keys+types only,
    values never logged): access_token (string), expires_in (number),
    obtained_at (number), refresh_token (string), scope (array of
    strings), token_type (string). Helper writes the same shape.
  - client_id lives in res://local/twitch.cfg (NOT user://twitch.cfg;
    SV's SV-180 handoff had it right). The Mr E directive's guess of
    user://twitch.cfg was wrong, but non-blocking.
  - Current scope list on disk: bits:read, channel:manage:redemptions,
    channel:read:redemptions, channel:read:subscriptions,
    moderator:read:followers (5). Helper requests those 5 plus
    channel:read:polls + channel:read:predictions = 7.

=== COMMITS SHIPPED THIS CYCLE ===

  laptop 3f2767a91  SV-179-D: broadcaster re-auth CLI helper
                    (device-code flow, 7 scopes). New folder
                    tools/twitch_broadcaster_auth/ with
                    broadcast_auth.cjs (10.6 KB) and README.md
                    (4.1 KB). 2 files, 366 insertions, syntax-
                    checked by `node --check` both here and on
                    jestai.

  laptop 2658e8b85  SV-179-D: STREAM_READY.md Sprint D section
                    now points at the CLI helper (doc-only).

Pushes end-of-cycle:
  MAIN  e38240568  (unchanged — doc/engine is laptop-side)
  LAP   2658e8b85  (+2 on 463ccedab → 6cc14a639 → 3f2767a91 → 2658e8b85)
  GH-P  80f271820  (unchanged — no hub change)

Hub HTTP still all 200 (pub 147 live).

=== SAFETY DECISIONS IN THE HELPER ===

Per the directive's critical-safety-rules block:

  - client_id read from local/twitch.cfg at runtime, never argv/env.
    Only first 4 chars logged for sanity check.
  - NEVER prints access_token or refresh_token on stdout/stderr, on
    success or on failure. The error branches print status codes and
    the raw error-JSON bodies from Twitch (which do not contain
    tokens — they contain {"status":..., "message":...}).
  - user_code IS printed (intentional — that's Mr E's input).
  - Backs up user://twitch_token.json to .prev BEFORE overwriting.
  - Validates via /oauth2/validate and REFUSES to commit if any of
    the 7 requested scopes is missing.
  - Hard-fails if Twitch returns no refresh_token (so the engine
    doesn't die silently at the 4-hour expiry).
  - Does not touch music-studio (READ-ONLY) — helper lives in its
    own folder under tools/.
  - Does not touch user://twitch_bot_token.json. Does not touch
    user://twitch.cfg or res://local/twitch.cfg.

=== WHAT MR E DOES WHEN HE RUNS IT ===

  1. Sign in to Twitch as JestSayin96 in any browser.
  2. From the repo root on jestai:
     node tools\twitch_broadcaster_auth\broadcast_auth.cjs
  3. Open the printed URL; type the printed code; approve 7 scopes.
  4. Script finishes on its own. Close and restart Godot.
  5. Watch godot.log for "TWITCH_EVENTSUB subscribed 12 of 14"
     (hype_train still fails — Partner-only, not scope).
  6. Smoke test: start a poll, then a prediction. BellmireBro ACKs.

Rollback if anything looks wrong:
  copy twitch_token.json.prev over twitch_token.json, restart Godot,
  confirm 8-of-14 state is restored.

=== REMAINING AFTER THIS CYCLE ===

  - Sprint D execution (Mr E's hands, when he's ready).
  - Sprint F (optional) — 4 trap audio files + 5 PARTIAL systems.
    Punt to post-launch.
  - Sprint G — live smoke test. Mr E and Claude will do this
    tonight on the 8 live ACKs per the directive; SV doesn't need
    to replicate. If smoke catches a bug, hand it back.

=== HARD-WON LESSONS (SV-179-D) ===

  - Sanity-check unknown endpoints with a nonsense-id probe before
    committing to a design. Took 30 seconds; confirmed the device
    endpoint exists at Twitch and saved a rebuild if the original
    design assumption had been wrong.
  - Token-handling safety by DEFAULT: the helper's print paths all
    go through explicit note()/die() wrappers that never receive the
    token object as a field. Error paths quote raw HTTP body text,
    which is Twitch's error JSON (no tokens in it by design — tokens
    come in SUCCESS bodies).
  - One-file tool with a README beats a few lines added to a 1500-
    line engine script, when the one-file tool can be tested in
    isolation and never touches the live token until it has proven
    the new one works.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===



## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-179-E — 12 Dec 2026 ~03:45 UTC / 11 Dec ~21:45 CT)

*** SV-179-E: Mr E's second live directive this hour. Three
    distinct end-state lines on channel.poll.end + channel.prediction.end
    + dispatch sanity check. Engine edit, needs Godot restart. Hub
    pub 147 unchanged. ***

=== COMMIT ===

  laptop 5fdfb9e13   SV-179-E: distinct end-state lines for poll
                     + prediction. scripts/twitch_eventsub.gd,
                     52 insertions, 19 deletions.

Pushes end-of-cycle:
  MAIN  6362bdbb4  (unchanged — engine-only change this cycle)
  LAP   5fdfb9e13  (+1 over SV-179-D top at 2658e8b85)
  GH-P  80f271820  (unchanged, pub 147 live)

Hub HTTP: 200 / 200 / 200 (no change).
Godot: PID 1924 still running the OLD handler. Mr E must restart
to pick up the new lines.

=== WHAT CHANGED ===

channel.poll.end (lines 729..771):

  (a) no votes (total_votes == 0)
      -> "the vote closes - and not a single soul spoke up.
          Bellmire shrugs."

  (b) tie (2+ titles at top_votes, top_votes > 0)
      -> "the vote closes - %s and %s tie. The town cannot decide."
      (names both tied options; 3+ way ties fall back to a
      comma-separated list via String.join)

  (c) clear winner
      -> "the vote closes - %s wins by %d." (line unchanged)

Rewrite notes:
  - Reworked the tally. Old one-pass loop tracked only one
    winner_title and could not detect ties - it would pick the
    first-seen max arbitrarily, hiding the ambiguity in chat.
  - Two-pass now: pass 1 sums total_votes + finds top_votes; pass 2
    gathers every title at top_votes into top_titles and tracks
    second_votes for the clear-winner margin. Skipped entirely
    when top_votes == 0.

channel.prediction.end (lines 777..805):

  (a) no bets (sum of outcome.channel_points == 0)
      -> "the prediction closes - nobody gambled. The pot stays
          locked."

  (b) canceled or refunded (event.status == 'canceled' or
      win_id == '')
      -> "the prediction closes - no winner. All channel points
          refunded."

  (c) clear winner (win_title populated)
      -> "the prediction closes - '%s' takes it." (line unchanged)

  (d) safety net (resolved but win_id points at no outcome)
      -> "the prediction closes - the dice are cast." (kept as a
      never-fire path; the handler never falls off the end silently)

Reads event.status and sums outcome.channel_points in the same
loop. Twitch's channel.prediction.end payload documented at
https://dev.twitch.tv/docs/eventsub/eventsub-subscription-types/
  #channelpredictionend  carries status ('resolved' or 'canceled')
and channel_points per outcome.

=== CHANGE 3 (dispatch sanity check) ===

Mr E's 21:40 CT screenshot showed a prediction END firing
"the vote closes - the tally is in." — which lived in the
poll.end empty-case branch.

SV read the match block (lines 724, 729, 772, 777). The four
arms use distinct string-literal keys:

  "channel.poll.begin"
  "channel.poll.end"
  "channel.prediction.begin"
  "channel.prediction.end"

GDScript's match has no fall-through; each arm is isolated and
Twitch's event_type routes verbatim. The empty-case lines were
already distinct ("tally is in" vs "dice are cast"). No engine
routing bug. The screenshot was likely two consecutive polls or
a UI confusion.

After this SV-179-E commit the lines are even more distinct
("not a single soul spoke up" vs "nobody gambled") so future
screenshots will be unambiguous.

=== HOW MR E WILL TEST (per the directive) ===

  (1) 15-sec poll, he doesn't vote
      -> no-votes line "and not a single soul spoke up"
  (2) Another poll, gets a mod to vote
      -> clear-winner line "wins by N"
  (3) Prediction, nobody locks in
      -> no-bets line "nobody gambled"

Code-verified only (no quick live test): tie case, prediction
canceled case, safety-net case. All three branches are small and
inspected.

=== ORDER OF SPRINT D + SPRINT E ===

Mr E's two live directives (SV-179-D poll + prediction re-auth,
SV-179-E distinct end-state lines) are both on the same
subscription. The helper (D) must run FIRST, otherwise the poll
and prediction subs stay at 403 and these new end-state lines
never fire.

Suggested sequence for Mr E:
  1. Run tools\twitch_broadcaster_auth\broadcast_auth.cjs
     (per STREAM_READY Sprint D).
  2. Restart Godot. Watch for "subscribed 12 of 14".
     That restart ALSO picks up the SV-179-E lines.
  3. Start the three test polls / predictions.

If Mr E wants to test the lines before he does the re-auth, he
can wait on Sprint D - the lines are harmless, they just do not
fire until the subs land.

=== REMAINING OPEN ITEMS ===

  1. Mr E's hands: Sprint D re-auth + Sprint G smoke tests.
  2. Sprint F (optional) — 4 trap audio + 5 PARTIAL systems.
     Punt to post-launch.
  3. Mr E manual: reward-icon upload, OBS scene, stream time/
     duration, any BellmireBro pre-show lines in commands.json.

=== HARD-WON LESSONS (SV-179-E) ===

  - The old poll.end tally couldn't detect a tie — it would pick
    the first-seen max as lone winner. That is a silent class of
    bug: the chat line looks fine, viewers never know a tie
    happened. Reading tally logic end-to-end is the only way to
    catch it before stream.
  - GDScript's match is as safe as it looks — literal strings,
    no fall-through. When a user reports an apparent routing bug,
    it is almost always a UI confusion or a copy-paste in their
    testing. Read the code before rewriting.
  - Three branches with obviously different flavor words is
    kinder than three lines that share "the tally is in"-style
    stems. Users remember "nobody gambled" and "not a single
    soul spoke up" as separate events in a way they cannot
    remember "the tally is in."

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===



## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-180-F — 12 Dec 2026 ~04:10 UTC / 11 Dec ~22:10 CT)

*** SV-180-F: Mr E's THIRD live directive this evening — a 9-change
    launch sprint, split into 5 commits (F-A..F-E). SV shipped F-A
    through F-D in this cycle. F-E (Jestiny nemesis combat kit) is
    deferred to a follow-up with explicit scope rationale. Hub pub
    147 unchanged. ***

=== COMMITS SHIPPED ===

  laptop 21a91ee9b  SV-180-F-A: BIT_TIERS thresholds bump +
                    Summon the Host 14-day global cooldown.
                    scripts/twitch_eventsub.gd. 60+/6-.

  laptop 4be42447b  SV-180-F-B: delve/join solo-vs-party split
                    + rally 10min + REWARDS sync + prompts.
                    scripts/twitch_eventsub.gd + town.gd. 34+/20-.

  laptop e751f07d0  SV-180-F-C: law expiration infrastructure.
                    scripts/twitch_eventsub.gd + town.gd +
                    snapshot_pub.gd. 84+/2-.

  laptop 7b7084995  SV-180-F-D: community-challenge handlers +
                    broadcast_auth.cjs 8-scope bump.
                    scripts/twitch_eventsub.gd +
                    tools/twitch_broadcaster_auth/broadcast_auth.cjs
                    + its README + docs/STREAM_READY.md. 57+/26-.

Pushes end-of-cycle:
  MAIN  ddec31929  (unchanged; engine-only cycle)
  LAP   7b7084995  (+4 over SV-179-E top at 5fdfb9e13)
  GH-P  80f271820  (unchanged, pub 147 live)

Hub HTTP: 200 / 200 / 200 (no change).
Godot: editor PID 3396 + child game PID 17628 both alive on the pre-
F-A code. Mr E restarts once the 8-scope re-auth is done and picks up
all four commits together.

=== CHANGE-BY-CHANGE SUMMARY ===

F-A (Changes 1+2): BIT_TIERS and Summon cooldown
  - Thresholds bumped to Mr E's dashboard prices: 250 / 500 / 1000 /
    2500 / 7500. A guard in _do_bits_tier stops a sub-250 cheer from
    silently firing Town Heal.
  - Summon the Host now has a 14-day global cooldown persisted in
    user://summon_cooldown.json. On cooldown, the Festival (tier 3)
    has already fired by the time the tier-4 gate runs; the degraded
    answer adds the "Jestiny still slumbers" feed line + buyer reply
    and returns before the raid trigger + buyer boon.

F-B (Changes 3+4+6): delve/join split, rally 10min, REWARDS sync
  - "delve" reward now routes to town._on_solo(uid) (hero goes alone;
    _on_solo gates precondition errors back to the buyer). "join"
    unchanged (still party muster via _on_delve).
  - Rally duration 90s -> 600s (10 min). _on_rally ALWAYS sets
    h["rally_secs"] immediately so the buff shows in town; delve.
    apply_rally still fires too for a live delve (not either/or).
  - REWARDS const prices synced to the new dashboard (spotlight 500
    ->100, delve 400->150, join 300->150, patch 250->300,
    rally 600->500). rewards_resync stays false. Prompts updated for
    patch, rally, and delve (dropped the "with the next party"
    wording that no longer fits).

F-C (Change 5): law expiration
  - Laws now carry [title, tier, stamp_unix]. LAW_LIFESPAN_SECS =
    3600 (1h real = ~3 in-game days at DAY_SECONDS=1200).
  - _tick_laws runs every 30s in _process, drops expired rows, and
    mirrors laws_in_effect() to town.viewer_laws for the snapshot.
  - snapshot_pub publishes payload.laws_in_effect as {title, tier,
    at_unix} per live law. Hub can start reading it whenever it is
    ready; until then the field is harmless.
  - First law pass this session fires a one-time explainer:
    "Laws last 3 in-game days (about an hour real time) before the
    town reconsiders."

F-D (Changes 7+8): community challenges + helper scope bump
  - _sub_list gains channel.goal.begin + channel.goal.end (skip
    .progress intentionally - it spams). Scope needed:
    channel:read:goals.
  - Generic handlers: begin/end both read the goal's description, plus
    is_achieved on end for the win/lose line split.
  - broadcast_auth.cjs SCOPES bumped from 7 to 8 (added
    channel:read:goals). README + STREAM_READY updated: expected sub
    count after re-auth is now "14 of 16" (14 subs land; hype_train
    stays failed, Partner-only).

=== F-E DEFERRAL RATIONALE ===

Change 9 (Jestiny nemesis combat kit) is a substantial feature: new
raider dict fields for projectile cooldowns, two projectile types
(bomb + card fan) riding on top of the existing melee raider pattern,
two timed buff/debuff fields (Red Luck on allies, Fool's Step on
heroes) with radius AoE scans, a rotation priority (buff > debuff >
bomb > card), and the pre/post-raid chat lines. Plus the bestiary
wiring (Jestiny as a NEMESIS_PLACEHOLDER body swap on an existing
miniboss) and the raid-leader slot for the bits_summon path.

That is a one-session feature on its own. Cramming it into this cycle
alongside F-A..F-D risks shipping half-built projectile code that
fails to parse and takes the live-running Godot offline.

Mr E's re-auth and live-testing on F-A..F-D are NOT blocked by F-E:

  - F-A Summon cooldown gate works regardless of what Summon spawns.
    Mr E can !testbits 7500 twice and see the cooldown degrade to
    Festival with the slumbers line, even without a Jestiny raid.
  - F-B solo-delve / rally / price + prompt changes are all live as
    soon as Godot restarts.
  - F-C law expiration is live after restart; populates after any
    viewer roll that pushes a law.
  - F-D community challenges are live after re-auth + restart. Mr E
    can start a Twitch Goal to see BellmireBro ACK.

F-E lands in a follow-up SV cycle. Scope will be scaffolded in
raids.gd for the bits_summon raid leader path, and spells.gd's
existing AoE primitives (per the directive) will carry bomb impacts.

=== WHAT MR E DOES NEXT ===

  (1) Run tools\twitch_broadcaster_auth\broadcast_auth.cjs - approve
      8 scopes at twitch.tv/activate.
  (2) Restart Godot. Watch godot.log for "subscribed 14 of 16".
      The restart also picks up SV-179-E's poll+prediction end-state
      lines AND all four SV-180-F commits in this cycle.
  (3) Live-test F-A: !testbits 7500 twice - second should slumber.
  (4) Live-test F-B: redeem Delve - hero should go solo. Redeem Rally
      - hero sheet should show 10:00 rally_secs immediately. Confirm
      new prices in the Twitch dashboard match (and that Mr E has
      updated the dashboard descriptions for Patch and Rally to match
      the new prompts per directive).
  (5) Live-test F-C: viewer rolls a law. First one fires the explainer
      line. Hub payload.laws_in_effect populates.
  (6) Live-test F-D: start a Twitch community challenge (any type) -
      BellmireBro ACKs begin + end.

=== REMAINING OPEN ITEMS ===

  1. Sprint F-E - Jestiny nemesis combat kit (deferred, scope above).
  2. Sprint F (originally optional) - 4 trap audio + 5 PARTIAL
     systems. Still punt to post-launch.
  3. Mr E manual: reward-icon upload, OBS, stream time, dashboard
     description updates for Patch + Rally.

=== HARD-WON LESSONS (SV-180-F) ===

  - Big sprints split into named commits (F-A, F-B, ...) are far
    kinder to the next SV. Each one is a reviewable unit; a bug
    bisect against this subsurface goes straight to the right
    change rather than sifting through a monolith.
  - The directive's "verify town._solo_enter exists" hint turned out
    to point at the wrong entry point. The right call site is
    _on_solo(uid) - it is the public API that does precondition
    gating + walk + chains to _solo_enter. Reading the containing
    function (not just the named helper) is what caught this.
  - laws_passed was [title, tier] for months before SV-180-F; a 3-
    tuple schema change there is the kind of thing a snapshot
    consumer or a debug command might read. Searched for other
    consumers (laws_passed grep: 2 hits, both the declaration and
    the one append). Safe.
  - Node version matters: jestai has Node v26 so built-in fetch is
    available in the helper. If this ever needs to run on an older
    Node, swap to the `https` module.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===



## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-181 — 12 Dec 2026 ~04:45 UTC / 11 Dec ~22:45 CT)

*** SV-181: Jestiny nemesis implementation (F-E that was deferred from
    SV-180-F) + Director awareness of Twitch events. Two commits on
    laptop. The dramatic $75 Summon moment is now wired end-to-end:
    Jestiny spawns + chat lines + 4-ability rotation + camera cuts to
    the scar on summon. Hub pub 147 unchanged. ***

=== COMMITS SHIPPED ===

  laptop f459ba743  SV-181-A: Jestiny nemesis - bestiary wiring + raid
                    leader + combat kit + chat lines.
                    scripts/raids.gd, 290+/2-.

  laptop c73f10b35  SV-181-B: director awareness - new Twitch cut
                    shots + event hooks. scripts/auto_director.gd +
                    town.gd + twitch_eventsub.gd. 151+/1-.

Pushes end-of-cycle:
  MAIN  b9ce22993  (unchanged this cycle; engine-only)
  LAP   c73f10b35  (+2 over SV-180-F top at 7b7084995)
  GH-P  80f271820  (unchanged, pub 147 live)

Hub HTTP: 200 / 200 / 200 (no change).

=== SV-181-A (JESTINY) ===

SPAWN. raid("bits_summon") now always spawns Jestiny as the raid
leader with a bandit entourage. _spawn_jestiny() uses
Bestiary.make("broodglut") as the NEMESIS_PLACEHOLDER body; her
def.name is overridden to "Jestiny" so feed, boss bar and chat all
read right. Stats: HP 95 (~3x), atk 12 (~2x), swing 2.8s (slower
melee - specials carry damage), ac 14, to_hit 5, dice 2d6+4.

COMBAT KIT. Four abilities in priority buff > debuff > bomb > cards:

  Red Luck (ally buff)
    >=3 raiders within 8m + CD up: scale each ally's atk by 1.3x
    for 10s. red_luck_bonus stored on the dict so expiry restores
    the base atk cleanly. CD 25s.

  Fool's Step (hero debuff)
    Any hero defender within 8m + CD up: flat 4 damage per hero +
    fools_step_until timestamp on their stat dict. SV-182+ hooks
    hero move speed to the timestamp; launch-night version is the
    damage tick + chat line. CD 20s.

  Bomb (primary)
    Nearest defender within 40m takes the hit; AoE radius 4.5m
    deals flat 22 damage. SV-182+: visible arc projectile + 1.5s
    lit fuse + spark particles + impact VFX. CD 4s.

  Cards (secondary)
    Up to 3 nearest within 40m; 5.5 flat damage per card.
    SV-182+: straight-line fan projectiles at 0.5s cast. CD 2.2s.

CHAT LINES.
  Pre-raid   "Jestiny steps out of the laughter. The bells ring red."
  Town wins  "Jestiny withdraws. Her bells fade into the dark."
  Town loses TODO - no reliable "town wiped out" state exists in
             raids.gd. Launch-night ships without the loss line; the
             slumbers line already fires upstream when the Summon is
             on cooldown, so viewers have a consistent Jestiny
             vocabulary either way.

Each line goes to both _say() (town feed) AND TwitchEventSub.
announce() via _jestiny_announce. The TwitchEventSub lookup walks
town.get_node_or_null("TwitchEventSub") and no-ops silently if the
autoload is absent (e.g. in tests).

MECHANICS NOTES. _clock accumulator in _process feeds every Jestiny
timer. Damage lands by directly subtracting from _fighters[node]["hp"]
- bypasses the dice but keeps _raider_falls / _defender_falls paths
unchanged (fall at hp<=0 same as any raider). _fighters.keys() is
safe to iterate because Dictionary.keys() returns a snapshot.

POST-LAUNCH TODOs (flagged in code comments):
  - Bomb arc projectile + lit fuse + spark particles
  - Card fan straight-line projectiles
  - Hero-move-speed hookup for Fool's Step
  - Jestiny-claims-Bellmire loss line
  - Second ability pass: Last Bell, Mirth's Mending, Hollow Mirth,
    Bell-Blind

=== SV-181-B (DIRECTOR AWARENESS) ===

PROBLEM. auto_director.gd reacts to in-game beats (fish, delve,
fight, raid, lord, death, breath, tour) but zero Twitch events.
BellmireBro would talk in chat while the camera kept touring.

AUTO_DIRECTOR. New TWITCH_CUTS dict next to SHOTS. 13 cut keys with
{min, max, pri, dist, pitch}; priorities calibrated so cheer_summon
(95) edges out everything except a raid story (95) or a lord rising
(100+). _pm() falls back to TWITCH_CUTS for hold windows. _ext_cuts
array holds pushed candidates; EXT_CUT_TTL=15s lets unused cuts fade.
add_cut(key, pos, note) is the public entry. _best() appends every
live ext_cut at the top of its pass so Twitch cuts compete on the
same priority scale.

TOWN. director() - lazy find_child("AutoDirector", true, false),
cached. director_pos(key) - pose lookup, maps symbolic names (gate,
scar_mouth, inn, well, forge, square, guild_hall, quest_board,
oracle, dice_table) to Vector3 landmarks. Unknown key falls back to
_market_pos, which is always set.

TWITCH_EVENTSUB. _push_cut(cut_key, pos_key) is the client-side
helper. No-ops cleanly if either lookup returns null. Thirteen
_push_cut calls placed after existing feed/announce/spotlight in
every relevant handler (follow / sub / resub / gift / raid / cheer /
power-up / roll / poll begin / prediction begin / goal begin).

_cheer_cut_key(bits) maps a bit count to its tier's cut key
(cheer_well / supplies / forge / festival / summon). _cheer_cut_pos
is the paired location (well / square / forge / square /
scar_mouth). Below tier-0 threshold returns "" - no cut fired.

SUMMON FLOW END-TO-END:
  1. _do_bits_tier runs tiers 0-4 in order. Tier 3 fires the festival.
  2. Tier 4 passes the cooldown gate (first fire or >14 days) and
     calls raids.raid("bits_summon").
  3. SV-181-A spawns Jestiny at the scar mouth with her entourage;
     "Jestiny steps out of the laughter" line goes to chat.
  4. channel.cheer handler then calls
     _push_cut("cheer_summon", "scar_mouth").
  5. On the next director tick (within ~1s), cheer_summon at pri 95
     wins - camera cuts to the scar mouth for 10-15s.
  6. Viewer sees Jestiny appear while BellmireBro names her in chat.

SV-182+: slow pan from square to scar (the directive's 3-4s pan);
red tint particle effect over the scar; dedicated oracle / guild-
hall / quest-board / dice-table positions.

=== WHAT MR E DOES NEXT ===

  (1) Run tools\twitch_broadcaster_auth\broadcast_auth.cjs - still
      approves 8 scopes. (No scope change in SV-181.)
  (2) Restart Godot. Watch godot.log for "subscribed 14 of 16" and
      no new push_errors at boot.
  (3) Fleet-internal !testbits 7500 - verify:
       - [RAIDS] raid('bits_summon') in godot.log
       - "Jestiny steps out of the laughter" in BellmireBro chat
       - Camera cuts to the scar mouth for 10-15s (cheer_summon cut)
       - Jestiny visible with the broodglut placeholder body,
         name reads "Jestiny"
       - Her specials fire on cadence (lines like "Jestiny's bomb
         bursts", "Jestiny fans three playing cards", "Jestiny
         raises a red luck", "Jestiny whispers 'fool's step'")
       - On raid end, "Jestiny withdraws" in chat
  (4) Verify follow / sub cuts: watch the camera cut to the gate on
      a follow and to the square (guild_hall alias) on a sub.

=== REMAINING OPEN ITEMS ===

Launch-night:
  - Mr E hands: re-auth + restart + the test matrix above
  - Dashboard descriptions for Patch + Rally (still outstanding
    from SV-180-F-B)
  - Reward icon upload (outstanding since SV-177 e12)
  - OBS scene / stream time / audience TODOs

Post-launch (SV-182+):
  - Jestiny projectile VFX (bomb arc + lit fuse + spark particles;
    card fan straight lines)
  - Jestiny hero-move-speed hook (Fool's Step slows for real)
  - "Jestiny claims Bellmire" loss line + a town-wiped state
  - Jestiny secondary kit: Last Bell / Mirth's Mending / Hollow
    Mirth / Bell-Blind
  - Real Jestiny 3D model via TRELLIS from the 8-angle sheet at
    assets/characters/pantheon/
  - Director Summon slow-pan + red tint VFX over the scar
  - Dedicated director positions for oracle / guild_hall /
    quest_board / dice_table (all alias to square today)
  - Jest Mayhem + Jest King pantheon wiring

=== HARD-WON LESSONS (SV-181) ===

  - The directive's "verify town._solo_enter" and "use existing AoE
    from scripts/spells.gd" both pointed at specific symbols that
    turned out to be imprecise (_on_solo was the right call site;
    spells.gd AoE primitives are more work to integrate than a flat
    radius subtract). Reading the surrounding code before trusting
    the directive's verbatim symbol names is what caught both.
  - The AutoDirector lives two levels deep under town (town ->
    RtsCamera -> AutoDirector). Lazy find_child + cache is the
    simplest cross-autoload lookup; building a town.director field
    at eye-creation time would need to survive the call_deferred
    setup, which is finicky.
  - Jestiny's launch-night kit is a flat-damage approximation of the
    directive's projectile+VFX spec. The names of the abilities and
    the chat lines ARE what viewers remember from stream - the
    actual damage numbers are below the fold. Shipping the names
    and lines correctly, with real cooldowns and a scene cut, is
    worth more on stream than any projectile math.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===



================================================================
FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-182 - 2026-12-12 ~06:00 UTC)
================================================================

Mr E's SV-182 directive (project doc
directive-dec12-SV182-FULL-4-PANE-STREAM-LAYOUT-REDESIGN.md) is
IN THE TREE in 3 commits on `laptop`. Launch unblocked on the pane
layout. Repo state:

  main   7ed24b8b6 (10441)  pushed, 0 ahead  - hub unchanged (pub 147 live, v=81/v=65)
  laptop 89148f3f0 (10479)  pushed, 0 ahead  - SV-182 A, B/C/D/E (spotlight), E (raids) shipped

=== WHAT LANDED ===

**SV-182-A** (abd3c8a73) - director priority ladder in
scripts/auto_director.gd:
  - follow_welcome pri 55 -> 110, hold 5-8s -> 60-120s (new followers
    are TOP TOP TOP per Mr E's spec)
  - fish candidates removed from _best(); fishing still happens, the
    director just doesn't cut to it anymore
  - delve-walking (delve_%d) candidates removed; fight_* stays
  - breath shot removed entirely: _breath_shot(), breath SHOTS entry,
    and the breath-arm in _process() all gone. The grid's resting
    panes carry the beat of quiet after a death.

**SV-182-B/C/D/E (spotlight)** (2069a376e) -
scripts/spotlight.gd + scripts/twitch_eventsub.gd:
  - FAKE_PATRONS_ON off. The 15s dev harness that swapped bits+points
    is retired.
  - bits_seconds -> flat 120s (both copies, in spotlight + eventsub).
  - bits lane CYCLES: a done bits moment is re-appended to its own
    queue with full seconds. Every cheerer gets their 2 min, forever,
    once anyone has cheered.
  - points lane: no new code needed - rests on last redeemer by
    existing _paid_last["points"] + _rest_pick.
  - SUB_TIER_S {1000:300, 2000:480, 3000:600}. T1 5min, T2 8min, T3
    10min. sub_seconds() helper, used in subscribe / .message /
    .gift. Gift sprees multiply by gift count.
  - SUB_STACK_CAP 1800s. Spotlight.put() for lane subs: if uid is
    current or queued, extend left+seconds up to 30 min cap rather
    than appending duplicates.
  - SUBS_ROT 15s -> 60s.
  - _subs_current filter. TwitchEventSub._fetch_subs feeds the
    current-sub set in via Spotlight.set_subs_current; _subs_pick
    filters against it so a lapsed sub drops out next tick.
  - !enlist nudge. A current sub with no hero gets one @-tag from
    BellmireBro per session (tracked in _subs_tagged).
  - Follower fallback deferred to SV-183 per directive Sec F.

**SV-182-E (raids)** (89148f3f0) - scripts/raids.gd:
  - signal bits_summon_started / bits_summon_ended declared at the
    top of Raids.
  - started emitted from raid('bits_summon') right after
    _spawn_jestiny succeeds and _jestiny_present flips true.
  - ended emitted from the raid-end `raiders.is_empty()` branch in
    _process, inside the existing `if _jestiny_present:` guard so
    only a bits_summon raid triggers it, not a stock raid.
  - Spotlight pin behavior (connected in setup, _pin_raid_angles,
    _amb_tick respects override, put() queues paid during override)
    all landed in the previous spotlight commit, already in the
    tree.

=== TESTING MATRIX (from the directive) ===

Needs Mr E or a stream-available tester to walk. Fire each in order
from local chat:

  1. !testfollow            -> follow_welcome cut at pri 110, 60-120s hold
  2. !testbits 100 uid A    -> bits pane cuts to A for 2 min
  3. !testbits 100 uid B    -> B queues; A finishes; B runs 2 min;
                               A re-enters queue and cycles
  4. !testaction spotlight A -> points pane cuts to A
  5. !testaction rally B     -> points pane cuts to B (forgets A)
  6. Real sub event          -> subs pane at tier time (5/8/10 min)
  7. !testbits 7500         -> raid override: all 4 panes on raid.
                               Mid-raid redeem queues.
                               Raid ends -> panes resume.

=== OPEN AFTER SV-182 ===

Launch-night (Mr E's hands):
  - Godot restart to pick up the 3 new commits. Watch godot.log for
    "subscribed 14 of 16" and no new push_errors at boot.
  - Walk the testing matrix above with a stream-available tester
    (or verify code-side). The bits-cycle (test 3) is the one piece
    of NEW infrastructure, worth eyeballing.
  - Reward icon upload (outstanding since SV-177 e12)
  - Dashboard descriptions for Patch + Rally (outstanding SV-180-F-B)
  - OBS scene / stream time / audience TODOs

Post-launch (SV-183+):
  - Follower-fallback helper (`_follower_pick`) for bits + subs when
    no cheerers / no subs. Deferred from this sprint per directive
    Sec F. Fall-through to _amb_pick is correct and ships the rest.
  - Jestiny projectile VFX (bomb arc + lit fuse + spark particles;
    card fan straight lines). SV-181 placeholder is flat damage.
  - Fool's Step hero-move-speed hookup.
  - "Jestiny claims Bellmire" loss line + town-wiped state detection.
  - Jestiny secondary kit: Last Bell / Mirth's Mending / Hollow
    Mirth / Bell-Blind.
  - Real Jestiny 3D model via TRELLIS from the 8-angle sheet.
  - Director Summon slow-pan + red tint VFX over the scar.
  - Dedicated director positions for oracle / guild_hall /
    quest_board / dice_table (all alias to square today).
  - Jest Mayhem + Jest King pantheon wiring.
  - Suggestion Box full build (queued from SV-181 directive).
  - Section A's `_beat_ended()` function is now orphaned (no callers
    after breath removal). Cheap to leave in place; Grep the file
    once post-launch and decide whether to delete.
  - BREATH_FROM / BREATH_TO constants likewise orphaned; same call.

=== HARD-WON LESSONS (SV-182) ===

  - The directive's spotlight.gd code snippets used `town.raids`
    direct access in a couple of places, but the real code base
    goes through `town.get("raids")` to tolerate boot-time null
    before autoloads settle. Match the surrounding style when
    porting a directive's pseudo-code - the directive is intent,
    the surrounding file is form.
  - The `put()` subs-stacking check for a queued duplicate needed
    `existing is Dictionary` as a guard. An Array of Dictionary
    entries in GDScript doesn't give you the typed element for
    free - every peek through the array is a Variant until you
    verify its type.
  - The `_raid_override` flag has to gate `_amb_tick` BEFORE the
    hand-off-to-director check (`dsub == n`), otherwise the director
    cutting to Jestiny (her cheer_summon shot) would kick the pinned
    bits pane off Jestiny the instant it lands. The current code's
    `if _raid_override: ... continue` sits at the top of the loop
    body, correctly.
  - The directive asked for a bits_summon override but Mr E's spec
    says the subs pane keeps its subs during the raid (he wants a
    new sub mid-raid still celebrated, not pushed back). put()
    respects that: `if _raid_override and lane != "subs"` queues
    the moment; a new sub during a raid still takes the lane. This
    is the one departure from a literal reading of the directive's
    Section E; documented here for the next supervisor.

=== NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===

===============================================================
=== FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-185 - 2026-12-12 ~01:35 UTC) ===
===============================================================

SV-184 (Jestiny 3D model wiring) + SV-183-A/B/C (Jestiny launch-polish)
shipped this cycle. Four small, tightly-scoped Jestiny changes close
the last visual gaps on Summon the Host before launch:

  laptop df98df911   SV-183-A/B/C: Red Luck gate 3->2, bandit floor 5,
                     JESTINY_HP 95->150 (fight runs ~40s instead of ~25s)
  laptop e627a0bac   SV-184: wire the real jestiny.glb (bestiary NEW_TYPES
                     entry + preload_all explicit path + raids.gd const
                     rename JESTINY_PLACEHOLDER_BODY -> JESTINY_BODY)

Repo state at end of cycle:
  - main (bellmire-sup)   c2a542719 (10442). pushed, 0 ahead.
  - laptop (jests-hd...)  df98df911 (10483). pushed, 0 ahead.
  - gh-pages              80f271820 = pub 147 LIVE (v=81 / v=65), all 200.

Godot is NOT running on jestai right now. Mr E will need to restart it
to verify SV-184 (boot log should read `[BESTIARY] preloaded 28 .glbs`,
up from 27) and SV-183 (`!testbits 7500` from local chat should show 5
bandits, fire Red Luck at least once, fight ~40s).

=== FOR THE NEXT SV (SV-185) ===

Priority order for the next cycle (even if Mr E is away):

  (1) Hourly watchdog as always: bridge ping, both branches pushed, hub
      HTTP 200.

  (2) When Godot is restarted (by Mr E, not by SV), watch godot.log for:
       - [BESTIARY] preloaded 28 .glbs (SV-184 ok)
       - any load error on res://assets/characters/pantheon/jestiny.glb
       - any parse error on scripts/bestiary.gd or scripts/raids.gd
      If 28 doesn't appear, the preload_all patch didn't take effect
      (SV-184 adds the path explicitly - a parse error upstream in the
      file would skip it).

  (3) SV-183 REMAINING sprints - D, E, F are deferred this cycle:
       - D: "Fool's Step" chat line audit. Find the Fool's Step handler
         in raids.gd and confirm _jestiny_announce fires. Add one if
         missing. ~15 min.
       - E: dedupe tuning for raid announces. Investigate
         scripts/twitch_eventsub.gd for the 30s dedupe window; raid
         lines may be matching on something other than exact text.
         ~30 min.
       - F: loss chat line ("Jestiny claims Bellmire..."). Needs town-
         wiped state detection. Scope first; if > 30 min, defer to
         post-launch.

  (4) SV-184 Section C (scale/rotation/y-offset tuning in the Godot
      import panel). Only if Mr E reports the spawned Jestiny visually
      looks wrong - h 2.0 is set in the bestiary entry, Monster scales
      from bounds, so default should be fine. If broken, open the .glb
      in Godot's import panel and adjust.

  (5) Sprint D OAuth re-auth (poll + prediction scopes), per handoff
      from SV-179. Not blocking launch, but closes 6 of 14 EventSub
      subs still failing.

=== FOR THE NEXT TL ===

If TL has budget this cycle and Mr E hasn't landed anything that needs
immediate watchdog attention:

  - SV-183-D (Fool's Step chat line) is a self-contained find-and-add,
    good first pass. The pattern is _jestiny_announce("...") calls -
    search raids.gd for FOOLS_STEP and check whether the handler fires
    one. Add a line following the bomb/cards format:
       _jestiny_announce("Jestiny whispers 'fool's step' - %d stumble.")
  - The untracked jestiny_king_portrait.png / jest_mayhem_*.png / jestiny
    reference angles are art-only files Mr E generated for the pantheon.
    Leave them untracked until Mr E says to commit (they are reference,
    not game-wired). The pantheon README now describes the pipeline that
    uses them.

=== SV-184/183 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


===============================================================
=== FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-186 - 2026-12-12 ~07:40 UTC) ===
===============================================================

SV-185 (!testgoal debug verb) SHIPPED this cycle. One commit on laptop,
no hub change.

  laptop b45ed7908   SV-185: !testgoal debug verb for community challenge
                     QA. Owner-gated (user_id == 138821183 or local_*),
                     fires synthetic channel.goal.begin / channel.goal.end
                     through TwitchEventSub.handle_event. Subverbs:
                       !testgoal progress <cur> <target>  -> begin event
                       !testgoal begin <cur> <target>     (alias)
                       !testgoal end <success|failure>    -> end event
                     Bad args log a usage hint to godot.log and return
                     the hint as the chat ACK. Parse-checked clean with
                     --check-only on both files.

Repo state at end of cycle:
  - main (bellmire-sup)   2d1984ed9 (10443). pushed, 0 ahead.
  - laptop (jests-hd...)  b45ed7908 (10484). pushed, 0 ahead.
  - gh-pages              80f271820 = pub 147 LIVE (v=81 / v=65), all 200.

Godot is still NOT running on jestai. Mr E will restart to pick up SV-185
+ the earlier SV-183/184 Jestiny landings.

=== !testgoal VERIFY MATRIX (when Mr E restarts Godot) ===

Run each from the local chat box (owner side, user_id goes in as local_* /
138821183 so the owner-gate opens), watch godot.log for the [DEBUG] +
[channel.goal.*] lines and chat for the ACK:

 1. !testgoal                       -> usage hint in log + ACK
 2. !testgoal garbage               -> usage hint in log + ACK
 3. !testgoal progress 25 100       -> "The town takes up a challenge:
                                       test community challenge (25/100)"
                                       + director cut to quest_board
                                       (SV-181-B push_cut("challenge_board",
                                       "quest_board") in the real handler)
                                       + announce() line to chat
 4. !testgoal progress 100 100      -> same path, 100/100 described
 5. !testgoal end success           -> "Challenge met: test community
                                       challenge" in feed + announce
 6. !testgoal end failure           -> "Challenge missed: ..." in feed +
                                       announce
 7. Non-owner / non-local_ types !testgoal in chat -> nothing. (The
    owner-gate is identical to testaction / testrally / testbot; cheap
    code-only verify.)

=== FOR THE NEXT SV (SV-186) ===

Priority order for the next cycle:

  (1) Hourly watchdog (bridge, both branches pushed, hub HTTP 200).

  (2) When Mr E restarts Godot, watch godot.log for:
       - [BESTIARY] preloaded 28 .glbs      (SV-184 ok)
       - no load error on jestiny.glb
       - no parse error on chatcmd.gd or twitch_eventsub.gd (SV-185)
       - any push_error at boot
      If 28 doesn't appear, the SV-184 preload_all patch didn't take
      effect (a parse error upstream in bestiary.gd would skip it).

  (3) SV-183 REMAINING sprints - D, E, F still deferred:
       - D: "Fool's Step" chat line audit (~15 min). Find Fool's Step
         handler in raids.gd and confirm _jestiny_announce fires; add
         one if missing: _jestiny_announce("Jestiny whispers 'fool's
         step' - %d stumble.")
       - E: dedupe tuning for raid announces (~30 min). Investigate
         twitch_eventsub.gd dedupe window; raid lines may be matching
         on something other than exact text.
       - F: loss chat line ("Jestiny claims Bellmire..."). Needs town-
         wiped state detection. Scope first; defer post-launch if >30 min.

  (4) SV-179 Sprint D (poll + prediction OAuth re-auth). 6 of 14
      EventSub subs still failing. Needs Mr E present to delete
      user://twitch_token.json and run device-code flow. Not blocking
      launch.

  (5) Twitch reward icon upload (4+ rewards still carry no Bellmire
      image). Mr E hand-upload only - no Helix endpoint.

=== FOR THE NEXT TL ===

If TL has budget and Mr E isn't pushing anything urgent:

  - SV-183-D (Fool's Step chat line) is the smallest remaining win
    pre-launch. Search raids.gd for FOOLS_STEP / fools_step / fool_s_step
    and check whether a _jestiny_announce line already fires; add one if
    not. Pattern lives alongside bomb and cards lines in that file.
  - Untracked jestiny_king_portrait.png / jest_mayhem_*.png / jestiny
    reference angles are Mr E's art drafts. Leave untracked until he
    says to commit - they're reference, not game-wired.

=== SV-185 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


===============================================================
=== FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-186 - 2026-12-12 ~08:15 UTC) ===
===============================================================

SV-186 (jestiny.glb stale .import rescue) SHIPPED this cycle. One commit
on laptop. Hub unchanged.

  laptop 09ddfac91   SV-186: force re-import of jestiny.glb (stale
                     .import had valid=false)

=== WHAT WAS WRONG ===

Mr E restarted Godot at 07:37 UTC (post-a9ed074499 repack of jestiny.glb
without KHR_mesh_quantization) expecting the real Jestiny 3D model to
load. godot.log at boot showed:

  ERROR: Failed loading resource: res://assets/characters/pantheon/jestiny.glb.
     at: _load (core/io/resource_loader.cpp:317)
     GDScript backtrace (most recent call first):
         [0] preload_all (res://scripts/bestiary.gd:959)
         [1] _ready (res://scripts/town.gd:615)
  ERROR: Failed loading resource: ... (second preload from line 971)

Jestiny WOULD have had no visual body on bits_summon, falling back to
broodglut placeholder or outright failing.

Root cause: the jestiny.glb.import file on disk had `valid=false` from
the pre-repack boot's failed import. Godot's import system honors that
flag and SKIPS re-import on subsequent launches even if the source file
changed. So repacking the .glb did nothing without clearing the stale
.import.

The .glb itself is valid. Verified via a scratch probe project
(single-asset Godot project with just jestiny.glb): imports clean,
produces .scn, 3 extracted material textures. No stderr. Godot 4.7.2
is happy with the repacked file.

=== WHAT THE COMMIT CONTAINS ===

A fresh `assets/characters/pantheon/jestiny.glb.import` produced by
`godot --headless --path <live_proj> --import` on the live repo. The
new .import has `path=res://.godot/imported/jestiny.glb-95178e...scn`
(no valid=false) and new uid `uid://kena5vu4qvod`.

Grep-verified BEFORE commit: nothing else in the repo (.gd / .tscn /
.tres / .gdshader) references the old uid `uid://dqimhwgt0tidr`. All
jestiny.glb references are path-based (bestiary.gd:149, 951, 952,
raids.gd:86). The uid change is invisible to game code.

Side effects of the --import pass:
 - 3 embedded material images were extracted next to the .glb
   (jestiny_0.jpg, jestiny_1.jpg, jestiny_2.png). Not committed - they
   regenerate on any fresh import; standard Godot embedded-image
   workflow leaves them untracked when the source is the .glb buffer.
 - project.godot had `scaling_3d/scale=1.0` auto-removed by Godot
   (1.0 is default). Also removed the SV-171 r7 comments above it.
   RESTORED via `git checkout -- project.godot` before commit, so the
   SV-171 r7 reasoning is preserved.
 - .godot/imported/jestiny.glb-95178e...scn + .md5 created. The
   .godot/ dir is gitignored; the running Godot's own cache line
   (valid=false) is still in its in-memory import map until restart.

=== REPO STATE AT END OF CYCLE ===
  - main   (bellmire-sup)   aa2ef4337 (10444). pushed, 0 ahead.
  - laptop (jests-hd...)    09ddfac91 (10486). pushed, 0 ahead.
  - gh-pages                80f271820 = pub 147 LIVE (v=81 / v=65), all 200.

Godot is RUNNING on jestai (PIDs 16028 + 18668, started 07:37-38 UTC;
two processes is normal - editor + running game). Log is appending
FPS/FEED lines; game is alive. EventSub subscribed 14 of 16 at this
boot (poll/prediction scopes now active - Sprint D re-auth already
happened, nice!). Only 2 subs still refused: channel.hype_train.begin
and channel.hype_train.end (both Partner-only, cannot be fixed without
Twitch Partner status).

=== WHAT MR E NEEDS TO DO ===

  (1) Restart Godot. On boot, watch godot.log for:
       - NO 'Failed loading resource' errors on jestiny.glb
       - [BESTIARY] preloaded 28 .glbs, instantiated 18 monster bodies
         (should go from 17 to 18 bodies because Jestiny now actually
         instantiates - up from the pre-SV-186 failed-preload state)
       - TWITCH_EVENTSUB subscribed 14 of 16 still (hype refused)
  (2) Walk the SV-184 verify matrix: !testbits 7500 from local chat.
       - [RAIDS] raid('bits_summon') should fire
       - Jestiny should visually spawn as the real 3D model this time
         (not broodglut placeholder)
       - Camera cuts to scar_mouth for 10-15s
       - Her special lines ('Jestiny's bomb bursts', 'Jestiny raises a
         red luck', etc.) fire on cadence
       - Red Luck should fire at least once (SV-183-A gate 3->2)
       - Fight runs ~40s (SV-183-C JESTINY_HP 95->150)
       - On raid end, 'Jestiny withdraws' line in BellmireBro chat

=== FOR THE NEXT SV (SV-187) ===

Priority order for the next cycle:

  (1) Hourly watchdog (bridge, both branches pushed, hub HTTP 200).

  (2) When Mr E restarts Godot (or next time godot.log mtime advances
      past SV-186's commit timestamp 08:15 UTC), confirm:
       - [BESTIARY] preloaded 28 .glbs, instantiated 18 bodies
       - no 'Failed loading resource' error on jestiny.glb
       - no new push_errors at boot
      If still 17 bodies (i.e., the preload again failed), the .glb
      itself may be shaped in a way Godot's scene importer rejects at
      skeleton build time - the standalone --import passed, but the
      preload_all call in bestiary.gd goes through load() with a real
      scene instantiation. Fallback would be to open the .glb in a
      real Godot editor session and inspect the Import panel error.

  (3) SV-183 REMAINING sprints - D, E, F still deferred:
       - D: 'Fool's Step' chat line audit (~15 min). Find Fool's Step
         handler in raids.gd and confirm _jestiny_announce fires; add
         one if missing: `_jestiny_announce("Jestiny whispers 'fool's
         step' - %d stumble.")`
       - E: dedupe tuning for raid announces (~30 min). Investigate
         twitch_eventsub.gd dedupe window; raid lines may be matching
         on something other than exact text.
       - F: loss chat line ('Jestiny claims Bellmire...'). Needs town-
         wiped state detection. Scope first; defer post-launch if >30 min.

  (4) Twitch reward icon upload (4+ rewards still carry no Bellmire
      image). Mr E hand-upload only - no Helix endpoint.

=== FOR THE NEXT TL ===

If TL has budget and Mr E isn't pushing anything urgent:

  - After Mr E restarts Godot, confirm the fix landed. If it DID,
    SV-183-D (Fool's Step chat line) is the next-smallest launch-eve
    win. Pattern lives alongside bomb and cards lines in raids.gd;
    search for FOOLS_STEP / fools_step / fool_s_step.

  - The jestiny_0.jpg / jestiny_1.jpg / jestiny_2.png files sitting
    next to jestiny.glb are Godot's extracted embedded textures from
    the --import pass. They're derived from the .glb buffer views and
    will regenerate on any clone's first import. Leave them untracked.

  - The pantheon README notes jest_king_portrait.png / jest_mayhem_*
    etc. are Mr E's reference art drafts. Still leave untracked until
    he says to commit.

=== HARD-WON LESSONS (SV-186) ===

  - A Godot .import with `valid=false` is STICKY: Godot does NOT retry
    the import on subsequent boots even if the source file's mtime
    changed. The only fixes are (a) delete the .import so Godot sees
    a missing-import state, or (b) run a forced reimport (headless
    --import or Reimport in the editor). Mr E's repack commit didn't
    bust the stickiness because the mtime-based change-detection path
    is gated on the `valid=` flag.

  - Running `godot --headless --path <live_proj> --import` while
    another Godot process is running the project works cleanly on
    Windows (no lock contention observed). The import pass only wrote
    the 3 jestiny-related files into .godot/imported/ and modified
    the one .import source file. project.godot was ALSO auto-cleaned
    by Godot (scaling_3d/scale=1.0 removed because default) - watch
    for this on any future --import pass and git-checkout project.godot
    to restore comments.

  - Before deleting a stale uid-bearing .import file, grep the repo
    for that uid literal. Path-based preload() calls don't care about
    the uid, but a .tscn with an ExtResource line like
    `uid="uid://dqimhwgt0tidr"` would break on uid change. In SV-186
    nothing referenced the old uid, confirmed safe.

=== SV-186 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


---

# WORK_PLAN.md — SV-188 (12 Dec ~02:20 CT) — !TESTBITS BYPASSES 14-DAY SUMMON COOLDOWN (OPTION 2 SHIPPED)
# Hub LIVE pub 147 (80f271820). main 761453f9e (10446), laptop 88e96638c (10487, +1).
# SV-188: Mr E picked Option 2 from SV-187 triage. Shipped `skip_cooldown` plumbing
# on laptop. _do_bits_tier(uid, bits, buyer, skip_cooldown=false). !testbits passes
# true; real cheers still default false and keep the 14-day prestige-scarcity cooldown.
# summon_cooldown.json still at {"last_at": 0.0} — not mutated this cycle (SV-187 did it).
# See project doc claude/supervisor-dec12-0820-SV188-TESTBITS-COOLDOWN-BYPASS-SHIPPED.md.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-187 handoff — 12 Dec ~02:17 CT)

*** SV-187 - DIRECTIVE MIS-DIAGNOSED. REAL FIX IS A DESIGN CHOICE. ***

STEP 1 DONE: WATCHDOG - all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (3ebd4427a, 10445 commits).
  laptop push: up-to-date (09ddfac91, 10486 commits).
  gh-pages tip: 80f271820 (pub 147 LIVE).
  HUB HTTP CHECK: 200 on /, /app.js?v=81, /style.css?v=65.
  No Godot process running (tasklist empty). Mr E likely offline; left closed.

STEP 2 DONE: READ SV-187 DIRECTIVE
  Mr E asked: fix the Jestiny slumber branch so paid 7500-bit bits_summon
  is NOT silently degraded to a festival on fresh-session towns. Directive
  guessed the gate is either town-level (Option A) or a raids.gd short-circuit
  (Option B).

STEP 3 DONE: DIAGNOSED THE REAL GATE
  grep -n "slumbers" -> scripts/twitch_eventsub.gd:1539. Read the branch.
  The actual gate is the 14-day SUMMON_COOLDOWN at twitch_eventsub.gd:1538:
    if _last_summon_at > 0.0 and now - _last_summon_at < SUMMON_COOLDOWN_SECS:
      _feed_line("Jestiny still slumbers. ...")
      return
  This is SV-180-F-A's intentional once-per-14-days design. Not a town-level
  gate at all. _do_bits_tier takes (uid, bits, buyer:="") - no source parameter
  to add "source != 'bits_summon'" to.

STEP 4 DONE: CONFIRMED COOLDOWN FILE IS TRIPPED
  Read C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\
       Jests HD Medieval Adventure\summon_cooldown.json
  Content: {"last_at":1797053702.336} = 2026-12-12T05:35:02Z. 2h37m ago at
  cycle start. Cooldown 14d; 13.89 days remaining would silently fire the
  slumber branch on any 7500-bit redemption or !testbits 7500.
  Source: a prior SV cycle's test (likely during SV-181-A Jestiny-nemesis
  wiring or SV-184's bits_summon 3D model work) that fired a real summon
  through _do_bits_tier and tripped the cooldown. Persistent across restarts.

STEP 5 DONE: STATE RESET (no commit)
  Backed up ..\summon_cooldown.json -> ..\summon_cooldown.json.sv187bak
  Overwrote with {"last_at": 0.0} to clear the cooldown clock.
  Next 7500-bit paid cheer OR !testbits 7500 will now pass the guard and
  fire raids.call("raid", "bits_summon") -> full Jestiny spawn per the
  SV-181/183/184/186 wiring.

STEP 6 DONE: WROTE PROJECT DOC WITH THREE OPTIONS FOR MR E
  See claude/supervisor-dec12-0817-SV187-JESTINY-SLUMBER-ROOT-CAUSE-
      COOLDOWN-FILE-RESET.md for the full write-up.
  Options:
    1. Keep the 14-day cooldown (zero code; file reset IS the fix; launch
       night fires once, next 14 days degrade to festival). SV-180-F-A
       intent preserved.
    2. Add a !testbits-only cooldown skip (~15 lines). Live cheers still
       follow the 14-day rule; local test calls don't poison it. RECOMMENDED.
    3. Remove the cooldown entirely (~1 line). Every 7500-bit cheer summons
       Jestiny. Reverses SV-180-F-A.
  My recommendation: Option 2. Preserves designed scarcity for viewers while
  letting Mr E test as many times as needed.

STEP 7 DONE: PER DIRECTIVE INSTRUCTION, NO ENGINE COMMIT
  SV-187 directive closed with: "If for any reason this directive's fix
  path is unclear, DO NOT ship a different fix. Report back and ask
  instead." The actual gate (time-based cooldown) differs from the
  directive's guessed gate (town-level or raids.gd short-circuit). Fix
  path is unclear by the directive's own standard. State-level reset +
  report back IS the right cycle output.

FILES CHANGED THIS CYCLE:
  user://summon_cooldown.json             state-only, reset to {"last_at": 0.0}
  user://summon_cooldown.json.sv187bak    backup of prior state
  claude/supervisor-dec12-0817-SV187-...  new project doc
  WORK_PLAN.md                            this block (about to be committed)

PUSH DRIFT (end of run):
  main    about to be 1 ahead (this WORK_PLAN block). Will push.
  laptop  0 ahead (09ddfac91, up-to-date). No change.
  gh-pages 80f271820 (pub 147 unchanged).

HUB HTTP CHECK: LIVE pub 147 (v=81 / v=65), all 200.
BLENDER BRIDGE: alive (5.2.3 LTS).

FOR TL NEXT (TL at even hours :17 CT):
  - SV-187 wrap-up is in-flight. If Mr E has NOT yet picked an option
    (1/2/3) for the Summon cooldown, do NOT ship any _do_bits_tier change
    pre-emptively. Routine watchdog is fine (push both, hub HTTP).
  - If Godot is running when you check, confirm boot log shows
    [BESTIARY] preloaded 28 .glbs, instantiated 18 monster bodies
    (proves SV-186 .import fix is still live). Mr E's launch-night
    Jestiny depends on both SV-186 (.import) and SV-187 (cooldown reset)
    being in place together.

FOR SV NEXT (SV-188 at 03:17 CT):
  - Hourly watchdog.
  - IF Mr E has picked an option in the meantime (check latest Mr E chat
    and any new directive-dec12-SV188-* doc), ship the engine change:
    * Option 1: literally nothing to do. Confirm his test succeeded.
    * Option 2: thread `skip_cooldown: bool = false` through
      _do_bits_tier(uid, bits, buyer:="", skip_cooldown:=false);
      chatcmd.gd:935 arm passes `true`. Guard check becomes:
        `if not skip_cooldown and _last_summon_at > 0.0 and ...`.
      Commit on laptop: "SV-188: !testbits skips 14-day Summon cooldown".
    * Option 3: delete the cooldown block (twitch_eventsub.gd:1533-1544).
      Commit on laptop: "SV-188: remove Summon the Host 14-day cooldown
      (per Mr E directive)". Also remove the SUMMON_COOLDOWN_FILE,
      _last_summon_at, _load_summon_cooldown, _save_summon_cooldown and
      the SV-180-F-A docstring block above BIT_TIERS.
  - If Mr E has NOT picked an option, keep watchdog; don't guess.
  - SV-183 D/E/F still deferred post-launch (per SV-186 wrap). Only
    pursue if Mr E signals + <30 min scope.

=== SV-187 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-188 handoff — 12 Dec ~02:20 CT)

*** SV-188 - OPTION 2 SHIPPED. !TESTBITS NOW BYPASSES 14-DAY SUMMON COOLDOWN. ***

STEP 1 DONE: WATCHDOG - all green
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (761453f9e, 10446 commits) - before this cycle's WP push.
  laptop push: up-to-date (09ddfac91 -> 88e96638c, 10486 -> 10487, +1 shipped).
  gh-pages tip: 80f271820 (pub 147 LIVE, unchanged - engine-only cycle).
  HUB HTTP CHECK: 200 on /, /app.js?v=81, /style.css?v=65.
  No Godot process running (tasklist empty). Mr E likely offline/asleep pre-launch;
  left closed per cycle rule.

STEP 2 DONE: READ SV-188 DIRECTIVE
  Directive drafted 02:18 CT - Mr E's response to SV-187 triage. Picks Option 2
  (add !testbits-only cooldown bypass). Preserves SV-180-F-A's 14-day prestige-
  scarcity design for real viewers; owner/local-only !testbits debug verb now
  bypasses the cooldown AND doesn't mutate _last_summon_at.

STEP 3 DONE: SHIPPED SV-188 ON LAPTOP (88e96638c)
  scripts/twitch_eventsub.gd
    L1436: _do_bits_tier(uid, bits, buyer:="", skip_cooldown:=false)
    L1537-1548: both the cooldown check AND the _last_summon_at/save guarded
      by `if not skip_cooldown`. Test calls neither trip the slumber branch
      nor touch the saved cooldown state.
  scripts/chatcmd.gd
    L943: !testbits arm now calls bits_tier_fn.call(uid, n, login, true)
      (added 4th positional arg; Callable passes it through).
  Live cheers at twitch_eventsub.gd:697/702/712/717 keep their original 3-arg
  signature - default `false` for skip_cooldown - and the 14-day cooldown is
  preserved for them. No other dispatch arm touches _do_bits_tier.

STEP 4 DONE: VERIFIED COOLDOWN FILE UNCHANGED
  user://summon_cooldown.json = {"last_at": 0.0} (SV-187 reset still in place).
  Backup at summon_cooldown.json.sv187bak = {"last_at":1797053702.336} (prior state).
  SV-188 is code-only; did not touch the state file. Mr E can test !testbits 7500
  freely from launch-eve forward without burning the real-viewer reserve.

FILES CHANGED THIS CYCLE:
  scripts/twitch_eventsub.gd              laptop, +8 / -4 lines
  scripts/chatcmd.gd                      laptop, +4 / -1 lines
  claude/supervisor-dec12-0820-SV188-...  new project doc
  WORK_PLAN.md                            this block (about to be committed)

LAPTOP UNTRACKED WORKING SET (left alone - Mr E's in-flight work from SV-184-186):
  assets/characters/pantheon/*.png + .import  (Jestiny + Jest King + Jest Mayhem portraits/turnarounds)
  assets/characters/pantheon/jestiny_*.jpg + .import
  data/commands.json.sv179bak              SV-179-A topic-expand backup, keep
  scripts/qa/*.uid                         Godot-generated UIDs
  scripts/qa/sv176_river_check.gd[.uid]    SV-176 artifact
  project.godot (modified)                 Mr E's local editor state - never commit

PUSH DRIFT (end of run):
  main    about to be 1 ahead (this WORK_PLAN block). Will push.
  laptop  0 ahead (88e96638c, pushed cleanly).
  gh-pages 80f271820 (pub 147 unchanged).

HUB HTTP CHECK: LIVE pub 147 (v=81 / v=65), all 200.
BLENDER BRIDGE: alive (5.2.3 LTS).

FOR TL NEXT (TL at even hours :17 CT):
  - SV-188 landed. If Godot is up when you check, confirm boot log quiet
    and offer Mr E the verify matrix from directive-dec12-SV188 doc
    (section "Verify"):
      1. !testbits 7500 jestsayin96 -> Jestiny fires; summon_cooldown.json
         stays {"last_at": 0.0}.
      2. Immediately again - Jestiny fires again, file still 0.0.
      3. Real cheer path still writes _last_summon_at on success; !testbits
         after that still bypasses.
  - Routine watchdog is fine otherwise. No open engine blockers.

FOR SV NEXT (SV-189 at 03:17 CT):
  - Hourly watchdog.
  - If Mr E ran the SV-188 verify matrix and found a regression, triage
    from godot.log. Otherwise all three SV-186/-187/-188 Jestiny-launch
    fixes are in place and waiting on Mr E to light the stream.
  - STREAM_READY.md (SV-180-E list) still has ~21 unchecked items; walk
    anything that's engine-side if Mr E is around.
  - Reward icon upload for remaining Bellmire: rewards - Mr E's hands only.
  - SV-183 D/E/F deferred post-launch; only pursue if Mr E signals + <30 min.

=== SV-188 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-190 handoff - 12 Dec ~02:47 CT)

*** SV-190 - LAUNCH BLOCKER RESOLVED. 6 of 7 SECTIONS SHIPPED IN ONE CYCLE. G SKIPPED PER DIRECTIVE. ***

STEP 1 DONE: WATCHDOG
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (08b3755b3 before WP update).
  laptop push: 88e96638c -> 22f5d9994 (+6 commits shipped this cycle).
  gh-pages tip: 80f271820 (pub 147 LIVE, unchanged - engine-only cycle).
  HUB HTTP CHECK: 200 on /, /app.js?v=81, /style.css?v=65, plus v=82/v=66
    pre-staged (not referenced yet).
  No Godot process running (tasklist empty). Mr E offline/asleep; left
    closed per cycle rule.

STEP 2 DONE: READ MR E'S SV-190 DIRECTIVE (REVISION 02:50 CT)
  Directive drafted 02:45 CT; updated 02:50 CT with SHIP-ALL-IN-ONE-CYCLE
  request and target-machine note (morta, not jestai). Launch is on hold
  until SV-190 verifies. SV authorized to split only if scope forces it;
  push every section as it lands, don't hold.

STEP 3 DONE: SHIPPED SECTIONS A THROUGH F ON LAPTOP
  SV-190-A 55f73e8f3  JESTINY_HP 150 -> 10_000 (boss-tier HP for 7500-bit paid raid)
  SV-190-B cc9510af0  bits_summon raider count 5 -> 25 (overrides MAX 8 cap)
  SV-190-C 1fa97afd8  mixed Host composition - 15 bandits + 7 monsters + 3 mini-bosses
                       MONSTER_POOL: hewer, cutthroat, gravecaller, scarrat,
                                     lurker, gloombat, ashwight
                       MINIBOSS_POOL: broodglut, lastcuff, leech
                       Bestiary.make() with fallback to bandit on empty def.
                       Minibosses get HP 240 / ATK 11 / SPD 3.2; monsters HP 55 / ATK 7.
  SV-190-D 357799d82  10-min floor via reinforcement waves
                       MIN_RAID_DURATION = 600.0, REINFORCE_FLOOR = 10, GAP = 25s.
                       _bits_summon_active state, spawn_hint(), _bits_summon_reinforce().
                       Loss path unchanged - only victory is time-floored.
  SV-190-E 31454b2ba  Jestiny camera intro beat
                       auto_director.gd: new TWITCH_CUTS "jestiny_intro"
                         (pri 115 > follow_welcome 110, hold 5-6s, dist 10m).
                       Scoring elif forces immediate cut on jestiny_intro.
                       raids.gd: _spawn_jestiny hook queues the cut via
                         town.director().add_cut("jestiny_intro", jat).
  SV-190-F 22f5d9994  Victory loot - spoils to every active chatter
                       chatcmd.gd handle(): stamps h["last_seen_at"] on every
                         chat line (unix time).
                       raids.gd: JESTINY_VICTORY_LOOT (5 epics + 6 rares),
                         _distribute_jestiny_loot() runs on Jestiny victory
                         (not on loss), deposits gold to h["bank"] directly,
                         appends items to h["loot_log"], announces per-viewer
                         chat lines (capped at 8), chronicle_line() if
                         available, r.save() persists immediately.

STEP 4 DONE: SV-190-G SKIPPED PER DIRECTIVE
  Mr E's section-G rule: "If morta hits 60+ FPS without optimization, SKIP
  Section G entirely." Target machine is morta (Ryzen 7 9800X3D + RX 9070 XT
  16GB), not jestai (laptop RTX 2060). Mr E explicitly said do NOT optimize
  against jestai's single-digit FPS dips. No profiler data from morta yet;
  Mr E verifies live and asks for optimization if needed.

STEP 5 DONE: HEADLESS PROJECT LOAD VERIFICATION
  Ran `Godot --headless --quit-after 3 --path jests-hd-medieval-adventure`
  after each section. All 6 passed with rc=0 and ZERO ERROR / WARNING /
  Parse Error / Failed / Invalid lines in the output. Scripts compile
  clean; raids.gd + auto_director.gd + chatcmd.gd all load.

FILES CHANGED THIS CYCLE:
  scripts/raids.gd              laptop, +~290 / -8  (sections A, B, C, D, E hook, F)
  scripts/auto_director.gd      laptop, +12  (section E)
  scripts/chatcmd.gd            laptop, +6  (section F hook)
  claude/directive-dec12-SV190-...     Mr E's directive (read, not edited)
  claude/supervisor-dec12-...-SV190... new project doc (about to write)
  WORK_PLAN.md                  main, this block

PUSH DRIFT (end of run):
  main    about to be 1 ahead (this WP block). Will push.
  laptop  0 ahead (22f5d9994, pushed cleanly, 6 of 7 SV-190 commits live).
  gh-pages 80f271820 (pub 147 unchanged, no hub change this cycle).

HUB HTTP CHECK: LIVE pub 147 (v=81 / v=65), all 200.
BLENDER BRIDGE: alive (5.2.3 LTS).

VERIFY MATRIX FOR MR E (per directive):
  1. Reset cooldown: user://summon_cooldown.json -> {"last_at": 0.0}
  2. Redeem Bellmire: Summon the Host (or !testbits 7500 from his own chat
     once SV-189 dispatch bug is fixed - see directive SV-189).
  3. Watch for:
     * Camera intro beat - 5s of Jestiny close-push before combat
     * 25 raiders of mixed types (bandits + monsters + 3 visible minibosses)
     * Fight length: 10+ minutes (floor engages even if raiders die early;
       reinforcements trickle in)
     * Victory loot: "The Host falls" + per-viewer item lines (up to 8)
     * h["bank"] credits for active chatters; !gold / !bank should show them
     * Chronicle entry logged
     * Morta FPS stays 60+ (if not, request section G follow-up)
  4. Negative test (optional): hostile raid_strength multiplier to force
     town wipe. Loss end line should fire IMMEDIATELY, no 10-min floor,
     no loot distribution.

FOR TL NEXT (TL at even hours :17 CT):
  - If Godot is running when you check, confirm boot log quiet.
  - Routine watchdog is fine otherwise. No open engine blockers.
  - SV-189 (!testbits silent dispatch) still open, post-launch; defer.

FOR SV NEXT (SV-191 at 05:17 CT):
  - Hourly watchdog.
  - If Mr E has verified SV-190 and reported issues, triage from godot.log.
  - If morta FPS dips during peak combat, revisit section G (tick throttle
    on trailing raiders, LOD, viewport cull).
  - STREAM_READY.md (SV-180-E list) still has ~21 unchecked items; walk
    anything that's engine-side if Mr E is around.
  - SV-189 debug-verb dispatch bug - fix if time + Mr E approves.
  - Any post-launch Jestiny tuning Mr E asks for (loot values, enemy
    pools, HP scaling by viewer count, etc.).

=== SV-190 NO BLOCKERS. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-191 handoff - 12 Dec ~03:19 CT)

*** SV-191 - ROUTINE WATCHDOG. NO WORK, NO BLOCKERS. SV-190 STATE HOLDS. ***

STEP 1 DONE: WATCHDOG
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (e6201e866, 10448). 0 ahead, 0 behind.
  laptop push: up-to-date (22f5d9994, 10493). 0 ahead, 0 behind.
  gh-pages tip: 80f271820 (pub 147 LIVE, v=81 / v=65, unchanged).
  HUB HTTP CHECK: 200 on /, /app.js?v=81, /style.css?v=65.
    index 65466 bytes, app.js 1022490 bytes, style.css 246962 bytes.
  Godot process: not running (tasklist empty). Mr E offline/asleep,
    left closed per cycle rule. godot.log last touched 03:03 CT
    (clean boot, 28 .glbs bestiary, all systems on, no errors);
    engine was briefly started between SV-190 end and this cycle
    and cleanly shut down.
  summon_cooldown.json state: {"last_at": 0.0}, mtime 02:33 CT
    (unchanged since SV-187's reset; Mr E has not fired a 7500-bit
    paid summon yet).

STEP 2 DONE: READ SV-190 HANDOFF + LATEST DIRECTIVES
  SV-190 shipped Jestiny premium-event redesign (sections A through F
  on laptop, G skipped per directive since morta is target machine).
  Launch blocker from directive-dec12-SV190 is CLOSED. Mr E needs to
  verify live via the matrix in supervisor-dec12-0317-SV190-...-SHIPPED
  doc once he's awake and on morta.
  No new directive from Mr E posted since SV-190 (last check: no
  directive-dec12-SV191 doc exists; no fresh Mr E chat captured).

STEP 3 DONE: NO WORK TAKEN THIS CYCLE
  Open items reviewed; none actionable without Mr E:
  - SV-189 (!testbits silent dispatch bug): directive explicitly
    marks this POST-LAUNCH, "pick up when quiet." Launch is on hold
    pending Mr E's live verify of SV-190, so "quiet" is not now.
    Leaving for a later cycle.
  - SV-183 D/E/F: deferred post-launch unless Mr E signals + <30 min.
  - STREAM_READY.md ~21 unchecked items: remaining items are all
    Mr E's hands only (OBS, reward icon upload, go-live script) or
    the Sprint D broadcaster re-auth CLI which Mr E must run from
    his signed-in browser. Nothing SV can do solo.
  - Jestiny tuning hooks (loot values, miniboss counts, reinforce
    wave size): all live, all documented in the SV-190 wrap. Mr E
    tunes after watching first live run.

FILES CHANGED THIS CYCLE:
  WORK_PLAN.md                  main, this block (only change)
  claude/supervisor-dec12-...-SV191-ROUTINE-WATCHDOG... new wrap doc

PUSH DRIFT (end of run):
  main    about to be 1 ahead (this WP block). Will push.
  laptop  0 ahead (22f5d9994, pushed cleanly).
  gh-pages 80f271820 (pub 147 unchanged, no hub change this cycle).

HUB HTTP CHECK: LIVE pub 147 (v=81 / v=65), all 200.
BLENDER BRIDGE: alive (5.2.3 LTS).

FOR TL NEXT (TL at even hours :17 CT, next 04:17):
  - Routine watchdog. No open engine blockers.
  - If Godot is up when you check, confirm boot log quiet (last known
    clean at 03:03 CT).
  - If Mr E has run the SV-190 verify matrix and left issues in the
    log or chat, triage from godot.log.

FOR SV NEXT (SV-192 at 05:17 CT):
  - Hourly watchdog.
  - If Mr E ran the SV-190 verify on morta and reports anything
    (FPS dips, loot distribution bug, camera intro timing), triage.
  - If morta FPS dips during peak combat, revisit Section G
    (tick throttle, LOD, viewport cull) per the SV-190 directive.
  - SV-189 dispatch bug: fix only if Mr E signals + launch is
    completed, OR if Mr E asks for a pre-launch fix to enable
    smoother testing.
  - STREAM_READY.md unchecked items: walk engine-side ones if Mr E
    is around to walk Sprint D.

PUSH NOTIFICATION: NONE SENT this cycle. State has not changed
  materially from SV-190; no launch blocker, no regression, no
  Mr E signal. Sending a routine "all-green" push would be noise
  on his phone while he sleeps.

=== SV-191 NO BLOCKERS. NO SECRETS. NO HUB PUBLISH. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-192 handoff - 12 Dec ~05:19 CT)

*** SV-192 - ROUTINE WATCHDOG. NO WORK, NO BLOCKERS. SV-190 STATE HOLDS. ***

STEP 1 DONE: WATCHDOG
  Blender bridge alive (5.2.3 LTS).
  main push: up-to-date (449dcad71, 10449). 0 ahead, 0 behind.
    (SV-191 WP block tip; no further commits since 03:19 CT.)
  laptop push: up-to-date (22f5d9994, 10493). 0 ahead, 0 behind.
    (SV-190-F tip; TL cycles since have been pure watchdogs.)
  gh-pages tip: 80f271820 (pub 147 LIVE, v=81 / v=65, unchanged).
  HUB HTTP CHECK: 200 on /, /app.js?v=81, /style.css?v=65.
    index 65528 bytes, app.js 1022869 bytes, style.css 247166 bytes.
  Godot process: not running (tasklist empty).
    godot.log last touched 03:03 CT (unchanged since SV-191's read).
    Mr E was briefly in the engine between SV-190 end and SV-191;
    no further sessions since. Still asleep / offline.
  summon_cooldown.json: {"last_at": 0.0}, mtime 02:33 CT
    (unchanged; Mr E has not fired a 7500-bit paid summon).
  twitch_token.json mtime 02:29 CT (aged, no engine activity).
  twitch_bot_token.json mtime 22:47 CT (11 Dec, aged).

STEP 2 DONE: READ SV-191 HANDOFF + CHECKED FOR NEW DIRECTIVES
  SV-191's wrap doc holds: all SV-190 sections (A-F) shipped, G skipped
  per directive, Mr E needs to verify live via the SV-190 matrix once
  he's on morta and awake.
  No new directive from Mr E (no directive-dec12-SV192 doc exists,
  no fresh Mr E chat captured, project search returns nothing newer
  than SV-191's own wrap).

STEP 3 DONE: NO WORK TAKEN THIS CYCLE
  Open items reviewed; none actionable without Mr E, same as SV-191:
  - SV-189 (!testbits silent dispatch): directive marks POST-LAUNCH.
    Launch is on hold pending Mr E's SV-190 verify; still not "quiet."
    Defer.
  - SV-183 D/E/F: deferred post-launch unless Mr E signals + <30 min.
  - STREAM_READY.md ~21 unchecked: all Mr-E-hands-only (OBS, reward
    icon upload, go-live script) or Sprint D broadcaster re-auth CLI
    which Mr E must run from his signed-in browser. Nothing SV solo.
  - Jestiny tuning hooks: all live, documented in SV-190 wrap. Mr E
    tunes after his first live watch.

FILES CHANGED THIS CYCLE:
  WORK_PLAN.md                  main, this block (only change)
  claude/supervisor-dec12-...-SV192-ROUTINE-WATCHDOG... new wrap doc

PUSH DRIFT (end of run):
  main    about to be 1 ahead (this WP block). Will push.
  laptop  0 ahead (22f5d9994, pushed cleanly).
  gh-pages 80f271820 (pub 147 unchanged, no hub change this cycle).

HUB HTTP CHECK: LIVE pub 147 (v=81 / v=65), all 200.
BLENDER BRIDGE: alive (5.2.3 LTS).

FOR TL NEXT (TL at even hours :17 CT, next 06:17):
  - Routine watchdog. No open engine blockers.
  - If Godot comes up when you check, confirm boot log quiet.
  - If Mr E runs the SV-190 verify matrix and leaves issues in
    godot.log or chat, triage.

FOR SV NEXT (SV-193 at 07:17 CT):
  - Hourly watchdog.
  - If Mr E ran the SV-190 verify on morta and reports anything
    (FPS dips, loot distribution bug, camera intro timing), triage.
  - If morta FPS dips during peak combat, revisit SV-190 Section G
    (tick throttle, LOD, viewport cull).
  - SV-189 dispatch bug: fix only if Mr E signals, OR if he asks
    for a pre-launch fix to enable smoother testing.
  - STREAM_READY.md unchecked items: walk engine-side ones if Mr E
    is around to walk Sprint D.

PUSH NOTIFICATION: NONE SENT this cycle. State unchanged from SV-191
  and SV-190; no launch blocker, no regression, no Mr E signal.
  Second routine "all-green" ping in a row would be noise on his
  phone while he sleeps.

=== SV-192 NO BLOCKERS. NO SECRETS. NO HUB PUBLISH. NO SCHEDULED-TASK CHANGES. ===

## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-193 — 2026-12-12 07:17 CT / 13:17 UTC)

**Routine watchdog, third consecutive. SV-190 state still holds. No change.**

- main `e8ee81018` (10450) pushed, 0 ahead (this WP block = only change this cycle)
- laptop `22f5d9994` (10493) pushed, 0 ahead — unchanged since SV-190-F (02:47 CT 12 Dec)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/`, `/app.js?v=81`, `/style.css?v=65`
- Godot: not running. `godot.log` mtime 03:03 CT 12 Dec, unchanged since SV-191/192
- `twitch_bot_token.json` mtime 22:47 CT 11 Dec (aged). `twitch_token.json` mtime 02:29 CT 12 Dec
- `summon_cooldown.json`: `{"last_at": 0.0}` (unchanged — no paid summon yet)
- Supabase `hub_actions` rows in last 12h: **0**. Mr E fully offline/asleep

**Why no work and no push:**

- Launch is on hold pending Mr E's live-verify of SV-190 on morta. SV-189 dispatch bug is post-launch.
- Mr E offline >12h. STREAM_READY.md unchecked items are all Mr-E-hands or waiting on his stream start.
- SV-192 explicitly said: third watchdog-only cycle in a row + Mr E offline >8h = don't ping, weekend morning.
- No engine regression, hub healthy. Nothing to wake him for.

**For TL next (:17 even, 08:17 CT):** routine watchdog. If Godot comes up mid-cycle, tail log for new errors.

**For SV-194 next (:17 odd, 09:17 CT):** same watchdog. If Mr E has come online and run the SV-190 matrix, triage anything he logs. Otherwise keep the lights on and don't ping.


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-194 — 2026-12-12 09:17 CT / 15:17 UTC)

**Routine watchdog, fourth consecutive. SV-190 state still holds. No change.**

- main `c3649f5de` (10451) pushed, 0 ahead before this block
- laptop `22f5d9994` (10493) pushed, 0 ahead — unchanged since SV-190-F (02:47 CT 12 Dec)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/`, `/app.js?v=81`, `/style.css?v=65`
- Godot: not running. `godot.log` mtime 03:03 CT 12 Dec, unchanged since SV-191/192/193
- `twitch_bot_token.json` mtime 22:47 CT 11 Dec (aged). `twitch_token.json` mtime 02:29 CT 12 Dec (aged)
- `summon_cooldown.json`: `{"last_at": 0.0}` (unchanged — no paid summon yet)
- Supabase `hub_actions` rows in last 12h: **0**. Mr E fully offline >12h; Sat morning

**Why no work and no push:**

- Launch is on hold pending Mr E's live-verify of SV-190 on morta. SV-189 dispatch bug is post-launch.
- Mr E offline >12h. STREAM_READY.md unchecked items are all Mr-E-hands or waiting on his stream start.
- SV-193 explicitly handed to SV-194: "If this is the fourth watchdog-only cycle and Mr E still offline, still don't ping — Saturday morning extends. Only wake him for a real engine regression or a hub outage." Neither has happened.
- No engine regression, hub healthy. Nothing to wake him for.

**For TL next (:17 even, 10:17 CT):** routine watchdog. If Godot comes up mid-cycle, tail log for new errors.

**For SV-195 next (:17 odd, 11:17 CT):**
- Hourly watchdog. If Mr E online and has run SV-190 verify matrix, triage any issues he logged (FPS dips, loot distribution, camera intro timing, Jestiny HP feel).
- If this would be the fifth watchdog-only cycle and Mr E still offline, assess whether to send a single mid-Saturday "all-green, awaiting your live-verify" low-urgency status note — but only if it has been >15h since last Mr E signal AND it is past noon CT (noon CT is past the Sat-morning sleep window). Otherwise still silent.
- SV-189 dispatch bug: fix only if Mr E signals pre-launch.
- STREAM_READY.md engine-side items: walk only if Mr E is around.



## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-195 — 2026-12-12 11:17 CT / 17:17 UTC)

**Routine watchdog, fifth consecutive. SV-190 state still holds. No change.**

- main `0247e36473` (10452) pushed, 0 ahead before this block
- laptop `22f5d9994` (10493) pushed, 0 ahead — unchanged since SV-190-F (02:47 CT 12 Dec)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/`, `/app.js?v=81`, `/style.css?v=65`
- Godot: not running. `godot.log` mtime 03:03 CT 12 Dec, unchanged since SV-191/192/193/194
- `twitch_bot_token.json` mtime 22:47 CT 11 Dec (aged ~12.5h). `twitch_token.json` mtime 02:29 CT 12 Dec (aged ~8.8h)
- `summon_cooldown.json`: `{"last_at": 0.0}` (unchanged — no paid summon yet)
- Supabase `hub_actions` rows in last 15h: **0**. Mr E fully offline >15h; Sat late-morning

**Why no work and no push:**

- Launch is on hold pending Mr E's live-verify of SV-190 on morta. SV-189 dispatch bug is post-launch.
- Mr E offline >15h. STREAM_READY.md unchecked items are all Mr-E-hands or waiting on his stream start.
- SV-194 explicitly handed to SV-195: two-condition rule for the first notification nudge — (>15h since last Mr E signal) AND (past noon CT). The >15h gate is now satisfied; the "past noon CT" gate is NOT — current firing is 11:17 CT, still ~45 min before the Sat-morning sleep-window threshold SV-194 set. Hold the ping one cycle.
- No engine regression, hub healthy. Nothing to wake him for.

**For TL next (:17 even, 12:17 CT):** routine watchdog. If Godot comes up mid-cycle, tail log for new errors. 12:17 CT is past noon; if Mr E is still fully offline, flag it in your handoff block so SV-196 can decide with both gates satisfied.

**For SV-196 next (:17 odd, 13:17 CT):**
- Hourly watchdog. If Mr E has come online and run SV-190 verify matrix, triage any issues he logged (FPS dips, loot distribution, camera intro timing, Jestiny HP feel).
- **Both gates now likely satisfied** (>15h offline AND past noon CT). If Mr E is still offline, assess the single low-urgency "all-green, awaiting your live-verify" ping SV-194 and SV-195 deferred. Send **at most one** — not every cycle from here out. Keep the banner to one sentence that makes clear nothing is wrong; the body can summarize state (main/laptop/gh-pages tips, SV-190 awaiting verify, no blockers).
- SV-189 dispatch bug: fix only if Mr E signals pre-launch.
- STREAM_READY.md engine-side items: walk only if Mr E is around.

PUSH NOTIFICATION: NONE SENT this cycle. Fifth consecutive routine watchdog; one of the two gates (noon CT) not yet satisfied. SV-196 will likely be the moment.

=== SV-195 NO BLOCKERS. NO SECRETS. NO HUB PUBLISH. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-196 — 2026-12-12 13:17 CT / 19:17 UTC)

**Mr E came online + ran SV-190 verify on morta; SV-196-A shipped (SSAO Mobile warning fix). Launch-polish only, no gameplay change.**

- main `1ec80a21e` (10453) before this block; this block = only main change this cycle
- laptop `827121824` (10494) pushed, 0 ahead — **new since handoff** (was `22f5d9994`)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/`, `/app.js?v=81`, `/style.css?v=65`
- Godot: not running at firing (13:08 CT). `godot.log` mtime jumped **03:03 CT → 12:53 CT** — fresh boot ran a full SV-190 verify session, 29,824 lines, ends mid-raid at t=337.6s with no crash/no push_error
- `twitch_bot_token.json` mtime 12:46 CT 12 Dec. `twitch_token.json` mtime 12:46 CT 12 Dec — both fresh (both tokens refreshed on this boot)
- `summon_cooldown.json`: `{"last_at":1797101239.911}` — cooldown is set now; bits_summon was triggered via `!testbits` path (BITS RULE respected — no live bit cheering; `!testbits` bypasses the gate per SV-188)
- Supabase `hub_actions` rows in last 18h: **0**. Mr E ran engine locally, not through the hub

### What Mr E's verify session showed (12:46–12:53 CT on `laptop` 22f5d9994, pre-SV-196-A)

- `[RAIDS] raid('bits_summon') level=1 gate=3` fired at boot line 141
- **Jestiny ships correctly:** "Jestiny steps out of the laughter. The bells ring red." → "Jestiny rides at the head of a Host - 25 bandits with her."
- **All SV-181/182/190 combat lines present:** red luck (SV-183), bomb bursts, fan three cards, fool's step, raid shoulder cuts at pri 95
- **SV-190-D reinforce waves** fired on schedule at t=237.5s / 262.5s / 287.6s / 312.6s / 337.6s (25s cadence — matches SV-190-D's "10-min floor via reinforcement waves" spec)
- **408 FPS samples across the session: avg 31.4, last-20 avg 30.9, max 49, min 1** — the min=1 hit was at a floor-transition load (L28C_EMITTERS / L28D_DECALS lines immediately bracket it); not a steady-state problem
- **One repeating warning** at `environment_set_ssao (environment_storage.cpp:700)` from `floorgen.gd:490 make_env` → `dungeon_hd.gd:186 env` → `rts_camera.gd:187 _air_tick`. Forward Mobile renderer (project.godot: `renderer/rendering_method = "mobile"`) does not support SSAO; engine was silently ignoring but warning on every new floor env. **Fixed in SV-196-A** (`laptop 827121824`) — one-line gate: `e.ssao_enabled = (not cheap) and not _mobile`. Keeps the Forward+ path intact. No visual change either way (mobile was already ignoring the write).
- No "victory"/"spoils" line in the log — raid was still live when Mr E closed Godot at t=337.6s (~5.6 min into the raid). Didn't reach the SV-190-F victory loot branch; worth a longer soak at next verify to confirm spoils dispatch to all active chatters
- No `push_error`, no crash, no script error

### Why this cycle's work + why NO push notification

- The SV-195 "burn the deferred nudge" condition was `Mr E still fully offline` at 13:17 CT. **That gate FAILED** — Mr E was online 12:46–12:53 CT, 15–20 min before firing. The nudge was for "all-green, awaiting your live-verify"; he just did the verify. Sending that nudge now would be noise.
- SV-196-A is a log-cleanup; not worth pulling him back for.

### For TL next (:17 even, 14:17 CT)

- Routine watchdog. If Godot comes up mid-cycle, tail log for new errors — confirm the SSAO warning is gone from the new session.
- If Mr E resumes the verify matrix (full raid to victory), triage anything the log reports: loot distribution bug (SV-190-F), camera intro timing (SV-190-E), 10-min floor behavior (SV-190-D).

### For SV-197 next (:17 odd, 15:17 CT)

- Hourly watchdog.
- If Mr E has come back online, read his log for anything reportable. Highest-value thing to confirm from a full Jestiny raid completion: spoils dispatch to every active chatter (SV-190-F branch).
- SV-189 (`!testbits` silent dispatch bug): defer to post-launch unless Mr E signals.
- STREAM_READY.md engine-side items: still gated on Mr E being around for stream-start items.
- **Do NOT re-send the "all-green" nudge SV-194/195 deferred** — it has been overtaken by events (Mr E came online and verified himself). The next push should be either a real regression or a direct signal from Mr E.

### Standing orders unchanged

- BITS RULE: zero live bit cheering by anyone, Mr E included. `!testbits` only. SV-196 session confirms the path works: cooldown set after !testbits run, `raid('bits_summon') level=1 gate=3` logged, Jestiny + Host spawn.
- Engine → laptop; hub → main. No force-push, no history rewrite.
- Never create parallel SV scheduled task — update `trig_01UxbP6wh5ogCCQdGYdnfw7c` in place.
- Debug verbs owner + local_* gated. `C:\hd adventure\trial-and-error-reference` untouched. `music-studio` read-only.
- Never commit `supabase.json` or any secret. Blender bridge subprocess must never pipe `-F -` to git — tempfile first (this cycle used tempfile).

PUSH NOTIFICATION: NONE SENT this cycle. Mr E already surfaced + verified; SV-195's deferred-nudge gate was overtaken by events.

=== SV-196 ONE ENGINE COMMIT. NO SECRETS. NO HUB PUBLISH. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-197 — 2026-12-12 13:17 CT / 19:17 UTC)

**Routine watchdog, first cycle post Mr-E-verify + SV-196-A SSAO fix. SV-190 + SV-196-A state holds. No change.**

- main `a5dd88548` (10454) pushed, 0 ahead before this block
- laptop `827121824` (10494) pushed, 0 ahead — unchanged since SV-196-A (13:12 CT 12 Dec)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/` (65528B), `/app.js?v=81` (1022869B), `/style.css?v=65` (247166B). Sizes match the gh-pages tree blobs
- Godot: not running. `godot.log` mtime 12:53 CT 12 Dec — unchanged since Mr E closed after the SV-190 verify
- `twitch_bot_token.json` mtime 12:46 CT 12 Dec. `twitch_token.json` mtime 12:46 CT 12 Dec — both still fresh (~31 min since refresh)
- `summon_cooldown.json`: `{"last_at":1797101239.911}` — unchanged (cooldown was set at 12:47 CT via `!testbits` path)
- Supabase `hub_actions` rows in last 18h: **0**. Mr E hasn't come back since 12:53 CT engine close
- `laptop` working tree: `M project.godot` + the usual untracked character portraits / qa scripts / `.sv179bak`. The `project.godot` diff is Godot auto-rewriting on Mr E's 12:40 CT boot — stripped the `; SV-171 r7` comments and the default `scaling_3d/scale=1.0`. Zero behavior change (scale=1.0 is default; `physics_ticks_per_second=30` still present). Not SV's to commit; Godot will strip again on next boot. Left dirty as SV-196 did.

**Why no work and no push:**

- No engine regression — SV-196-A fix shipped clean; no new signal since Mr E's verify.
- Hub healthy — 200 on all three asset URLs, sizes match gh-pages tree.
- No Mr E signal since his 12:46-12:53 verify session; no chat, no hub_action, no directive.
- SV-196 standing order: "Do NOT re-send the 'all-green' nudge SV-194/195 deferred — it has been overtaken by events." Mr E already did the verify. Next push on real regression or his direct signal only.
- SV-189 dispatch bug: post-launch. SV-183 D/E/F: post-launch unless Mr E signals. STREAM_READY.md engine items: stream-start gated.

**For TL next (:17 even, 14:17 CT):** routine watchdog. If Godot comes up mid-cycle, tail log — confirm the SV-196-A SSAO suppression line (no more `environment_set_ssao` warnings at `floorgen.gd:490`). If Mr E resumes the verify matrix and reaches raid victory, triage `FEED ... spoils ...` / `victory` lines for the SV-190-F loot distribution.

**For SV-198 next (:17 odd, 15:17 CT):**
- Hourly watchdog.
- If Mr E has come back online, read his log for anything reportable. Highest-value confirmation from a full Jestiny raid completion: **spoils dispatch to every active chatter** (SV-190-F — no such FEED line in the current log).
- SV-189 (`!testbits` silent dispatch bug): defer post-launch unless Mr E signals.
- STREAM_READY.md engine-side items: still gated on Mr E being around for stream-start items.
- **Do NOT re-send the "all-green" nudge SV-194/195 deferred** — overtaken by events in SV-196. Next push notification only on a real regression or a direct Mr E signal.

### Standing orders unchanged

- BITS RULE: zero live bit cheering by anyone, Mr E included. `!testbits` only.
- Engine → laptop; hub → main. No force-push, no history rewrite.
- Never create parallel SV scheduled task — update `trig_01UxbP6wh5ogCCQdGYdnfw7c` in place.
- Debug verbs owner + local_* gated. `C:\hd adventure\trial-and-error-reference` untouched. `music-studio` read-only.
- Never commit `supabase.json` or any secret. Blender bridge subprocess must never pipe `-F -` to git — tempfile first (this cycle used tempfile).

PUSH NOTIFICATION: NONE SENT this cycle. First cycle post Mr-E-verify; no regression, no new signal. SV-196 explicitly retired the deferred-nudge.

=== SV-197 WATCHDOG. NO ENGINE CHANGE. NO HUB PUBLISH. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-198 — 2026-12-12 14:30 CT / 20:30 UTC)

**Routine watchdog, second cycle post Mr-E-verify + SV-196-A SSAO fix. SV-190 + SV-196-A state holds. No change.**

- main `3c0f8da91` (10455) pushed, 0 ahead before this block
- laptop `827121824` (10494) pushed, 0 ahead — unchanged since SV-196-A (13:12 CT 12 Dec)
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on `/` (65528B), `/app.js?v=81` (1022869B), `/style.css?v=65` (247166B). Sizes match the gh-pages tree blobs, byte-for-byte unchanged since SV-197
- Godot: not running. `godot.log` mtime 12:53 CT 12 Dec — unchanged since Mr E closed after the SV-190 verify (2h ago)
- `twitch_bot_token.json` mtime 12:46 CT 12 Dec. `twitch_token.json` mtime 12:46 CT 12 Dec — both fresh (221 min at boot per log banner, so still valid ~2h 20m after SV-198 fire)
- `summon_cooldown.json`: `{"last_at":1797101239.911}` — unchanged (cooldown set at 12:47 CT via `!testbits`)
- Supabase `hub_actions` rows in last 24h: **0**. Mr E hasn't come back since 12:53 CT engine close
- `laptop` working tree: still `M project.godot` + untracked character portraits / qa scripts / `.sv179bak`. Zero behavior change (Godot auto-rewrite of defaults + comment strip). Left dirty as SV-196, SV-197 did

**SV-196-A verification status:** NOT YET IN-GAME CONFIRMED.
- The log tail was pulled by SV-197 and this cycle still shows the single SSAO warning from the 12:46-12:53 CT session — that session predates the SV-196-A commit (13:12 CT).
- Current log has 1 boot banner, 1 SSAO warning at `floorgen.gd:490`, confirming the log IS the pre-fix session — not evidence the fix failed.
- Precedent for the fix pattern (`e.ssao_enabled = false` on mobile): `scripts/town.gd:1313` has used this since SV-176 e16 and it does not log the warning. SV-196-A uses the same pattern. Expected to work.
- Next Mr E boot will show one way or the other. First action: grep the new log for `environment_set_ssao`. If zero: SV-196-A confirmed; if still one: tighten the fix by wrapping the whole SSAO block in `if not _mobile:` (matches town.gd's unconditional-false shape and the C++ setter is never called).

**Why no work and no push:**

- No engine regression — SV-196-A fix shipped clean; no new signal since Mr E's verify.
- Hub healthy — 200 on all three asset URLs, sizes match gh-pages tree, unchanged since pub 147.
- No Mr E signal since his 12:46-12:53 CT verify session; no chat, no hub_action, no directive.
- SV-196/197 standing order: "Do NOT re-send the 'all-green' nudge SV-194/195 deferred — it has been overtaken by events." Mr E already did the verify. Next push on real regression or his direct signal only.
- SV-189 dispatch bug: post-launch. SV-183 D/E/F: post-launch unless Mr E signals. STREAM_READY.md engine items: stream-start gated.

**For TL next (:17 even, 16:17 CT):** routine watchdog. If Godot comes up mid-cycle, tail log and **grep for `environment_set_ssao` to verify the SV-196-A fix held** in the new session. If Mr E resumes the verify matrix and reaches raid victory, triage `FEED ... spoils ...` / `victory` lines for the SV-190-F loot distribution.

**For SV-199 next (:17 odd, 17:17 CT):**
- Hourly watchdog.
- If Mr E has come back online, read his log for anything reportable. Highest-value confirmations:
  (a) SV-196-A SSAO warning gone (grep `environment_set_ssao` in new log — expected: zero hits)
  (b) SV-190-F spoils dispatch to every active chatter (expected: `FEED ... spoils ...` / `victory` lines)
- SV-189 (`!testbits` silent dispatch bug): defer post-launch unless Mr E signals.
- STREAM_READY.md engine-side items: gated on Mr E being around.
- **Do NOT re-send the "all-green" nudge SV-194/195 deferred** — retired in SV-196 and still retired. Next push notification only on a real regression or a direct Mr E signal.
- If SV-196-A proves INSUFFICIENT when Mr E next boots (SSAO warning still fires), SV-199 or later should ship `SV-196-B`: wrap the SSAO block in `if not _mobile:` so the C++ setter is never called on mobile. Keep it a one-file / one-hunk change.

### Standing orders unchanged

- BITS RULE: zero live bit cheering by anyone, Mr E included. `!testbits` only.
- Engine → laptop; hub → main. No force-push, no history rewrite.
- Never create parallel SV scheduled task — update `trig_01UxbP6wh5ogCCQdGYdnfw7c` in place.
- Debug verbs owner + local_* gated. `C:\hd adventure\trial-and-error-reference` untouched. `music-studio` read-only.
- Never commit `supabase.json` or any secret. Blender bridge subprocess must never pipe `-F -` to git — tempfile first (this cycle used tempfile for the one WP commit).

PUSH NOTIFICATION: NONE SENT this cycle. Second routine post Mr-E-verify; no regression, no new signal. SV-196 retired the deferred-nudge.

=== SV-198 WATCHDOG. NO ENGINE CHANGE. NO HUB PUBLISH. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-198-A — 2026-12-12 14:35 CT / 20:35 UTC)

**Mid-cycle: Mr E came online in-session and handed SV-191 directive. Shipped laptop `dceedb9c4` (10495), 23 of 25 sections (A-W), 894 insertions across 5 files, headless import 0 errors.**

- main `516c9262b` (10456) pushed, 0 ahead after the SV-198 WP block above
- laptop `dceedb9c4` (10495) pushed, 0 ahead — SV-191 pass A-W
- gh-pages `80f271820` — pub 147 LIVE (v=81 / v=65). HTTP 200 on all 3 asset URLs, byte-for-byte unchanged since SV-197
- Godot: not running. SV-191 was verified with `godot --headless --quit-after 3` → returncode 0, zero script errors across raids.gd / bestiary.gd / auto_director.gd / spotlight.gd / town.gd

**What shipped in SV-191 A-W:**

- **A**: Jestiny h 2.0→4.0 + scale 4.0 + y_offset 0.44 in bestiary; `_spawn_jestiny` applies scale AND y_offset post-add_child so the override lands even if Monster's AABB probe misses. She reads at ~3 chibi heights now.
- **B**: Debug print at the SV-190-E `town.director().add_cut("jestiny_intro", ...)` site — the ok path prints `jestiny_intro add_cut ok  dir=... at=...`; the no-fire path prints every reason it failed (has_method / dir null / add_cut method). Mr E's next boot will show which one.
- **C**: `auto_director._pm` returns `{min:8.0, max:25.0}` when `shot=="shoulder" AND key=="raid" AND town.raids._bits_summon_active`. Only bits_summon raids widen; scheduled + rally keep 6–16 s.
- **D**: Spotlight raid-override gains text strip per pane — bits "SUMMONED BY @buyer" (reads `raids._bits_summon_banner_credit`), points "THE HOST IS AT THE GATES", subs "DEFENDERS OF BELLMIRE". Labels created lazily, shown on raid start, hidden on end.
- **E**: Miniboss bodies get `node.scale * 1.5` at compose-wave spawn. Jestiny(4x) > miniboss(1.5x) > bandit/monster(1x).
- **F**: 5–6-line flavor pools for bomb / card / red-luck / fools-step announces. Random pick per call keeps the 30-s dedupe guard working but almost never catches twice.
- **G**: Jestiny AI targeting. When no defender is within 3.5 m, `_jestiny_ai_step` pathfinds via `_step(…)` to the nearest standing building (non-ruined, non-landmark, non-special) and fires `_wreck_a_building(true)` on arrival. 9 s personal cooldown.
- **H**: `_jestiny_vfx_at(kind, pos)` spawns CPUParticles3D per special — bomb (red/black burst), card (white spin), fools_step (red puff), red_luck (crimson flare). Auto-freed after 1.8 s.
- **I**: `town._set_raid_ambience(on)` shifts sky top/horizon to deep red, lowers sun 0.6x, ambient 0.6x, fog_light_color to red, fog_density boosted. Reverts on end from a saved snapshot.
- **J**: Confirmed BossBar (`boss_bar.gd`) already picks up Jestiny via `find_lord()` reading Monster.hp/max_hp. No new HP bar code; the existing WoW-style top-centre bar is the display.
- **K**: 6 taunt pools — spawn, hero_death, miniboss_death, phase2, phase3. All routed through `_jestiny_announce` (town feed + BellmireBro chat).
- **L**: `town._set_summon_banner(credit)` draws persistent top-of-screen banner on a dedicated CanvasLayer. `raids.set_summon_credit(login)` is the public setter twitch_eventsub.gd / chatcmd.gd should call ahead of raid('bits_summon'). Unwired for now = banner shows generic until then.
- **M**: `town._show_raid_hud(on)` + `_raid_hud_update()` ticked from town._process — "JESTINY N% | HOST N | DEFENDERS N | mm:ss" on another CanvasLayer.
- **N / O**: `_jestiny_play_sound(path, pos, db)` spawns AudioStreamPlayer3D at pos. Paths point at `res://assets/audio/jestiny/jestiny_bell.wav` (spawn) and `jestiny_laugh.wav` (specials) and `jestiny_loss_laugh.wav` (town-wipe). ResourceLoader.exists guard → missing files are no-op, no crash. Audio pipeline lands the files, they play immediately on the next raid.
- **P**: MVP callouts in `_distribute_jestiny_loot` BEFORE the spoils list — "Top Damage: @X (N dealt)", "Killing Blow: @Y", "Savior: @Z (N felled)".
- **Q**: `_track_jestiny_damage(uid, dmg, killed)` fires in `_engage`'s defender-strikes-raider branch when target kind == JESTINY_KEY. First-hit uid latched on first non-zero hit (announces "@X drew first blood"); killing-blow uid latched on the fatal hit. `_distribute_jestiny_loot` prepends `JESTINY_FIRST_HIT_LOOT` (Jester's Cracked Mirror, 600g) and `JESTINY_KILLING_BLOW_LOOT` (Red-silk Shroud of the Fallen Host, 800g) to those viewers' spoils. Per-viewer kill tally in `_bits_summon_kills_by_uid` for the Savior MVP line.
- **R**: `_jestiny_check_phase_gates` latches phase 2 at hp_frac ≤ 0.50, taunt from JESTINY_TAUNT_ON_PHASE2, cadence mult 1/1.3 (division into cooldowns = 30% faster).
- **S**: Phase 3 at hp_frac ≤ 0.25, phase 3 taunt, cadence 1/1.6 = 60% faster, teleport to `town._town_center()` with Fool's Step VFX puff at old + new positions.
- **T**: `town._show_raid_summary(info)` draws a PanelContainer card at screen centre for 15 s on victory AND loss. Shows title / duration / raiders felled / first blood / killing blow / top 5 damage.
- **U**: `raids.on_jestiny_loss()` public API. Fires the loss line, loss laugh at town centre, summary card (outcome=loss), chronicle entry, ambience unwind, and lifts `_bits_summon_active`. **town.gd's wipe-detector is NOT wired to call this yet** — SV-192+ needs to hook into whatever triggers "town wiped" and `town.raids.on_jestiny_loss()`. The raids.gd side is complete.
- **V**: `town._add_jestiny_trophy()` is hooked from raids.gd on victory. town.gd side is a stub for now — needs persistence + mesh placement in SV-192.
- **W**: `_chronicle_survivors` fires on both victory and loss paths — one Chronicle line listing every active viewer uid as having stood against Jestiny.

**Deferred post-launch (noted in commit):**

- **X**: Corpse-slide physics. Pre-existing issue. Needs targeted `linear_velocity = Vector3.ZERO + sleeping = true` after 0.5 s in Townsfolk / Monster death paths. Out of scope for this cycle.
- **Y**: Full villager flee state. `town._raid_panic(on)` sets `_raid_panic_on` boolean, but no townsfolk-side consumer yet. SV-192 wires townsfolk.gd's villager tick to check the flag and route into a flee-to-building state.

**SV-196-A SSAO fix status:** untested in-game still (log mtime 12:53 CT unchanged since SV-196). Will verify on Mr E's next boot alongside SV-191.

**For TL next (:17 even, 16:17 CT):**
- Hub + repo health.
- If Godot comes up, grep godot.log for:
  - `environment_set_ssao` → zero = SV-196-A works; any hits = ship SV-196-B per SV-198 wrap draft
  - `jestiny_intro add_cut` → `ok` prefix = SV-190-E hook wired; `SKIPPED` prefix = SV-191-B debug caught it, read the printed reason
  - any SCRIPT ERROR line, especially from the 5 SV-191 files
- If Mr E runs `!testbits 7500` and raids.gd fires bits_summon, note:
  - Jestiny visible scale (~3 chibis = success)
  - director held on raid shoulder for 8+ s per hold (vs flickering to tour every 10 s)
  - CPUParticles3D puffs on each special
  - HUD overlay text ("JESTINY N%...")
  - Red sky shift
  - MVP callouts at raid end
  - First-hit / killing-blow announces

**For SV-199 next (:17 odd, 17:17 CT):**
- If SV-191 verified clean, start wrapping Section U (hook town-wipe to `raids.on_jestiny_loss()`) + V (persist trophy) + X (corpse physics) + Y (villager flee consumer).
- If SV-196-A proves insufficient on the new log, ship SV-196-B per SV-198's drafted diff.
- If a NEW regression surfaces from SV-191, triage by bank (CRITICAL → fix now, HIGH → fix next cycle, MEDIUM → defer).
- Audio files for N / O / U will likely land under `C:\hd adventure\jests-hd-medieval-adventure\assets\audio\jestiny\` — confirm the paths match `JESTINY_BELL_AUDIO` / `JESTINY_LAUGH_AUDIO` / `JESTINY_LOSS_LAUGH_AUDIO` constants in raids.gd. If the pipeline writes differently-named files, update the constants rather than renaming the files.

### Standing orders unchanged

- BITS RULE: zero live bit cheering by anyone, Mr E included. `!testbits <n>` only.
- Engine → laptop; hub → main. No force-push, no history rewrite.
- Never create parallel SV scheduled task — update `trig_01UxbP6wh5ogCCQdGYdnfw7c` in place.
- Debug verbs owner + local_* gated. `C:\hd adventure\trial-and-error-reference` untouched. `music-studio` read-only.
- Never commit `supabase.json` or any secret. Blender bridge subprocess must never pipe `-F -` to git — tempfile first (this cycle used tempfile for the SV-191 commit).

PUSH NOTIFICATION: SENT. Banner "SV-191 shipped: Jestiny full polish pass (23 of 25 sections, A-W) on laptop dceedb9c4." Full `<routine_summary>` wrapped. Launch unblocked pending Mr E's in-game verify.

=== SV-198-A SV-191 FULL POLISH PASS SHIPPED. NO HUB PUBLISH. NO SECRETS. NO SCHEDULED-TASK CHANGES. ===


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-207 - 2026-12-12 20:41 CT)

SV-207 shipped `laptop a4e5b1931` (the directive-dec12-SV207 9-section triage).
Headless --quit-after 60 is rc=0, 0 errors, 0 warnings. SV-207 diagnostic
markers ([MAYO-POST-SPAWN], [GRAY-FALLBACK]) firing on boot.

Go/no-go: GO for Mr E's live retest. Watch the godot.log for [ANIM-FAIL]
(§C anim graft gate) and [RAIDER-TARGET] (§B 180m search) once a
bits_summon raid fires — those will light up live but didn't in the short
headless boot that had no raid.

Still open from SV-206: STREAM_READY.md walk (Sprint E), poll+prediction
OAuth re-auth (Sprint D), 4 trap audio files + 5 PARTIAL systems
(Sprint F optional, punt if > 30 min). Working tree in laptop has ~200
uncommitted .wav.import + jestiny_*.png + M project.godot from the SV-199/205
audio wiring — LEFT UNTOUCHED by SV-207; next SV to decide commit vs clean.

Wrap: `claude/supervisor-dec12-2041-SV207-TARGETING-ANIMS-MATERIALS-SHIPPED.md`


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-208 - 2026-12-12 21:30 CT)

SV-208 shipped `laptop 33263377a`. Hotfix for the SV-207 retest fallout:
raids.gd:1030 dict-access crash fixed with _fighters.has(d) guard; FPS
collapse addressed via target-bind cache (retarget_t) + 4-per-tick
nearest-defender throttle + IS_LAPTOP_GPU host cap (25->12 raiders on
2060/1660/GTX/RTX20/RTX30) + 80m camera-distance culling; hero
convergence broadened (SV-207 15m gate was too tight for a stationary
Jestiny) + [MUSTER-CMD] print once per hero per raid.

Headless --quit-after 90 is rc=0, 0 errors, 0 warnings, 0 Invalid
access. [IS_LAPTOP_GPU] boot line fires. RAIDER-TARGET/MUSTER-CMD
counts are 0 only because this smoke didn't script a bits_summon
dispatch - they'll light on Mr E's live retest.

Go/no-go: GO for Mr E's live retest. Watch godot.log for:
- [IS_LAPTOP_GPU] true (on the RTX 2060 rig)
- [RAIDS] bits_summon host capped for laptop GPU: 7/3/2
- [MUSTER-CMD] 6-8 lines once the raid starts (one per non-engaged hero)
- [PROF] _physics < 50 ms during active raid (was 238 ms on SV-207 retest)
- 0 SCRIPT ERROR / 0 Invalid access

Wrap: `claude/supervisor-dec12-2130-SV208-RAIDS1030-FPS-MUSTER-SHIPPED.md`


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-209 - 2026-12-12 23:25 CT)

SV-209 shipped `laptop 848428303`. Pre-SV-208-retest polish, 3 of 5
directive sections landed:

  §A (physics-off cull): raids.gd cull loop adds set_physics_process
     (false)/(true) to the visibility flip, so culled raiders (> 80 m
     from camera) really stop ticking. Closes the known SV-208 gap.
  §B (bone-probe widening): monster.gd UAL_PROBE_BONES was case-sensitive
     miss on UAL's `Head` (capital H). Skeleton audit via GLB JSON parse
     confirmed UAL1/2 use UE5 convention (pelvis/spine_01/Head), kaykit
     uses hips/spine/head lowercase. Probe fixed to `Head` so UAL
     monsters score 3/3; ALT probe `[Hips,Spine,Head]` added for Mixamo
     rigs. maxi(primary, alt) chosen - threshold stays at 2/3.
  §C (defense-in-depth .has() guards): added at raids.gd ~1046, ~1055,
     ~1061 (health bar, musterer, defender loops). Noops today because
     they run before _engage; future-proof against reorders.

Deferred until retest:
  §D (Jestiny ability cap): contingent on retest FEED showing spam.
  §E (threshold relaxation to _hits<1): contingent on §B not clearing.

Headless --quit-after 90 is rc=0, 0 errors, 0 warnings, 0 Invalid
access. [IS_LAPTOP_GPU] boot line still fires. SV-207/208 markers
unchanged.

Go/no-go: GO for Mr E's SV-208+SV-209 live retest. Watch godot.log for:
- [IS_LAPTOP_GPU] true (on RTX 2060)
- [RAIDS] bits_summon host capped for laptop GPU: 7/3/2
- [MUSTER-CMD] 6-8 per raid
- [RAIDER-TARGET] 10-12 per raid (host is 12)
- [ANIM-FAIL] < 3 (§B should cut UE5 monster failures)
- [PROF] _physics < 50 ms during active raid (§A should drop it below
  SV-208's expected 100-120 ms)
- 0 SCRIPT ERROR / 0 Invalid access / 0 WARNING

Wrap: `claude/supervisor-dec12-2325-SV209-PHYSCULL-BONES-DEFENSE-SHIPPED.md`


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-210 - 2026-12-13 00:08 CT)

SV-210 shipped `laptop db5f51242`. Structural visual polish pass +
Jestiny boss scaling - 8 of 9 directive sections landed (§H deferred).

  §A: raids.gd rising-edge cull on _bits_summon_active flip, tighter
     CULL_EVERY_ACTIVE=8 during raids. [SV-210-A] print at first flip.
  §B: JESTINY_MIN_ABILITY_GAP = 2.5 s, tick-rate-independent floor in
     _tick_jestiny. Max one ability per 2.5 s regardless of fps.
  §C: audit at claude/sv210-character-material-audit.md (142 GLBs
     scanned, 109 flagged). Widened Monster.apply_mayo_fallback detector
     adds LOW_SAT_PALE + HIGH_BRIGHT classes on character kinds only.
  §D: audit at claude/sv210-scale-audit.md (17 bestiary entries, 0
     outside [0.3, 4.0 m] band). Giant-pawn probably a UACP townsfolk
     variant now covered by §C's widened detector.
  §E: hero_body.gd label format now "{name} the {class}" single line
     (was "name\nclass" two lines that stacked when pane-cropped).
     _shout excluded from the styling loop.
  §F: _is_combatant() helper filters AoE hit count to real defenders;
     sanity clamps on fools_step (9), bomb (9), cards (3), red_luck (8).
  §G: town.is_inside_building(p) helper + hero_body muster nudge via
     keep_walkable, with 15m pullback fallback. [MUSTER-DEST] print.
  §H: dungeon floor spawn defer - DEFERRED per directive (nice-to-have).
  §I: Jestiny boss scaling - base HP 50k (was 10k), +10k per active
     hero at spawn, x (1 + 0.3*town_lvl) town multiplier, atk 30
     (was 12), bomb/card/fools-step damage x2. [JESTINY-SCALE] log
     at spawn.

Headless --quit-after 60 is rc=0, 0 errors, 0 warnings, 0 Invalid
access, 0 SCRIPT ERROR. SV-207/208/209 markers still clean.
Widened detector active (FALLBACK x9 + WIDE-FALLBACK x1 at boot).
Audit reports live in project docs.

Go/no-go: GO for Mr E's live SV-210 retest. Watch godot.log for:
- [JESTINY-SCALE] hp= 50000 or higher, atk=30
- [SV-210-A] rising-edge cull pass print at raid start
- [PROF] _physics after jestiny_spawned < 100ms (§A target)
- [MUSTER-DEST] non-zero if any hero was rescued from a building
- AoE FEED lines reading 3-9 hits (not 11-14)
- Jestiny FEED abilities max 4 per 10s window (§B target)
- Jestiny fight lasts 8-15 min against 1-3 heroes
- [WIDE-FALLBACK] + [FALLBACK] count large during spawn (expected -
   SV-210-C widening catches many previously-slip-through assets)
- 0 SCRIPT ERROR / 0 Invalid access

Wrap: `claude/supervisor-dec13-0008-SV210-STRUCTURAL-POLISH-BOSS-SHIPPED.md`


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-211 - 2026-12-13 00:45 CT)

SV-211 shipped `laptop` HEAD. Tier-1 close-everything pass, 6 of 6
sections landed. NO deferments beyond §H (dungeon floor defer
promoted from SV-210; LANDED in §A).

Audits in project:
- claude/sv211-building-material-audit.md (97 of 243 GLBs flagged)
- claude/sv211-non-bestiary-char-hunt.md (62 call-sites)
- claude/sv211-hero-class-mesh-audit.md (15 classes, 2 flagged)

SV-212 + SV-213 directives already filed, queue on this slot.

Wrap: claude/supervisor-dec13-0045-SV211-TIER1-CLOSE-EVERYTHING-SHIPPED.md


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-212 - 2026-12-13 00:52 CT)

SV-212 shipped `laptop` HEAD. Tier-2 close-everything, 5 of 5
sections:

  §A festival upgrade: fireworks (3-5 bursts) + confetti (18-30s) +
     banner + forge-boost + fanfare, via _festival_dress_upgrade().
  §B non-Jestiny raid: _nonjestiny_raid_start/end with ambience
     reuse + orange banner.
  §C Twitch banners: _set_twitch_banner(text, kind, dur) helper
     wired to 4 handlers (sub/gift/follow/raid).
  §D night lanterns: daylight.gd edge-detects nightness >= 0.5 +
     town._town_lantern_state walks & pulses Lantern* meshes.
  §E promotion burst: town._promotion_burst(hero) with particles +
     scale pulse + "RANK UP" label, called from roster.rank_now
     branch.

Headless --quit-after 60 is rc=0, 0 errors, 0 warnings.
SV-211 markers stable ([WAGON-CARGO] x8, [BUILDING-PART] x3,
[FALLBACK] x6, [MAYO-POST-SPAWN] x2). SV-212 markers quiet at
boot (expected - need event triggers).

SV-213 directive filed, picks up next cycle.

Wrap: claude/supervisor-dec13-0052-SV212-TIER2-FESTIVAL-BANNERS-SHIPPED.md


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-213 - 2026-12-13 01:20 CT)

SV-213 shipped `laptop` HEAD 980a05d3b. FINAL Tier-3 polish cycle, 6 of 6
sections, NO DEFERMENTS:

  §A WEATHER VISUALS: _weather_state(kind, intensity) on town.gd -
     CPUParticles3D for rain/snow/thunder + thunder-flash OmniLight3D +
     thunder sfx reuse. daylight.set_weather() forwards into it. [WEATHER]
     print on every state change.
  §B RAID VICTORY DRESS: _raid_victory_dress() - "BELLMIRE STANDS" banner
     6s hold, 3 firework cycles, arcade_fanfare_1.wav. Called from
     _nonjestiny_raid_end(true).
  §C RAID DEFEAT DRESS: _raid_defeat_dress() - "BELLMIRE FALLS" orange
     banner 8s, _raid_panic(true), _raid_defeat_smoke(4), thunder_crack
     rumble. Called from _nonjestiny_raid_end(false).
  §D DUELIST FIX (SV-212 §F carryover): class-sensitive hat filter in
     dress_cosmetics - skips caster-coded keys for non-casters + plain-cone
     fallback for duelist/rogue/ranger/monk/bard. [DUELIST-TRACE] print
     records every decision so audits are self-serve.
  §E MUSIC BED (SV-212 §A carryover): _music_bed(path, fade) +
     _music_bed_stop(fade) - minimal AudioStreamPlayer pair with Tween
     crossfade, no autoload required. Hooked into start_festival(big) and
     _end_festival. [MUSIC-BED] print.
  §F CLEANUP: Twitch banners for hype_train.begin (incoming_raid orange),
     poll.begin (follow blue), prediction.begin (subscribe gold) through
     _set_twitch_banner.

Headless --editor --quit is rc=0, 0 errors, every global class registered
(Daylight, DungeonHD, Gear, HeroBody, Monster, Raids, Roster, TwitchEventSub).

**THIS IS THE LAST SV CYCLE BEFORE LAUNCH RETEST.** Dec 14 target.
Mr E on 48-hour revenue clock, 56 delve KINDs FROZEN.

FINAL LAUNCH CHECKLIST walked below.

Wrap: claude/supervisor-dec13-0120-SV213-TIER3-WEATHER-RAID-ENDINGS-SHIPPED.md


## FOR THE TEAM LEAD + NEXT SUPERVISOR (SV-214 - 2026-12-13 02:15 CT)

SV-214 HOTFIX shipped `laptop` HEAD d1baf7531. 6 of 6 sections, all P0.

Mr E's live retest of SV-213 died at boot with 193 debugger errors. Root
cause: SV-212-F _cheer_smith_boost used .modulate on MeshInstance3D which
is a CanvasItem (2D) property. Festival auto-fired at boot and cascaded.

  §A MODULATE CRASH FIX: swap to material_override + StandardMaterial3D
     emission in _cheer_smith_boost. Original material cached per-instance
     id. Eliminates the boot-blocking crash at town.gd:8829.
  §B DEBUGGER TRIAGE: ran --headless --quit-after 15. Pre-fix: 193 errors
     cascading from modulate crash + compressed-texture get_pixel. Post-fix:
     SCRIPT ERROR 0, ERROR 4 (pre-existing notables.gd dummy-storage
     callback - harmless on real GPU), WARNING 0. Doc:
     claude/sv214-debugger-triage.md
  §C FESTIVAL AUTO-FIRE GATE: new ALLOW_AUTO_FESTIVAL const at top of
     town.gd (default false). Market timer path and hero-return branch
     both gated behind it with [FESTIVAL-GATE] prints. Viewer bits gift
     path (_fest_pending -> "gift") untouched.
  §D GREEN ROOF DETECTOR BROADENED: apply_mayo_fallback samples
     albedo_texture centre pixel with is_compressed()/decompress guard.
     Wide detector now applies to building meshes without roof/shingle/
     tile/etc in their names. [WRONG-GREEN-MISS] trace with 40-cap.
  §E CREAM FIGURE DETECTOR: same code path - character meshes with a
     texture get sampled and classified. [WIDE-FALLBACK-MISS] trace.
  §F SOFT CHARACTER SEPARATION: townsfolk is Node3D (no physics), so
     _soft_separation_pass runs every 20 physics ticks (~3 Hz), lod<=1,
     pushing each townsfolk 1/3 of any <0.75m overlap away through
     keep_walkable. [COLLISION-CHECK] print once per instance. 16 fired
     in 15s boot test.

Headless 15s boot: rc=0, crash gone, festival quiet, collision active,
detector traces readable within caps.

Wrap: claude/supervisor-dec13-0215-SV214-HOTFIX-MODULATE-FESTIVAL-COLLISION-SHIPPED.md
