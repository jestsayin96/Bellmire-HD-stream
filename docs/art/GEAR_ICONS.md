# GEAR ICONS - 107 NAMED WEAPONS + 33 NAMED ARMOUR (256px)

Filed 1 Dec 2026, ~22:00 CT. Art lane, branch `art`. Standing order 2: the hub is the primary interface.

## The gap
The 520-icon ladder covers rings, amulets, cloaks, boots, gloves, hats and banners. The hub's equipment grid
(H84, `SHEET_SLOTS`) has a Main hand and a Body slot, and `data/items.json` `equipment` names 107 weapons and 33
armour pieces - none had a face. The hub drew one generic blade/blunt/arcane/ranged glyph per slot, i.e. a stat,
not the thing the viewer paid for.

## What it is
`tools/art/gearicons.py` (`--kind weapons|armour`, `--fam <family>` to shard, `--only key,key`, `--limit N`).

    assets/icons/weapons/<key>.png   107, 256x256 transparent
    assets/icons/armour/<key>.png     33, 256x256 transparent
    assets/icons/gear_manifest.json  key -> display name -> file (140 entries; the hub whitelist is keyed by NAME)
    renders/art/icons/_weapons_<blade|axe|arcane|ranged|open>.png, _armour_<robe|light|heavy>.png   labelled sheets
    renders/art/icons/_weapons_report.json, _armour_report.json   per-key model, tier, wear, opaque fraction, border

WEAPONS are the SAME shipped models the game parents to a hero (`gearmodels.pick`, CC0 KayKit adventure + dungeon
packs), tinted up the same tier ladder (`showcase.TIER_METAL`), worn the same way (`showcase.wear_for`), with the same
lit collar (tier 3+) and seam (tier 5). So the hub icon and the worn weapon are one object. Wraps/Knuckles (5 items)
have no model in any pack - they are a bound fist built procedurally; before that they rendered as a staff.
ARMOUR is a garment on no body: the CUT (robe/light/heavy) is the silhouette, the NAME picks cloth/leather/mail and
the colour (a Black Mourning Robe is black, an Undyed Linen Wrap is undyed), the TIER sets the metal and the wear,
studs for a brigandine, quilting for a gambeson, rings and a chest device for mail/plate, patches for the patched
and threadbare, a lit hem from tier 3, a lit seam from tier 5.

## What I found wrong on the first pass (all fixed, all looked at)
1. BOWS were slivers: the model lies flat, and edge-on it is a line. 7 of 16 ranged icons were nearly invisible.
   Now tipped to show the face (bow 82 deg, crossbow 62 deg).
2. GRIP RINGS FLOATED in the air beside hatchet and sword grips. `gearmodels.ornament` centres its bands on the
   bounding box, so a wide axe head drags them off the haft. Not changed there (it feeds the worn-model fit proofs);
   the icon seats each band on the model's own cross-section, and drops it if there is no haft there. Bows/crossbows
   take no bands (seen face-on they are hoops).
3. EIGHT of eleven light armours and most robes were one garment in different names. Colour now comes from the name,
   details from the name, variation from the key.
4. T2-T4 heavy metal read as the same pale tin. Name-keyed metal tint plus a chest device.

## Checks
All 140 PNGs re-opened after the final render: 256x256, opaque fraction min 0.046 (weapons - a bow) / 0.333 (armour),
border alpha max 0.000 on every file. The run exits non-zero naming any file that fails (blank under 3 pct of frame
or border alpha over 0.02).

## Limits, stated plainly
- One model per family-and-tier: Pilgrim's, Hedge-Witch's and Shepherd's staves share a shape and are told apart by
  band count, colour and wear. That is true of the worn model too. Tier-1 crossbows are one crossbow.
- Armour icons are garments, not the worn mesh; the worn armour is built to the body in `showcase.armour`.
- No kit tier-0 shield, no off-hand items: `equipment` names none.

## Wiring (not my lane)
- HUB: extend `web/tools/make_item_icons.py` to read `assets/icons/weapons|armour/<key>.png` and `data/items.json`
  `equipment` names -> `web/icons/items/weapons|armour/<key>.webp` (160px) and the generated ITEM_ICONS map;
  `myEquipment()` Main hand / Body slots then call `itemPic(name)` instead of the glyph. The weapon icon is looked up
  by the item NAME (`gear_manifest.json` has it). Budget: the 6 MB items-dir cap - 140 webp at 160px is roughly
  1.5-2.5 MB, not measured here.
- This was rendered, not pushed to the hub: `web/` is untouched.
