# Overnight work, 27 Dec

A shutdown is scheduled for 3:00 a.m. (set earlier at Mr E's request). Work stops cleanly before it.

## 1. Armour fit (done, small leftovers)

- Robed casters now change shape at each tier: hem trim (leather, silver, white, gold, glowing), shoulder
  cape from tier 2 growing to tier 5, standing collar from tier 3, shoulder guards at 4, spikes at 5, tunic and
  hat follow the robe colour. Dye now reaches tier 1+ robes (it did not before).
- Found: my earlier robe fix only reached tier 0. The tier 1-5 skirts were never measured. Both fixed.
- Women's sleeves no longer come through the upper-arm plate. Banner moved closer to the back.
- Mage at every tier: poking points 51 before the skirt changes, 4 after (1.5 to 1.7 cm).
- Still "failing" by the test's own limit: robe cloth stretches in the crouched block pose (4 to 5 times).
  One helm (woman paladin, tier 3) reads 4.4 cm from the head in the walk.
- Pictures: `docs/fit_round_27dec/` (54 motion sheets: all 15 classes, both bodies, tier 3; robed classes also 1 and 5).
  I checked the front views of all of them; I did not inspect every motion frame.
- Numbers. Last round, full test: 394 cases, 22 failing, 90 poking points. Tonight, armour cases only (180, now
  including the tier robes): 61 failing, 18 poking points, before the last male-boot tweak. The 61 are mostly the
  robe stretch limit. The full 394-case test was not re-run, so there is no like-for-like final figure.

## 2. Walking (partly)

| | before | after |
|---|---|---|
| road points under 2 m wide | 16 | 9 |
| road points under 1.2 m | 7 | 6 |
| places blocked / tight | 1 / 1 | 1 / 1 |
| townsfolk stuck 6 s or more | not measured | 0 (of 65 watched) |
| routes failed | 0 | 0 |

- 12 pines, bushes and boxes standing on roads are removed. Gap fillers no longer go beside doors or roads.
  A tavern table near the door is gone, and the steps at building doors stay open.
- Not fixed: the chapel front test point (a 1.5 m object built into the chapel stands on it) and the tavern
  door, still tight.
- Not fixed: two cottages at (-67, 222) and (221, 65) sit on footpaths. Moving a house moves its door and
  townsfolk spots, so that is Mr E's call.
- Not fixed: one farm footpath runs into the town wall at (-132, -92).
- The old "stuck" count (8) counted any 2-second pause, so it is not comparable with the new one.

## 3. Abilities (done; balance not tuned)

- 2 new abilities for each of the 15 classes. Table and veto instructions: `NEW_ABILITIES_2026-12-27.md`.
  To veto one, add its id to `"vetoed"` in `data/abilities.json`.
- Cooldowns only. Stat rolls unchanged. Effect leaves from the casting hand. Icons are two-letter placeholders
  in the data; the hotbar shows names.
- Hotbar: 1-7 on keys; X, Y, B, RB, LT+X, LT+Y, LT+B on a controller.
- Test: AI heroes fired 60 of 60 with their effect, and the AI's own chooser reached 60 of 60. Play mode
  used 60 of 60 with 0 script errors.
- Fixed on the way: in play mode, a change of calling rebuilt the body and the game kept the old one.
- Unproven: AI heroes now have up to four abilities, so dungeon damage output is higher than before. Not tuned.
- The hub Skills tab reads its own copy: it shows the new ones only after a hub deploy.

## 4. Combat leftovers (done)

- Town raids: a blow now has a 0.35 s wind-up and needs a clear line (after 3 s blocked it swings anyway, so no
  stand-off). A test raid landed 38 wound-up blows with 0 script errors.
- Rally: heroes turn to the beast before striking and keep facing it. Turned away: 1, 0, 0, 0 in the last checks
  (2 or 3 of 4 before the second fix).
- Floor 25 (test party, 4 runs): 3 cleared, 1 fled, nobody dead. Round five had 2 of 5.
- Floor 50 (level 30): 2 runs finished, both fled, nobody dead; the run hit the 10 minute limit. Round five had 0 of 5.
  Small samples; nothing retuned.
- `Parameter "material" is null`: 2 lines, only in headless test runs (the engine's dummy renderer), printed while
  the town loads. None in windowed runs. Not traced to a particular object and not changed.

## 5. Dungeon as a one-person party (not done)

Not started: it could not be built and tested safely before the 3 a.m. shutdown. No switch, no partial code.

## 7. Ignore rules (done)

Added to `.gitignore`: `_shots*/`, `_w/`, `claude/`, `.claude/`, `debug/`, `map_live.json`, `runtime_*`,
`assets/quat_monsters*.zip`. None of these held a tracked file.
Proposed only: `renders/` (6499 untracked beside 2199 tracked files, so a blanket rule would hide new evidence).
Left alone: the untracked files under `assets/`, `fx/`, `tools/`, `scripts/` and `docs/`, including `.uid` files.

## 6. Performance (measured; nothing fixed)

One view, 4 minutes each (not 5: the first 5 minute runs were cut off by their own time limit and gave nothing).
**OBS was not running**, so these are without it. 0 script errors.

| | average fps | 1% low | worst frame | memory | video memory | draw calls |
|---|---|---|---|---|---|---|
| town | 86.3 | 36.0 | 319 ms | 1147 MB | 5906 MB | about 3000 |
| fights | 98.1 | 39.2 | 182 ms | 1160 MB | 5911 MB | about 2400 |

- The weak point is the 1% low and the single long frames, not the average.
- No fix applied: I did not profile down to a cause, and there was no time to prove a change before shutdown.
- No earlier measurement by this same test exists, so I cannot say whether tonight's changes moved it.

## Finish

- Exe: exported to `builds/BellmireHD_test27/` (your old build untouched). It started in play mode on practice
  data and ran 80 s with 0 script errors. It was not played by hand.
- Commits: all on `laptop`, none pushed (count: `git log --oneline origin/laptop..laptop`, 9 including this correction).
  Your earlier 3 commits are already on `origin/laptop`.
- Push checks (27 Dec, on every unpushed commit; pack files: none added): no risky file names, no token or password words in the diff.
  **Verdict: safe to push.** Nothing was pushed.
- Unproven: no real controller, no human play of the new abilities, dungeon balance with more abilities.
