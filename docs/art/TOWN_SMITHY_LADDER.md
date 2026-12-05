# Town Smithy (blacksmith shop) - Tier Ladder (v1)

**Filed:** 5 Dec 2026, ~10:45 CT. Art lane, branch `art`.
**Generator:** `tools/art/smithygen.py` (blender -b -noaudio -P tools/art/smithygen.py -- --repo <repo> --px 1024)
**Meshes:** `assets/buildings/town_smithy_t1.glb` (83 KB), `_t2.glb` (152 KB), `_t3.glb` (199 KB)
**Renders:** `renders/art/town/smithy/` - per tier front/side/back/hero (Knight beside it), `town_smithy_tiers_side_by_side.png`, `town_smithy_tiers_three_quarter.png`.

## Why this item
Every landmark has a ladder and the apothecary shop has one. The blacksmith shop (`town_buildings.shops.blacksmith`: The Forge Shed / The Smithy / The Great Forge) had none: town.gd builds it from loose props in the yard (hearth boxes, anvil, fence). The smithy is also the one shop with a level of its own, so this is what that level looks like as a building.

## The ladder (wear tracks tier)
| Tier | Name | Size (m, WxDxH) | What it is |
|---|---|---|---|
| t1 | The Forge Shed | 4.2 x 3.3 x 3.1 | grey posts, open front, patched board roof, tin stovepipe, fieldstone hearth ring with coals, one anvil on a stump, leather bellows, horseshoes on a nail board, bucket, charcoal sack |
| t2 | The Smithy | 5.3 x 5.5 x 5.5 | plank walls on a stone plinth, shingle gable, brick chimney, doors open on the fire, quench trough, outside anvil, tool wall, horseshoe sign |
| t3 | The Great Forge | 9.5 x 7.8 x 7.3 | coursed flint hall with ashlar quoins, slate roof, two brick chimneys, two hearths and two anvils inside, lettered fascia, iron-bound door, blade racks, glazed window, flagstone apron, water wheel on the side wall |

## Fit proof
Metres, ground at z=0 (asserted), front = Blender -Y = glTF +Z (open front/doors/sign face camera in every "front" render). Each tier rendered front, side, back, and with the Knight beside it; all three side by side on one ground and in three-quarter. Looked at: t1 hero, t2 back (worst case: plain wall), three-quarter and side-by-side sheets.

## What I saw (honest)
- The ladder reads without counting: open shed, timber shop, stone hall with two stacks. Height rises 3.1 / 5.5 / 7.3.
- First pass t1 roof was clean new wood; recoloured it grey with four mismatched patches so it reads patched.
- WEAK: colour is flat kit palette, same as the apothecary; wear is carried by material and form. A texture pass would help.
- WEAK: t3 wheel pushes the footprint to 9.5 m wide; if the slot is narrower, drop the wheel (it is last in the builder).
- WEAK: coals are plain orange, not emissive; the game adds its own glow light.

## Checks
All 17 PNGs: opaque pixels > 100 and > 3% of frame, border opaque pixels = 0 (asserted in the script, all passed).

## Wiring (game build, not my lane)
Nothing is wired. town.gd `_shop_yard` "blacksmith" branch could place `town_smithy_t<level>.glb` in place of the loose forge props; the yard fence and `_tier_rack` stay. The armourer (The Mender's Bench / The Armoury / The Armourer's Hall) still has no ladder: the next item.
