# Master brief report (Dec 15-16 2026)

All 22 items are worked through. Nothing was pushed. Per-item commit ids and screenshot names are in
`docs/MASTER_BRIEF_CHECKLIST.md`; screenshots are under `renders/` (not committed).

**How things were checked:** *eye* = I looked at a screenshot. *log* = numbers or log lines only.
Most checks used stills driven by test scripts, so smoothness of motion was mostly **not** judged by eye.

## Needs you

1. **Realistic townsfolk flag.** `UNIVERSAL_TOWNSFOLK := false` in `scripts/townsfolk.gd`. To look first without
   flipping it, run with the environment variable `UBC_ON=1`.
2. **Villager scale.** At the game camera the realistic villager reads small beside the chibi heroes
   (`renders/ubc/7_hero_zoomed.png` against `7b_hero_zoomed_villager_x125.png`). Keep 100% or go to 125%?
3. **Outfits Source purchase** ($15-20, 12 outfits). Not needed for what is built: two outfits and three
   Peasant colourways cover the eight trades. It buys variety.
4. **Dragon / Dragon_Evolved:** boss or scenery. Still out.
5. **Design choices I made that you may want to reverse:**
   - At most 4 town speech bubbles, 14 m apart, none past 75 m (the crier is exempt).
   - Only the crier still throws both arms up when barking.
   - Smaller sceptre warhammer; mage tier-5 staff leans out; armourer's rack moved.
   - River redone; animals and the sawmill herd kept out of the water.
   - The raid shockwave is now the project's own shader.
6. **Data changes for the Fixer:** `docs/LAYOUT_AUDIT_FOR_FIXER.md` (b031 and b035 against road_006).
7. **Commits to push:** everything after `9856f741` on `laptop`, one or a few per item. They contain no asset-pack
   files. The Universal Base files remain in `assets/local_only/`, so on a fresh clone the flag does nothing.

## Bugs found and fixed along the way

- Hit effects (critical hit, ground slam, parry and others) burst at the middle of town, not on their target.
  This was the white hex flash.
- Snow and storm particles had no shape and were invisible. The raid shockwave never ran.
- Townsfolk had none of their trade animations and stood idle at work.
- Most new Quaternius monsters rendered as one flat colour.
- Jogging heroes skated. Lanterns in the left hand were upside down.

## Done, by item

| Items | Outcome | Checked |
|---|---|---|
| A1-A6 realistic townsfolk | 8 trades, man and woman, tools in hand; off by default | eye + log |
| B7-B9 gear | shields, staffs, ribbons, lanterns, mugs, armourer's rack | eye |
| C10-C12 animations | 5 hero classes, all 78 monster types, townsfolk and wildlife | eye on stills + log |
| D13-D15 spells and events | 9 spells, 32 effect scenes, weather, festival, fire, lava, gate, loot, floor 30 | eye |
| E16 labels | bubbles, damage numbers, status words, corpses | eye |
| F17-F18 water and grass | new river shader; grass costs about 0.4 ms | eye + log |
| G19-G21 layout | 125 buildings, 24 sites; 3 trees cleared from tracks | log + eye |
| H22 soak | 8 minutes: no script errors | log |

## Frame rate

- Soak run, flag off, editor also open: median 63, 10th percentile 53, lowest 29 (456 samples).
- Realistic bodies, synthetic walking crowd: 10 villagers 75 fps (KayKit 82); 130 villagers 53 (KayKit 66);
  none 82. The live town with its 25 eligible people switched: 84 against 86.

## Not verified or left open

- **Not judged in motion:** the jog fix, monster walk and attack, work animations, effect stutter.
- **Raids:** only confirmed to spawn; with no heroes present the forced raid ended at once.
- **Sounds, stream-camera panes, label flicker, cosmetic hats and cloaks, town gate tier swap:** not checked.
- First use of an effect can stall up to about 0.2 s (shader compile).
- KayKit walk clips cover about 0.67 m/s against the 0.8 the code assumes, so walkers slide a little.
- In Cheer, the custom-model staffs still turn head-down for about a second.
- Toon grass grows on dirt tracks outside the walls; flowers dot the Logistics Hub yard.
- Status words in a very tight party can still touch.
- The log shows invalid-UID warnings from the BinbunVFX scenes (they load by path) and a navmesh leak at exit.

## Housekeeping

- The git index in this folder was stale at the start and showed 129 false deletions. I backed it up and reset
  the index only.
- `project.godot` has a one-line reorder made by the editor. Left uncommitted.
- Your Godot editor was open throughout and holds older copies of scripts. If it offers to reload changed files,
  reload; do not save over them.
