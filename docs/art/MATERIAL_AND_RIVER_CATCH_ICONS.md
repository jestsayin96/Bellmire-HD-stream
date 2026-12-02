# MATERIAL + RIVER-CATCH ICONS - 38 NAMED THINGS THAT HAD NO FACE

Written 2 Dec 2026 by the ART firing. WORK_PLAN's ART row said "stand ready"; the standing order is never idle,
so this run went looking for named items with no picture. Census against data/*.json:

| set | count | icons before |
|---|---|---|
| weapons / armour (items.json equipment) | 107 / 33 | all drawn |
| accessories (ring, amulet, cloak, boots, gloves) | 254 | all drawn |
| cosmetics hat / banner / pet | 146 / 120 / 36 | all drawn (titles, 254, are text only) |
| potions | 232 | all drawn |
| **materials (materials.json)** | **17** | **none** |
| **fishing.json items (7 fish, 7 junk, 7 treasure)** | **21** | **none** |

These 38 are now drawn. Every one of them is something a viewer pays for or catches, and until now showed as a name.

## Where things are
    assets/icons/materials/<key>.png    17 icons, 128px transparent
    assets/icons/fishing/<key>.png      21 icons, 128px transparent
    web/icons/materials, web/icons/fishing   same files (the hub copy; same as pets)
    renders/art/matfish_icons/          256px sources, _contact_sheet.png, _views_front_side_back.png, _report.json
    tools/art/matfishicons.py           the generator (blender -b -P ... -- <repo> icons|views [keys])

Fish keys have no id in fishing.json, so the key is the slugged NAME (leading "the" dropped): `grinning_carp`,
`bellmire_trout`, `scar_glass_shard`. _report.json is the index (key, name, group, rarity).

## How they read
Built from primitives, one builder per item, set on a plinth. The plinth RIM is the rarity (iron, bronze, silver,
gold; legendary adds a glowing second ring), the plinth EARTH is the family (brown earth materials, slate-blue
fish, moss junk, sand treasure). Plainness is the voice: a boot is a boot, a lily pad is a lily pad.

## Checks
* every PNG re-opened and asserted: opaque pixels present, border alpha < 0.02 (256 and 128px).
* camera is fitted to the world bounds of each item, so nothing can clip.
* span gate: the opaque silhouette must cover > 60 percent of the frame.
* SUBJECT gate: the plinth alone passes a blank check (a plinth is ~15 percent of the frame), so the item is re-rendered
  with the plinth hidden and must cover > 5 percent. First pass FAILED 6 items (flat lying things: fish_bones, old_bone,
  both keys, scar_glass_shard, silver_pike) and bone_shard; those were scaled up (GROW table in the script). Floor now 0.071.
* worst case looked at from front, side and back: _views_front_side_back.png. It caught two defects the contact sheet
  hid: the CHALICE cup was a plain cylinder (read as a candlestick) and the fish TAILS floated off the bodies. Both fixed
  and re-looked.

## Honest limits
Icons are a rig-lit 3/4 view, not worn models; glass and metal read pale under the shared pet-icon lighting. Gilded key
and rusted key are the same key shape (colour, finish and a trefoil bow tell them apart).

## Wiring the game / hub must do (not art)
* hub icon map: materials and river catch by the keys above; web/icons copies are already in place.
* the fishing catch line and material index could show the face; nothing in .gd was touched.

## Index
| group | key | name | rarity | subject fraction |
|---|---|---|---|---|
| materials | iron_ore | Iron Ore | common | 0.088 |
| materials | timber | Timber | common | 0.135 |
| materials | tanned_hide | Tanned Hide | common | 0.093 |
| materials | reed_bundle | Reed Bundle | common | 0.09 |
| materials | wool_cloth | Wool Cloth | common | 0.124 |
| materials | bone_shard | Bone Shard | common | 0.084 |
| materials | guild_steel_ingot | Guild Steel Ingot | uncommon | 0.115 |
| materials | bell_bronze | Bell Bronze | uncommon | 0.089 |
| materials | hazel_heartwood | Hazel Heartwood | uncommon | 0.102 |
| materials | linen_thread | Linen Thread | uncommon | 0.108 |
| materials | waxed_cord | Waxed Cord | uncommon | 0.089 |
| materials | ember_coal | Ember Coal | rare | 0.088 |
| materials | lamp_glass | Lamp Glass | rare | 0.104 |
| materials | rune_slate | Rune Slate | rare | 0.138 |
| materials | bellsteel_bar | Bellsteel Bar | very rare | 0.105 |
| materials | dragon_tooth | Dragon Tooth | legendary | 0.091 |
| materials | wyrm_scale | Wyrm Scale | legendary | 0.091 |
| fish | mud_carp | Mud Carp | common | 0.081 |
| fish | river_perch | River Perch | common | 0.078 |
| fish | bellmire_trout | Bellmire Trout | uncommon | 0.077 |
| fish | silver_pike | Silver Pike | uncommon | 0.082 |
| fish | mountain_char | Mountain Char | rare | 0.077 |
| fish | glowfin_eel | Glowfin Eel | very rare | 0.071 |
| fish | grinning_carp | The Grinning Carp | legendary | 0.082 |
| junk | old_boot | Old Boot | common | 0.111 |
| junk | tangled_line | Tangled Line | common | 0.09 |
| junk | fish_bones | Fish Bones | common | 0.086 |
| junk | leaky_bucket | Leaky Bucket | common | 0.138 |
| junk | lily_pad | Lily Pad | common | 0.087 |
| junk | old_bone | Old Bone | uncommon | 0.091 |
| junk | drowned_skull | Drowned Skull | rare | 0.09 |
| treasure | coin_pouch | Coin Pouch | uncommon | 0.089 |
| treasure | rusted_key | Rusted Key | uncommon | 0.081 |
| treasure | sealed_bottle | Sealed Bottle | rare | 0.085 |
| treasure | silver_chalice | Silver Chalice | rare | 0.126 |
| treasure | gilded_key | Gilded Key | very rare | 0.082 |
| treasure | sunken_chest | Sunken Chest | very rare | 0.159 |
| treasure | scar_glass_shard | Scar-Glass Shard | legendary | 0.084 |
