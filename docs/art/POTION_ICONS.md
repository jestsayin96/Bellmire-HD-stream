# POTION ICONS - 232 NAMED POTIONS (128px)

Filed 2 Dec 2026, ~02:00 CT. Art lane, branch `art`. Standing order 2: the hub is the primary interface.

## The gap
`data/potions.json` names 232 potions. The 520-icon ladder (rings..banners), the 140 gear icons and the 86 building icons
left them all on the hub's generic `potion`/`flask` glyph. The shop and satchel show what you pay for - now they can show the bottle.

## What it is
`tools/art/potionicons.py` (Blender 5.2 headless, EEVEE). One icon per potion key:

    assets/icons/potions/<key>.png   128x128, straight alpha
    web/icons/potions/<key>.png      same files for the hub (PNG - Blender cannot write webp)
    renders/art/potion_icons/_sheet_tier1..4.png, report.json   (256px masters stay local, not committed)

- VESSEL by family: heal = round flask (45), cures = tall vial (35), gives = shouldered bottle (152).
- LIQUID colour from `states` colour of what it gives, else what it cures; healing is red. A potion that gives AND cures carries a
  wax blob in the cured state's colour on the shoulder.
- WEAR is TIER ({1: 47, 2: 77, 3: 72, 4: 36}): T1 clouded olive glass, wax over a rag plug, string tie; T2 clearer green glass, plain cork;
  T3 clear glass, cork under a brass band; T4 clearer still, silver cap and red seal. Per-key jitter on height, width, fill, value and saturation.

## Looked at
Tier sheets 1 and 3 at 128px, every icon. FIRST PASS WAS WRONG: the glass rendered opaque, so all 232 were the same grey-green bottle and the
liquid (the point) was invisible. Fixed with alpha-blended glass. SECOND PASS: liquids washed to pastel; lowered emission and sun.
WORST CASES: (1) T1 healing reads brown, not red - red liquid under clouded olive glass; honest to a cheap bottle, but the faintest hue.
(2) Potions of the same family + state + tier differ only by jitter (232 potions, ~15 states), so many T3 bottles look alike.
That is a limit of the data, not a bug: tell them apart by name on the hub.

## Checks
Every 256 render opaque > 7 pct of frame, every 128 PNG border alpha < 0.02 (max seen 0.000), min opaque 16661 px of 65536, re-opened after write;
232 of 232 keys present, none extra.

## WIRING (not my lane)
- HUB: show `web/icons/potions/<key>.png` in shop/satchel rows for potions; fall back to the `potion` glyph. Hub must republish web/.
- GAME BUILD: optional, `assets/icons/potions/<key>.png` keyed by potions.json key.
