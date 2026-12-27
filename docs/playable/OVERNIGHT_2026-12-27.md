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
- Tier pictures: `docs/fit_round_27dec/`.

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
