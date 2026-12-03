# ONRAMP / DEATH / DAILY ICONS - dropped bag, starter kit, check-in streak, errand board

Written 2 Dec 2026 (CT) by the ART firing. WORK_PLAN ART row said "crafting hub materials push (System 26)", but that is already drawn
(MATERIAL_AND_RIVER_CATCH_ICONS.md: 17 materials + 21 fish; SMITHY_LADDER_ICONS.md: smithy lv1-4; every recipe output is a weapon with an icon).
So the run took the next thing the game build is about to ship that a viewer will pay for or lose and that had no face: the GAME BUILD DIRECTIVE
items DROPBAG (System 19), STARTER KIT (System 14), DAILY CHECK-IN streak (System 22) and the ERRAND board (System 15).

## Where things are
    assets/icons/places/<key>.png   128px transparent (8 new)
    web/icons/places/<key>.png      same files (hub copy)
    renders/art/onramp_icons/       256px sources, _contact_sheet.png, _views_front_side_back.png, _report.json
    tools/art/onrampicons.py        generator: blender -b -noaudio -P onrampicons.py -- <repo> icons|views [keys]

| key | name | rarity rim | opaque | subject fraction |
|---|---|---|---|---|
| dropbag_fresh | Dropped Bag (yours) | uncommon | 0.21 | 0.129 |
| dropbag_open | Dropped Bag (open to all) | common | 0.198 | 0.135 |
| starter_kit | Starter Kit | common | 0.162 | 0.126 |
| starter_purse | Starter Purse | common | 0.175 | 0.087 |
| checkin_t1 | Check-in, day 1 | common | 0.195 | 0.104 |
| checkin_t2 | Check-in, a week | uncommon | 0.192 | 0.083 |
| checkin_t3 | Check-in, a season | rare | 0.15 | 0.098 |
| errand_board | Errand Board | common | 0.31 | 0.173 |

## Wear tracks state / count (rule 2)
* dropbag_fresh: upright sack, new rope cinched round the neck - the 1-hour owner window.
* dropbag_open: the same sack slumped, mouth gaping dark, rope loose on the ground, a hilt and cloth poking out, coins spilled - finders keepers.
* checkin_t1 one notch on a squat tally post; t2 seven notched sticks tied in a bundle; t3 a sealed ledger with ribbon, clasp and a coin stack.
  Intended mapping for the streak multiplier: t1 = day 1-2, t2 = a week, t3 = a season (game build picks the thresholds).
* starter_kit / starter_purse: a plank with a plain short sword, folded tunic and a small purse; the purse alone. Plain, small, said plain.

## Checks
* every PNG asserted when rendered AND re-opened from BOTH output dirs: 128x128, opaque > 0.04, border alpha < 0.02 (16/16 files).
* span gate > 0.6 of frame; SUBJECT gate (plinth hidden) > 0.05. First pass FAILED checkin_t1 (a thin stake, subject 0.043); rebuilt as a squat post, now 0.104.
* LOOKED at the contact sheet and front/side/back of the four worst cases. First look caught: both bags read as gourds/pots, the open bag's mouth was
  hidden under its own rim, the ledger read as a plain box. Rebuilt as tapered sacks with a gathered neck, open mouth raised above the rim, gold clasp and plate.

## Honest limits
Icons are rig-lit 3/4 views, not worn models. The sack neck frill reads slightly bell-like at 64px. The dropped bag has NO world mesh yet - this is the
hub/chat icon only; a ground mesh for the death spot is the next art job once dropbag.gd names its states.

## Wiring the game / hub must do (not art)
* hub PLACE_ICONS map: add the 8 keys above (web/icons/places/ already holds the PNGs; republish web/).
* game build: dropbag.gd state -> `dropbag_fresh` while inside the owner window, `dropbag_open` after; checkin streak -> `checkin_t1..t3`.
