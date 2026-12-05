# SCOUT ICONS (System 27) - Icons-12

Generator: tools/art/hubicons13.py. Run: blender -b -noaudio -P tools/art/hubicons13.py -- <repo> icons|views [keys]

9 icons, 128px (256px masters in renders/art/hub13_icons/), one per scout.gd REGIONS entry plus a lost-scout icon.
Outputs: assets/icons/scout/<key>.png and web/icons/scout/<key>.png (hub copy).

| key | region | danger | rim |
|---|---|---|---|
| scout_ridgeline | the Ridgeline | 1 | common |
| scout_old_road | the Old Road | 1 | common |
| scout_pine_hollow | Pine Hollow | 1 | common |
| scout_crag_pass | the Crag Pass | 2 | uncommon |
| scout_mire_edge | the Mire Edge | 2 | uncommon |
| scout_burnt_wood | the Burnt Wood | 2 | uncommon |
| scout_scar_approach | the Scar Approach | 3 | rare |
| scout_broken_tower | the Broken Tower | 3 | rare |
| scout_lost | scout lost (5% LOST_CHANCE) | - | common |

Wear rule: wear tracks danger. Danger 1 is green grass, a milestone, living pines. Danger 2 is bare rock, black water, charred trunks. Danger 3 is split glowing ground, spikes, bone, a roofless tower. Plainness: no figures, only the ground and what is left on it.

Proof: every icon passed opaque > 4%, empty border, span > 0.6 of frame, subject-without-plinth > 5%. Front/side/back views rendered and looked at for the worst cases (scar approach, burnt wood, broken tower, mire edge, lost).

Existing scout_ready / scout_away / scout_back (hub4_icons) are unchanged.

WIRING (game build / hub): scout.gd report dict has `region` id; map `scout_<region id>` to the icon, and `scout_lost` when report.lost. Hub: web/icons/scout/ is new, add to the publish tree (icons/ from origin/main:web/icons picks it up once merged).
