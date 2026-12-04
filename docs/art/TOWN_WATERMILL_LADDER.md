# THE WATERMILL LADDER, TIERS 1-3 - AND THE WHEEL IS NOT IN THE MESH

**28 Nov 2026, 22:34-23:2x CST. Art lane.** Row: plan `TAKE THIS NEXT`, ART
(22:34) - *"SO TAKE THE WATERMILL ... Same discipline - street wall pinned,
door span held on every tier, three tiers rendered side by side with the
knight for scale - and ship the siblings with it."*

Generator: `tools/art/watermillgen.py`. Report:
`renders/art/town/watermill/_report.json`. Sheet:
`renders/art/town/watermill/_tiers_side_by_side.png`.

---

## WHAT I CHECKED FOR FIRST, MEASURED RATHER THAN REMEMBERED

`assets/buildings/` holds `town_{barracks,chapel,granary,hall,inn,market,
sawmill,well}_t*.glb` and **no `town_watermill_t*`** - the ladder genuinely did
not exist. `lm_watermill.glb` **does** exist and is the model these tiers
replace, so every contract number below is its own, read off
`renders/art/town/_glbprobe_all_buildings.json`, not carried from the granary.

---

## 1. *** THE FINDING THAT SHAPED THE WHOLE ITEM: THE WHEEL IS GDSCRIPT ***

`town.gd:_watermill_at()` builds the wheel **after** instancing the glb: 12
`BoxMesh` paddles of 1.2 x 0.9 x 0.12 on a TAU/12 ring at radius 2.5, two
`TorusMesh` rims (inner 2.3, outer 2.55) at x +-0.55, a 3.2 m `CylinderMesh`
axle, all on one wood material, registered in `_spinners` at -0.6 rad/s. It is
parented at `pos.z - dep * 0.5 - 2.9`, where `dep = _depth_of("lm_watermill")
= 8.0` (`town.gd:29`).

Three consequences:

**(a) No tier mesh contains a wheel.** Authoring one would stand a second
wheel 2.9 m in front of the engine's. The mesh is the mill **house**; the
wheel is the engine's.

**(b) The depth constant is more load-bearing here than it was for the
granary.** The granary's 8.0 fed the forecourt and the prop-exclusion radius.
lm_watermill's 8.0 **also places the wheel** and sizes the bank plinth
`_box(width + 0.6, 3.2, dep + 0.6)`. So all three tiers hold the 8.0 m body
depth exactly, and **t3 grows UP, not back** - the back is where the wheel is.

**(c) CONTENT'S WHEEL LADDER IS NOT DELIVERED BY THIS MESH AND IS NOT CLAIMED.**
Content names a wheel at every tier - *"An open wheel"*, *"a wooden wheel"*,
*"an iron-shod wheel"*. It is **one wooden wheel at all three tiers today.**
That is a `town.gd` change, `town.gd` is the game build lane's file, and it is
in the summary as a wiring item. I did not reach for it.

---

## 2. THE CONTRACT - EVERY NUMBER lm_watermill's OWN

probe: 71 nodes, 29,936 tris, bounds x +-4.1249, y -0.0071..11.136,
z -4.8288..+4.854, dims 8.2498 x 11.1431 x 9.6827.

| thing | value | where it comes from |
|---|---|---|
| body width | 6.0 m (`W_MODS` 3) | corners at x -3.353..-2.822 / +2.647..+3.178 |
| body depth | 8.0 m (`D_MODS` 4) | corners at z +-4.0 = town.gd's 8.0 exactly |
| storey | 3.1227 m | wall bands measured at y_lo 0.00 **and 3.12** |
| street wall | y **-4.0**, all three tiers | the door module's own plane |
| door bay | x **0.0** - *not* the granary's -2.0 | `Wall_UnevenBrick_Door_Round.014` spans x -1.000..+1.000 |
| door bay index | **1** | `bay_loc('S', i, 6, D)` gives -2, 0, +2 |
| leaf module | **`Door_4_Round`** - *not* `Door_2_Round` | lm_watermill uses Door_4 |
| authored leaf | x -0.0427..1.0728, y -4.0920..-3.8820 | `Door_4_Round.005` measured; placed at bay 0.0 with **no** centring offset, reproducing it to 0.4 mm |
| roof | `Roof_RoundTiles_6x8`, front overhang **0.854** | same asymmetric module as the granary, placed unrotated over a body at +-4.0, so its 4.854 end is the front |
| plot | x +-4.1249, y -4.8540..+4.8288 | lm_watermill's own box; **no exemptions** |
| model top | 11.136 m | lm_watermill is **already two storeys** |

