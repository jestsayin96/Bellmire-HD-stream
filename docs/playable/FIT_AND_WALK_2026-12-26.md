# Armour fit, walkability, controller (26 Dec)

A is largely done, B is part done, C is built and tested with made-up controller events (27 Dec).

No playtest job was running or had left a commit or file when this began, so nothing was waited on.

## A. Armour and equipment fit

Test: `tools/_fit_test.gd` (394 cases; idle, walk, run, attack, cast, block, sit, hit and others; both sexes).
Numbers are in `docs/fit_round_26dec/fit_before.json` and `fit_after.json`.

| | before | after |
|---|---|---|
| failing cases | 44 | 22 |
| body points poking through | 14,152 | 90 |

Fixed:
- Helmets, hats and hoods sat 5 cm out on women (the sizing read the stored mesh, not the skinned one).
- Boots and thighs came through the robe skirts of the six robed classes.
- Golden dagger was held 86 degrees off.
- Cream mantle on the necromancer: clears the tunic, and the cloak clears the mantle.
- Spellbooks were large and pink: now hand sized and leather bound.
- Hand-made axe, hammer and long sword were plain white in the game.

Pictures: one motion sheet per class and sex, plus `me.jpg`, in `docs/fit_round_26dec/`.
Sheets are per class, not the "worst 30 cases" list. All except knight, warden and barbarian (male)
were rendered before the weapon colour fix.

Still wrong:
- 12 robed-caster cases: 1-4 cm of boot or thigh in one pose each, and the skirt stretches in the block crouch.
- 9 women in plate, tiers 3-5: 3 cm of sleeve through the upper-arm plate in the swing.
- One banner floats 4 cm in the block pose.
- Robed casters' armour tiers still look nearly alike (not started).
- The test does not measure the cloak, which is drawn by a shader. Judged by eye only.
- Sunk-into-body points are not counted separately.
- Back-slung and hip items were not checked beyond the quiver and by the existing gap test.

## B. Walkability

Widths used: player body 0.6 m across, NPC routes keep 0.5 m from walls; minimum 1.2 m for one
person, 2.0 m for two to pass. Audit tool: `tools/_walk_audit.gd`.

Cause found: a prop's solid box was its whole outline, so tree canopies and eaves were invisible walls.
Now only the bottom 2 m counts. Road pinched under 2 m went from 24 m to 16 m, under 1.2 m from 17 m to 7 m.

Also fixed: a crate or barrel can no longer stand on a doorstep (one did).

Last run, 162 places: 1 cannot be walked up to, 1 has less than 1.2 m, and the player body reached
all 162 along the game's own routes (within 2.5 m). The earlier "6 landmarks blocked" was a fault in
my audit (it aimed at the middle of each building), not in the town.

Still there:
- The front of the chapel (53.5, -22) is shut in at player width.
- The tavern door (-52, -14) is under 1.2 m because of the outdoor seating. It can be walked.
- Roads: houses stand on two far farm roads (-68, 222) and (220, 68). Buildings were not moved.
- Roads: a wall section crosses one road at (-132, -92).
- Roads: pines and bushes pinch the west road around (-175, 75) to (-158, 103) and a few other spots.
  I tried a placement rule for this; it changed nothing, so I removed it.
- Townsfolk: of 66 watched for 90 s, 4 stood inside a solid box (some are sitting) and 3 were stuck.
  Not investigated. Heroes and townsfolk were watched, not sent on every route.
- Gate crossing and the dungeon, arena and training areas had no separate walk-through beyond the above.

## C. Controller support

Built. Godot saw **no real controller** during testing, so everything was tested with made-up gamepad
events (`tools/_play_pad_test.gd`, all checks pass). It has not been held in a hand.

| Control | Does |
|---|---|
| Left stick | move; a small tilt walks |
| Right stick | camera |
| D-pad up / down | zoom (in a menu: choose a row) |
| LB | next target |
| RT | attack (picks a target if there is none) |
| X, Y, B, RB | abilities 1 to 4 |
| LT + X | ability 5 (potion) |
| A | talk, shop, inn, bank, jobs; in a menu: pick |
| B | leave a menu |
| View | clear target |
| Start | show or hide the help |

Deadzone 0.22 on both sticks. Prompts, hotbar labels, help text and menu rows switch to controller names
on the last input used and back again on a key or mouse. Keyboard and mouse are unchanged.

## Unproven

- Nothing here was played by hand with keyboard and mouse.
- Heroes in the live fight views were not rechecked; they use the same body code.
- Gates and fences: the walk test was re-run after the solid-box change (547 fence tries, none walked through; 38 houses, none entered).

## Commits and push

The fit and walk commits were already pushed at 5:07 p.m. on 26 Dec (not by me). Unpushed now: 3 commits, the
controller work and this report. I have pushed nothing.

Safety checks: added files are play mode scripts, `PLAY.bat`, test tools and our own renders and JSON.
No risky filenames, no token or password words in added lines, nothing from `assets/local_only` tracked.
**Verdict: safe to push.**
