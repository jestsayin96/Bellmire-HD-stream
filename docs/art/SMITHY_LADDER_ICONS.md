# SMITHY LADDER ICONS - levels 1 to 4 (System 26 / 41, the crafting hub)

Written 2 Dec 2026 by the ART firing. WORK_PLAN's ART row: "Crafting hub materials push". The 17 material icons and 21 fishing
icons were already drawn (MATERIAL_AND_RIVER_CATCH_ICONS.md), and every recipe output is a weapon that already has an icon. The gap
that was left: the SMITHY is the one shop with a level of its own (economy.gd `SHOP_MAX_LEVEL := 4`, viewers raise it), and
data/recipes.json gates all 57 recipes on `smithy_level` 1 (14), 3 (16) or 4 (27). The hub had no picture of what level 4 is.

## Where things are
    assets/icons/places/smithy_lv1..lv4.png   128px transparent
    web/icons/places/smithy_lv1..lv4.png      same files (hub copy)
    renders/art/smithy_icons/                 256px sources, _tiers_side_by_side.png, _views_front_side_back.png, _report.json
    tools/art/smithyicons.py                  generator: blender -b -noaudio -P smithyicons.py -- <repo> icons|views [keys]

Keys: `smithy_lv1` .. `smithy_lv4`. Plinth rim is the rarity as on every other icon (lv1 iron, lv2 bronze, lv3 silver, lv4 gold).

## Wear tracks the level (rule 2)
| level | what you see |
|---|---|
| 1 | a screen of mismatched, patched boards; a stump with a lump of iron on it; fieldstones round a few coals; a bucket |
| 2 | clay hearth with a hood and a stub chimney; anvil on a timber block; barrel of water; a peg board of tongs; ore and logs |
| 3 | squared-stone forge, masonry hood and tall flue; anvil on a stone-footed block; trough; tool rack; iron bar; charcoal |
| 4 | cut-stone courses, banded flue with an iron cap; great steel anvil on a banded block; finished blades on the rack; steel ingots; banded quench tub; a lamp |

## Checks
* all four re-opened from BOTH output dirs: 128x128, opaque 0.265-0.299, border alpha 0.000 (< 0.02 required).
* span gate (>0.6 of frame) and SUBJECT gate (plinth hidden, subject > 0.05): all four pass, subject 0.26-0.28.
* FIT: rendered front, side and back on the plinth (_views_front_side_back.png, rows top to bottom lv4, lv3, lv2, lv1) and the
  four tiers side by side (_tiers_side_by_side.png). Looked at. Worst case is lv1 from the back, where the board screen hides the
  hearth - that is what a patched yard looks like from behind. First pass blew the stone to white under the sun (lv3 and lv4 read as
  paper); stone colours were darkened and the content shrunk toward the plinth (GROW) before this commit.
* Front is -Y in Blender (= +Z in the game).

## Wiring the game / hub must do (art does not touch .gd or app.js)
* HUB: the Smithy card in snapshot_pub.gd already carries `level` (1..4): show `icons/places/smithy_lv<level>.png`. A recipe row with
  `smithy_level` N can show the same icon as its "needs" cue.