`watermillgen.py` **asserts** `granarygen.GABLE_OVERHANG == 0.854` at import
rather than re-typing the digits, so a change there fails this file loudly
instead of drifting 25 mm the way the sawmill's roof once did.

---

## 3. THE TIERS, BUILT TO CONTENT'S WORDS

`data/lore_lines.json` `town_buildings.landmarks.watermill` (C-262; read off
`origin/main`, because W5's copy of that file is behind).

| | t1 The Race and Wheel | t2 The Watermill | t3 The Mill on the Ford |
|---|---|---|---|
| content's `see` | "An open wheel on a stream, a timber lean-to, a millstone inside." | "A stone and timber mill house, a wooden wheel, a sluice gate, a mill pond." | "A stone mill with an iron-shod wheel, a stone weir, a bridge, carts waiting." |
| walls | **none** | uneven brick, 1 storey | uneven brick, 2 storeys |
| ground | dark stone pad | dirt | 0.95 m cut-stone plinth |
| corners | - | `Corner_Exterior_Wood` (solid, 12 tris) | `Corner_Exterior_Brick` |
| door | **none** | `Door_4_Round` at x 0.0 | same + iron bands |
| its own noun | millstone + lean-to | **sluice gate** | **stone weir** |
| lit | no | no | **yes** |
| dims (m) | 5.67 x 6.1641 x 3.9246 | 8.2498 x 9.6827 x 8.0144 | 8.2498 x 9.6827 x 12.0854 |

**t1 HAS NO WALLS AND NO DOOR, BY SPEC.** Content's t1 is a lean-to over a
stone; its **t2 crier** is what announces walls - *"The watermill has walls and
a sluice."* A door leaf on an open shed would be a door standing in air. So the
inherited "every tier carries the authored leaf" rule is **wrong for this
family** and the gate is inverted for t1: red if a leaf is present, red for
t2/t3 if one is absent.

**THE LIGHT GATE IS INVERTED TWICE OVER.** `granarygen` reds on *any* light
(grain and open flame). Here t3's crier is *"grinds day and night"* - so **t3
must be lit** - and t2's has the miller **asleep**, so t2 must not be. Argued
from the criers, not from a house style.

**THE LATTICE IS IN THE LANDMARK AND IN NO TIER.** lm_watermill carries one
`Wall_Plaster_WoodGrid` (node 26, x 2.89 y 4.68 z -3.00, hole 0.2144, upper
storey, listed unbacked in `TOWN_OPENING_LIST.md`). No tier places it; upper
side bays take backed thin windows under the companion rule. **This does not
fix the landmark - that defect is still open and still this lane's.**

---

## 4. WHAT I FOUND BY LOOKING, THAT NO GATE CAUGHT

### (a) THE WEAR LADDER RAN BACKWARDS - ON THE ITEM WHOSE WHOLE SPEC IT IS

Pass 1 passed every number and the picture showed a tier-1 make-do shed
standing on a **gleaming white pad, brighter than t3's fresh cut stone**. These
are linear albedos: `STONE[1] = 0.300` is ~0.58 sRGB. Mr. E's rule 2 is that
condition is the receipt for what a viewer paid for, and pass 1 handed the
poorest tier the cleanest stone. Fixed: `STONE[1]` -> 0.105 (dark wet river
stone), t1 timber to its own weathered 0.098/0.082/0.060. **t2 and t3 were
left alone - t3 *should* be the brightest.**

### (b) THE MILLSTONES WERE DRAWN IN THE PAD'S OWN COLOUR

So content's named noun was invisible against the thing it sits on, and the
bedstone laid flush read as a drain cover. Fixed: a separate mid grey
(0.262, still well below t3's 0.455, so the ladder still runs the right way), a
timber husk frame lifting the bedstone 0.30 m clear, and a raised rim.

### (c) THE WEIR WAS PRESENT, MEASURED, AND INVISIBLE - AND THE GATE PASSED IT

The t3 plinth is 6.30 m wide and **0.95 m tall**; pass 1's weir was 5.60 m wide
and 0.76 m tall, so from the back view the plinth occluded it completely and I
could not find content's named noun anywhere in the picture. **`seen` passed it
at 6040 moved pixels** - trap 5 in a new costume: a number answering "how many
pixels" when the question is "does it read as a weir". Fixed by making the weir
**8.10 m wide, 0.90 m proud of the plinth each side** and still 75 mm inside
lm_watermill's own half-width.

### (d) AND THE GATE I WROTE TO CATCH (c) WAS WRONG TWICE BEFORE IT WAS RIGHT

This is recorded in the generator in full, not quietly replaced:

- **v1** asked what fraction of the weir's visible pixels fall outside *the
  rest of the building's* silhouette. It scored **0.0% of 6040** on a weir I
  could plainly see - because **the roof overhangs the whole plot (+-4.1249)**,
  so nothing standing on the ground inside the footprint can *ever* fall
  outside that silhouette. **A gate that cannot be satisfied is as useless as
  one that cannot fail,** and this lane has now shipped one of each.
- **v2** compared the weir's and the plinth's screen x-extents in the lit
  render. It reported the 8.10 m weir as **24 px narrower** than the 6.44 m
  plinth - impossible - because the masks were *colour* differences and so
  included each piece's **cast shadow**, and the taller plinth throws the
  longer shadow.
- **v3** hides the ground and the hero and takes both masks from **alpha**.
  With no surface for a shadow to fall on there is no shadow in the mask, and
  a pixel is the piece or it is nothing. It can both pass and fail.

### (e) WHAT IS STILL HONESTLY WEAK, STATED RATHER THAN HIDDEN

- **t1's see-through cap is 0.52 and is therefore a weak gate.** An open-sided
  lean-to *is* mostly holes - that is content's "open". What carries t1 is the
  `seen` test on the millstone and the lean-to frame, plus the `open_front`
  row-count, **not** solidity.
- **The weir reads as a stepped stone apron, not as a weir, and it cannot read
  as one from the mesh alone** - a weir is defined by the water going over it,
  and the water is the engine's river. Said plainly rather than claimed.
- **t1 will always read thin on its own,** because the hero of "The Race and
  Wheel" is the wheel, and the wheel is GDScript.
- **The inherited front-line gate is a tautology** (`-body_d/2 + dy` where
  every builder returns `dy = FRONT_Y + body_d/2`). It is kept, but the report
  marks it `tautological_by_construction: true`; the facade is pinned by the
  roof's measured front edge and by the leaf's measured **y**, which is new
  here - a leaf at the right x on the wrong wall passed the granary's gate.

---

## 5. NOT MESHED ON PURPOSE

| content's noun | why not |
|---|---|
| **the wheel**, all three tiers | the engine builds it - section 1 |
| the **bridge** (t3) | it spans the river by definition; the river is terrain `town.gd` generates from `river_pts`. A bridge inside an 8.2 x 9.7 m footprint reaches no water. |
| the **carts** (t3) | `Prop_Wagon` measures 1.95 x 4.02 m (granarygen). The t3 body fills x -3..+3 of a +-4.1249 plot and the band behind the back wall is 0.83 m and now holds the weir. Nowhere to park a 4 m cart. `town.gd` already dresses this landmark via `_dress(h, "green")`. |
| the **mill pond** (t2) | water, not mesh |
| the millstones inside t2/t3 | interior; this is an exterior ladder. t1's **are** meshed because t1 has no walls and the street sees straight in. |

---

## 6. WIRING THE GAME BUILD LANE MUST DO - I DO NOT DO IT

1. **`scripts/town.gd`, `HOUSES` / the tier reader** - point the watermill at
   `town_watermill_t1/t2/t3.glb` on the shared clock
   (`town_buildings.tier_levels` = {1:1, 2:5, 3:9}), as S187 did for the
   granary. All three hold the 8.0 m depth, so `_depth_of`, the forecourt, the
   prop radius and the bank plinth need **no change**.
2. **`scripts/town.gd:_watermill_at()` - the wheel's own tier ladder.** Content
   names an *open* wheel at t1, a *wooden* wheel at t2 and an *iron-shod* wheel
   at t3; the function builds one wooden wheel. The minimum honest change is to
   take the tier and swap the rim material to `MI_MetalOrnaments` (or IRON) at
   t3 and thin the paddle count at t1. **Art cannot do this - it is GDScript in
   your file.**
3. **t1 has no `Door_*` node.** `town.gd:1728-1740` picks `_house_door` off the
   largest-+z `Door_*` node, but that is the HOUSE path and `_build_watermill`
   registers no `_site()` and no `_house_door`. If you wire one, t1 is the tier
   with no node to find - by spec, not by omission.
