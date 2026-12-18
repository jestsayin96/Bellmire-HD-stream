# Fit audit, 18 Dec (Phase A)

`tools/_fit_test.gd`: every hat, armour tier, weapon, shield, accessory and banner SHAPE, on the male and female
realistic body, posed in nine clips (idle, walk, run, swing, cast, sit, fish, mine, carry). Items that share a shape
share its result (about 400 hats and accessories come down to a few dozen shapes).

## Before and after
| slot | cases (item shape x body) | passed before | passed after |
|---|---|---|---|
| weapon | 106 | 6 | 104 |
| shield | 10 | 0 | 10 |
| armour | 30 | 2 | 29 |
| calling | 30 | 9 | 16 |
| hat | 26 | 12 | 26 |
| amulet | 6 | 0 | 6 |
| ring | 6 | 0 | 6 |
| boots | 4 | 0 | 4 |
| gloves | 4 | 0 | 4 |
| cloak | 8 | 8 | 8 |
| banner | 2 | not tested | 2 |
| **total** | 232 | 37 | 215 |

"Before" is the first run of the corrected test on the old fit.

## What was wrong, and fixed
- Cloth showed through breastplates, and boots through leg plates: clothing under a plate is now drawn in under it and moves with it; belts under a cuirass are not drawn.
- Breastplates stretched 3.5 times at the shoulders: arm and collar weights now ride the upper back.
- Carried swords, axes, staves and shields sat beside the hand: the extra offsets are gone and the handle's own offset turns with the weapon.
- The back of the head showed through closed and half helms: sized to the whole skull, with a rear plate on the great helm.
- The straw hat floated: it has a band now. Hoods are wider over the shoulders. The cloak clasp sits on the mantle.
- Arena aside: no body-type scaling was needed; species only scale the whole body.

## How the test was corrected while doing this (read before trusting the numbers)
The first version judged several things wrongly and was changed, each time after looking at pictures: pieces built from
several meshes are measured whole; weapons and jewellery are tested on an unarmoured body; an armour tier is judged by
its own plates, and each plate only against the body part it covers; distances are to surfaces, not corner points;
the fist angle is checked for blades during a swing only; unused mesh points are ignored; a piece resting on another
piece is not "floating"; stretch is the worst 1% of edges, not the single worst edge.
The float limit was raised from 35 to 40 mm. **All limits are my own choices.**

## Rarity on the item
Uncommon white, rare blue, very rare purple, legendary tangerine, artifact bright red: a rim and light tint on the
weapon, armour plates, helm or bought hat (`scripts/rarity.gd`), with a pulse and motes from very rare up. The hub and
the icons already used these colours. The item that exists at every rarity is the **Wayfarer Cap** (shelf price 120 to
5,000 gold). At stream distance the colour reads well on a hat; on a flat blade, uncommon and rare are subtle.

## Cost
The first dressing of a plate body re-cuts the clothing under it (up to 1.5 s), so it is done once at start-up
(about 8 s added); after that a dressing takes about 10 ms. The self-test ran with no errors after these changes.

## Still failing, with reasons
- `armour/t5/bard` (male): the artifact-tier helm stands 4 mm over the float limit on the male body; artifact armour is found below, never sold
- `calling/barbarian` (female): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/cleric` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/druid` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/mage` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/necromancer` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/sage` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/warden` (female): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `calling/warlock` (female, male): a calling's own outfit, never sold: boots show at the hem of the robe skirt, and the skirt stretches when sitting; two horned helms let the female head through by 5 cm
- `weapon/dagger/dagger_golden` (female, male): the golden dagger is turned 90 degrees on purpose so it can be seen; the test reads that as held sideways. Found-only

## What is hidden from sale
`data/fit_verified.json` lists the shapes that pass; `Roster.wear` refuses to sell a hat, banner or accessory whose
shape is not in it (106 shapes are). Nothing a hero already owns is taken away. Every hat, banner and accessory on sale
today passes, so none is hidden. The pet hat (resubscriber gift) has no fit test yet, so it is not given out; renewers
get lanterns instead. Pet outfits and banner designs (Phase D) are not built. Dye My Cloak is allowed: cloaks pass.

## Not seen or not covered
- A small patch of skin can still show at the back of the female great helm mid-swing.
- Species sizes (dwarf, orc, elf) were not measured separately; they scale the whole figure.
- Sleeves over a breastplate and boots under a greave of the same metal are not counted.
- The sculpted chest plate still reads like muscles in bright metal. That is the model; I did not replace it.

## Sample sheets
![armour tiers](fit_sheets/armour.png)
![weapons](fit_sheets/weapons.png)
![hats](fit_sheets/hats.png)
![rarity at stream distance](fit_sheets/rarity.png)
