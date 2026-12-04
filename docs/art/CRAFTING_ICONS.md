# Crafting icons (System 26) - Icons-11

15 icons, 128px RGBA, generator `tools/art/hubicons12.py`. Written to `assets/icons/crafting/` and `web/icons/crafting/`.

**Counters (5)** match `crafting.gd` COUNTERS: `craft_forge`, `craft_armour`, `craft_brew`, `craft_oil`, `craft_repair`.
**Craft level ladder (10)** matches `crafting.gd` LEVELS [0,5,15,30,50,80,120,170,230,300]: `craft_level_0` .. `craft_level_9`.

Wear rule: level 0 is a scorched stump and a chipped hammer. Levels 2-3 a plank bench. Levels 4-6 an iron anvil on an oak block (ring-banded). Levels 7-9 a steel anvil on cut stone, with a tool rack; 8 gains brass trim and a hot ingot; 9 a banner and a brass medal. Rim colour tracks rarity.

Fit proof: each icon rendered 256 then downsampled; asserts opaque >4%, border alpha <0.02, subject span >0.6, subject-without-plinth >5%. Front/side/back renders of forge, repair, level 0, level 9 in `renders/art/hub12_icons/_views_front_side_back.png`; contact sheet `_contact_sheet.png`.

Wiring (game build / hub): hub craft panel should show `icons/crafting/craft_<counter>.png` per counter and `craft_level_<craft_level>.png` from snapshot `craft_level`. Not wired by art.
