# SV / TL Autonomous Iteration Playbook

Written SV-171 (11 Dec ~03:00 CT) when Mr. E went to bed with the
mandate: "Continue polishing and fixing the game. You guys have all
the assets. You guys are able to launch Godot. I don't understand
why I need to be doing this to begin with."

Translation: stop asking Mr. E to test every change. Ship, launch
Godot yourself, capture data, iterate.

## Launching Godot without Mr. E

From the Blender bridge subprocess:

```python
import subprocess
# First confirm Godot isn't already running
r = subprocess.run(["tasklist", "/FI", "IMAGENAME eq Godot*"],
                   capture_output=True, text=True, shell=True)
# ... if already running, DON'T launch another; use the one running

# Launch game directly (not the editor) - console version pipes stdout
p = subprocess.Popen([
    r"C:\hd adventure\Godot_v4.7.2-stable_win64_console.exe",
    "--path", r"C:\hd adventure\jests-hd-medieval-adventure",
    "res://Town.tscn",  # main scene, no editor
], stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
   text=True, bufsize=1)
# Game window opens on Mr. E's screen. He's asleep; no problem.
```

## Capturing PROF/FPS data

Read stdout for ~30 seconds. Skip first ~15 seconds (startup noise).
Parse:
- `Project FPS: N (N.NN mspf)` — once per second
- `[ECO-DIAG] N _process calls over N.NNs real; clock +N.NNNN ...` — per 5 sec
- `[PROF] _process=N.Nms _physics=N.Nms draw_calls=N prims=N vram=NMiB nodes=N`

Compute average FPS and average `_process` across the window. Append
to `docs/FPS_BASELINE.md` with the commit hash and the change label.

## Killing Godot

```python
subprocess.run(["taskkill", "/T", "/PID", str(p.pid), "/F"],
               capture_output=True, text=True, shell=True)
```

`/T` kills the whole child tree. Console Godot spawns the game as a
child; without `/T` you'll leak the child.

## Taking screenshots for visual comparison

```python
from PIL import ImageGrab  # Pillow installed in Blender's python
img = ImageGrab.grab()
img.save(r"C:\hd adventure\bellmire-sup\docs\fps\sv-NNN-label.png")
```

Commit screenshots to `docs/fps/` so Mr. E can scroll through them in
the morning and see the visual progression.

## The iteration loop (what SV + TL alternate on)

Each cycle:
1. Normal hourly duties (bridge check, pushes, hub HTTP). Never drop.
2. `git pull` on both worktrees (the other agent may have pushed).
3. Pick ONE optimization target from the roadmap (see below).
4. Apply the change. Commit with format
   `SV-NNN T<N> <summary> (FPS before=X after=Y)`.
5. Push both branches.
6. Launch Godot per playbook. Collect 30 sec of PROF data.
7. Parse average FPS + `_process`. Append to `docs/FPS_BASELINE.md`.
8. If regressed, revert in a NEW commit. Push.
9. If improved, leave it in. Next cycle picks next target.
10. Kill Godot cleanly.
11. PushNotification ONLY when:
    - Crossed 45 / 50 / 60 FPS milestone.
    - Stuck for 3+ cycles with no progress.
    - Introduced a visible regression (screenshot evidence).
    - Game is watchable, ready to stream.

## Targets in priority order (SV + TL coordinate via WORK_PLAN.md
`FOR THE TEAM LEAD` and `FOR THE SUPERVISOR` sections — claim your
target there before starting so the other agent picks a different one)

Based on Mr. E's Script Profiler export (SV-171 night):

### T1. ChronicleScroll decoration cache  [LOW RISK, LIKELY FIRST]
Cache the parchment-frame `_draw` output (functions `_finial`,
`_dowel`, `_town_band`, `_foxing`, `_fibre`, `_header` in
`scripts/feed_hud.gd`) to a StyleBox or a one-time-rendered
SubViewport texture. Redraws on layout change only.
Expected: ~2-3 ms/frame.

### T2. HudDock.spot rate-limit  [MEDIUM RISK — don't break 4-pane layout]
If it's recalculating positions every frame when panes only move on
layout events, gate behind a dirty flag or 10 Hz cadence.
Scripts: `scripts/hud_dock.gd` (search `func spot`).
Expected: ~3-5 ms/frame.

### T3. off_wagons skip-when-still  [LOW RISK]
In `townsfolk._physics_process` around line 1013, skip the wagon
query if `_vs < 0.01` (townsfolk is stationary).
Expected: ~1-2 ms/frame.

### T4. river_dist / road_dist caching  [MEDIUM RISK — invalidation]
These spatial queries are called per route-plan. Cache per-chunk
or per-destination with a mtime-like invalidation on terrain change.
Expected: ~1-2 ms/frame.

### T5. ChronicleScroll per-function fold-in  [LOW RISK, MILD WIN]
The 5 decoration functions could become one combined `_draw` call.
Reduces per-call overhead.

### T6. mesh_lod threshold audit  [LOW RISK, VISUAL TRADE]
If `threshold_pixels=4.0` is too aggressive and bodies pop, try 6.0
or 8.0; compare FPS cost. Current 4.0 keeps distant bodies detailed.

Stacked expected: T1+T2+T3 = ~6-10 ms/frame = FPS mid-40s to low-50s.
T4+T6 pushes toward 55-60. Beyond that, need to examine townsfolk
per-entity costs more deeply.

## Ground rules

- **Measure before and after.** Never ship an "FPS fix" you didn't
  measure. If the FPS didn't improve, revert — don't argue with the
  profiler.
- **One change per measurement.** Don't stack changes without
  measuring each.
- **Keep gameplay intact.** Don't change what the game IS, only how it
  renders/computes. If a change breaks gameplay, revert.
- **If both SV and TL hit the same file, second one sees merge
  conflict — pull first, rebase your change, retry.**
- **Mr. E's screenshot test is the truth.** PROF numbers are a proxy.
  If PROF says +5 FPS but the screenshot still looks bad, the fix is
  incomplete.

## Sacred HARD RULES (never break, even autonomously)

- No force-push, no history rewrite, no branch delete.
- No touching `C:\hd adventure\trial-and-error-reference`.
- No touching `C:\Users\Jestsayin96\Project1\` siblings (other worktrees).
- No chatty test while Mr. E is live on stream.
- No ask-Mr.-E for approvals except for material milestones or
  blockers.
- Kill the Godot you launched before ending the cycle. Never leave a
  stray Godot for the next cycle to deal with.
