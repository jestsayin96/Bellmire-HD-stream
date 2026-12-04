# MORALITY ICONS - alignment tiers and the jail cell (System 44)
Written 3 Dec 2026 (CT) by the ART firing. WORK_PLAN ART row said "crafting hub materials (System 26)", but that is already drawn
(MATERIAL_AND_RIVER_CATCH_ICONS.md, SMITHY_LADDER_ICONS.md). S276 (morality.gd) just landed five alignment tiers and a jail, with only a shadow_hall_sigil to show for it, so the run drew those.

A balance scale is the one subject: it tips and tarnishes with the score. Shadow = rusted iron, beam down on black stones. Shady = worn grey iron. Neutral = level bronze.
Good = bronze, tipped to the coin pan. Virtuous = bright brass, coins and a lit candle. Jail = stone cell, barred and padlocked with ball and chain; released = gate swung out, padlock on the floor.

generator: blender -b -noaudio -P tools/art/hubicons9.py -- <repo> icons|views [keys]
128px transparent, assets/icons/places/<key>.png and web/icons/places/<key>.png; 256px sources and contact sheet in renders/art/hub9_icons/.

| key | name | rim | opaque | subject fraction |
|---|---|---|---|---|
| align_shadow | Alignment: shadow | common | 0.194 | 0.122 |
| align_shady | Alignment: shady | common | 0.225 | 0.139 |
| align_neutral | Alignment: neutral | common | 0.235 | 0.142 |
| align_good | Alignment: good | uncommon | 0.223 | 0.134 |
| align_virtuous | Alignment: virtuous | rare | 0.202 | 0.122 |
| jail_locked | Jail cell, locked | common | 0.494 | 0.482 |
| jail_open | Jail cell, released | uncommon | 0.477 | 0.46 |

## Wiring (game build / hub)
Map snapshot field `alignment` (shadow|shady|neutral|good|virtuous) to icons/places/align_<tier>.png, and `jailed` (bool) to jail_locked / jail_open.
Fit: looked at from front, side and back (_views_front_side_back.png). First pass had near-white jail stone and thin bars; darkened and thickened after looking.
