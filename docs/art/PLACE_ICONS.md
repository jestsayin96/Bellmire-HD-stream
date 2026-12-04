# Place icons — Bank, Inn room tiers, Shadow Hall sigil

**Filed:** 2 Dec 2026 CT, art lane. **Generator:** `tools/art/placeicons.py` (framework of `matfishicons.py`). BLENDER_EEVEE, Blender 5.2.3.
Assigned by the supervisor note in WORK_PLAN (ART: Bank tile, 4 Inn room tiers, Shadow Hall sigil). 128 px transparent PNGs.

| key | what it shows | rarity rim | path |
|---|---|---|---|
| bank | plain stone counter-house, barred window, iron-banded door, strongbox, coin stacks | rare | places/bank.png |
| inn_room_t1 | straw pallet on the floor, a peg and a cloak | common | places/inn_room_t1.png |
| inn_room_t2 | plank cot, wool blanket, small chest | uncommon | places/inn_room_t2.png |
| inn_room_t3 | framed bed, linen, coverlet, locked chest, stool and candle | rare | places/inn_room_t3.png |
| inn_room_t4 | four-post bed, drapes, rug, bound chest, lamp | very rare | places/inn_room_t4.png |
| shadow_hall_sigil | black iron-ringed plaque, closed eye | rare | places/shadow_hall_sigil.png |

Wear tracks tier: t1 is bare straw, t4 has a rug and a lamp. Room tier names are placeholders (content has not named them); the game/hub keys are `inn_room_t1..t4`.

## Checks
Blank, border and subject-fraction gates all passed. Opaque/span/subject: {"bank": [0.3, 0.637, 0.276], "inn_room_t1": [0.205, 0.676, 0.177], "inn_room_t2": [0.224, 0.672, 0.187], "inn_room_t3": [0.275, 0.766, 0.222], "inn_room_t4": [0.287, 0.848, 0.285], "shadow_hall_sigil": [0.284, 0.645, 0.193]}.
Looked at: `renders/art/place_icons/_contact_sheet.png` (t1-t4 side by side) and `_views_front_side_back.png`. First pass had swapped scale axes on chest lids and the sigil disc; fixed and re-rendered.

## Wiring (game/hub)
Icons live in `assets/icons/places/` and `web/icons/places/`. The hub needs a PLACE_ICONS map (bank, rooms, shadow hall) the way H98 did pets. Nothing reads them yet.
