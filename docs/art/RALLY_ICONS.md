# RALLY ICONS - community boss raid (System 23): called / in the fight / won / lost

Written 2 Dec 2026 (CT) by the ART firing. WORK_PLAN ART row said "crafting hub materials (System 26)" then "inn icons", but both are already drawn
(MATERIAL_AND_RIVER_CATCH_ICONS.md, SMITHY_LADDER_ICONS.md; inn_room_t1-t4 in places/). The remaining hub panel with words and no picture is the
RALLY (hub_rally_text, System 23), so the run took that.

## Where things are
    assets/icons/places/rally_*.png   128px transparent (4 new)
    web/icons/places/rally_*.png      same files (hub copy)
    renders/art/hub5_icons/           256px sources, _contact_sheet.png, _views_front_side_back.png, _report.json
    tools/art/hubicons5.py            generator: blender -b -noaudio -P hubicons5.py -- <repo> icons|views [keys]

| key | name | rim | opaque | subject fraction |
|---|---|---|---|---|
| rally_called | Rally called | uncommon | 0.254 | 0.236 |
| rally_fighting | Rally in the fight | common | 0.224 | 0.152 |
| rally_won | Rally won | rare | 0.19 | 0.151 |
| rally_lost | Rally lost | common | 0.206 | 0.135 |

## Wear tracks state (rule 2)
* called: whole crimson banner on a gilt-topped pole, shields stacked, a bronze horn on the ground - people gathering.
* fighting: pole short, banner torn and hanging in strips, a shield gashed by claws, spears leaning, scorched ground.
* won: banner whole again, planted on a cairn, an oak chest and coins at its foot (rare rim).
* lost: pole SNAPPED to a splintered stump, banner trodden into the mud, a broken shield and spear.

## Checks
Every render asserted for blank and clipped border (256 and 128). Subject-without-plinth gate (the plinth alone passes a blank check).
Front/side/back sheet looked at. First rally_lost was a flat pile (subject 0.081); rebuilt with an upright stump and draped banner (0.135).
Re-opened all 8 shipped PNGs (assets + web) with a raw PNG reader: opaque > 0.04, border alpha < 5.

## Wiring for the game build / hub
Hub: show rally_called when a raid is announced, rally_fighting during the fight, rally_won / rally_lost after. Key = places/<key>.png.
