# PET ICONS - the 36 pets people buy get a face (2 Dec 2026)

`items.json` cosmetics `kind: pet` = 36 named pets, bought with coins, and none had a picture.
Generator `tools/art/peticons.py` renders each pet's own GLB (assets/animals, Quaternius, commercial use OK).

    species   from the pet's `model` (10 bodies: Corgi Pug Duck Red Pig Sheep Horse Cow Llama)
    size      from the NAME: pup/cub/cria/duckling/foal/colt/calf/lamb/piglet/shoat/heifer small (0.74),
              ox/sow/boar/ram/carthorse/mare/full-grown/stout... large (1.0), the rest 0.88
    plinth    rim metal from COST quartile: iron, bronze, silver, gold
    view      3/4 front, front = -Y after glTF import (confirmed on front/side/back sheet)

Outputs: assets/icons/pets/<key>.png and web/icons/pets/<key>.png (128px, transparent), renders/art/pet_icons/
(_sheet_36.png contact sheet, _views_front_side_back.png fit proof, _report.json, 256px masters).

Checks: every render asserts opaque >4% and a clear 1px border (36/36 pass, 0 blind). Looked at the 36 sheet and the
front/side/back sheet. Worst case: llama/foal are thin-legged and small in the frame; still readable.
Known limit: same-species pets of the same size differ only by plinth rim (e.g. ox vs bullock).

WIRING (game build/hub, not art): hub ITEM_ICONS-style map `pet_<x>` -> web/icons/pets/pet_<x>.png; keys equal items.json keys.
