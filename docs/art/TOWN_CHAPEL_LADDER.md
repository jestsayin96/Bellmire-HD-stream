# THE CHAPEL, TIERS 1-3 - BUILT, PROVEN, GREEN. And the side walls of every
# tiered building this lane has shipped are wearing their WRONG FACE.

**28 Nov 2026, 19:34-20:1x CST. Art lane.** Row: plan TAKE THIS NEXT, ART 19:34,
"the next building on the tier ladder... my read is the CHAPEL next. CHECK
`show_tiers` AND THE TOWN'S OWN GROWTH ORDER FIRST."

`TOWN_CHAPEL_LADDER_PLAN.md` (03:34) and `TOWN_CHAPEL_MEASURE_RESULT.md` (10:35)
left this at `[ ] chapelgen.py, three tiers, side-by-side sheet, looked at`.
It is built, and the four passes are worth more than the mesh.

## 1. I CHECKED BOTH, AND NEITHER PUTS ANYTHING AHEAD OF THE CHAPEL

- **`town.gd:4816 show_tiers(tier, shop_lv)` is not a building order at all.** It
  is the SMITHY'S WEAPON RACK: it drapes a dark cloth over rack pegs whose
  rarity the town cannot forge yet (`_rack_items`, `Gear.weapon_path`). It
  names no building.
- **The town's growth order is `growth.gd`:** `UNLOCK = {market_hall: 3,
  stables: 4, guild: 5, bathhouse: 5, mage_tower: 6}`. Every one is a
  PROCEDURAL special raised on a house plot by `_special()`, not an `lm_*.glb`.
- The six landmarks with no ladder (`lm_chapel`, `lm_granary`, `lm_sawmill`,
  `lm_watermill`, `lm_windmill`, `lm_workshop`) all stand from the founding and
  none gates another.

So: the chapel, and for three reasons beyond "it was next" - it is the healer's
landmark (`town.gd:5044 ROLE_LANDMARK.healer`), it carries System 14's grave
round (`_grave_spots`), and at 19.29 m it is the tallest thing in Bellmire
after the hall tower.

## 2. *** THE FINDING THAT REACHES PAST THIS FAMILY: THE LONG WALLS ARE
## *** TURNED ROUND, AND THREE SHIPPED LADDERS HAVE IT. ***

`Wall_UnevenBrick_Straight` is a TWO-FACED module: uneven brick on its local
-Y, plaster on its +Y (its own material list carries MI_UnevenBrick AND
MI_Plaster). `hallgen.wall_box` places the SOUTH run at rz 0 - outward - but
the WEST run at rz +pi/2 and the EAST at -pi/2, and rotating local (0,-1,0) by
+pi/2 gives world (+1,0,0), which on a wall at x = -W/2 points INBOARD.

I found it as arithmetic while reading `wall_box`, wrote it down as a suspicion
rather than a fact, and then **pass 2's own render settled it**: the tier-3
tower's SOUTH face renders grey uneven stone and its EAST face renders tan
plaster, from the same module. On a 14 m nave that is most of the building.

- For this ladder the side runs are placed at the OUTBOARD rz, and the wall,
  its pane and its shutter now take ONE rz so they cannot disagree.
- **`town_hall_*`, `town_inn_*` and `town_barracks_*` are all built through
  `wall_box` and will have the same flip.** A "stone" barracks is showing
  plaster down both long sides. NOT FIXED BY ME this run - it is a one-line
  change in `hallgen.wall_box` plus three re-exports, and it is this lane's
  own defect, not new work.
- The same arithmetic says `barracksgen.barracks_t2`'s six side shutters sit at
  x = -W/2 + 0.059..0.4355 INSIDE a wall occupying -W/2 - 0.0924..+0.314, i.e.
  buried in the masonry. **Arithmetic, not observed** - I have not rendered it.

## 3. THE LAYOUT IS lm_chapel's OWN, MEASURED

| thing | measured | source |
|---|---|---|
| plot b002 | half [4.98, 9.80], off [0, 1.92], yaw -30.01 | `data/town/bellmire.json` |
| lm_chapel | x +-4.976, height 19.2808, z -7.8771..11.7135, 110,780 tris | `_glbprobe_all_buildings.json` |
| 8xN roof family | x span exactly 9.952 | this run, `_chapel_mods.json` |
| `Roof_Tower_RoundTiles` | 5.65 x 5.43, top +6.7888 over its base | this run |

3 solid tower stages + a belfry + that roof = 9.368 + 3.123 + 6.789 =
**19.2796 against lm_chapel's 19.2808**. The tower is four stages over a 4x4
shaft, and tier 3 lands on the existing building's height rather than near it.

**THE DOOR IS AT x = -1.0 AND CONTENT AUTHORED IT.** Rotating b002's
`door [-6.17, -45.86]` back through the yaw about `pos [0.9, -56.1]` gives model
(x -1.0, z +12.44) - one metre off the centreline, 1.44 m in front of a tower
face at z 11.0, landing on a 4x4 tower's own front bay. **The barracks' gate
`abs(door_x) > 0.05` would have been WRONG here**; this one asks for -1.0.

## 4. THE PIVOT IS FRONT-ANCHORED. THAT IS A CHANGE FROM THE OTHER THREE.

Hall, inn and barracks re-centre each tier's core on the origin, so the street
facade WALKS as the nave deepens - the hall's moves 6.4 m between t1 and t3.
Mr. E's ruling (`data/town/README.md`, 15 Nov 16:57) is "nothing ever moves when
the town levels up - things only appear". A chapel grows by being lengthened,
so the street wall is FIXED at y -7.0 on all three tiers and the nave extends
backwards; the pivot is tier 3's nave centre, which is lm_chapel's own.

Two consequences, both good: the door and tower never move (the tower APPEARS
in front at t2), and **the three tiers are NESTED, so ONE `off`/`half` covers
all of them** - which answers, for this family, the open format question in
`TOWN_TIER_FIT_SPEC.md` section 5.

## 5. THE NUMBERS - verdict GREEN, errors []

| tier | dims x,y,z (m) | tris | glb MB | bounds y | holes | blank | border |
|---|---|---|---|---|---|---|---|
| t1 The Chapel | 9.652 x 8.513 x 7.070 | 4,859 | 0.968 | -7.313..1.200 | 0.50% | 0 | 0 |
| t2 Chapel and Bell-Tower | 9.952 x 17.831 x 13.034 | 16,336 | 1.668 | -11.714..6.117 | 0.28% | 0 | 0 |
| t3 Temple of the Scar | 9.952 x 19.591 x 19.287 | 93,012 | 2.015 | -11.714..7.877 | 0.38% | 0 | 0 |

**Every tier is inside plot b002** (x +-4.98, y -11.72..7.88); the tightest
margins are 4 mm in x and 3 mm at the back of t3. The tier-3 HALL still exceeds
its plot by 4.08 m; this one was gated from pass 1.
Hero reference seen on all 12 views (1,838-9,197 px, 72-136 px tall).
Sheet: 460,516 opaque px, border 0, all three labels inked.

## 6. THE FOUR PASSES, AND WHAT EACH GATE CAUGHT

1. **pass 1 RED (5):** t2's tower overshot the plot by 1.0 m - it was built in
   the pivot frame and then shifted by `dy` a second time; t3's `dy` is 0.0 so
   **the fault would have shipped on t2 alone.** Caught by the plot gate that
   exists because of the hall. **And the bell moved ZERO pixels on both tiers**
   - hung at `cz + STOREY - 0.42`, inside the tower roof's own skirt, which
   measures min z -0.572. That is the 17 Nov `head_glow_px: 156` fault and the
   lamp that had never glowed, in a third place.
2. **pass 2 RED (5):** bell now 127 px but unreadable; base-z gate firing at
   -0.0021 and -0.0071 - **the pack's own modules dip ~7 mm and lm_chapel
   itself measures -0.0071**, so the gate was demanding geometry be lifted off
   the ground to satisfy an instrument. Tolerance 0.001 -> 0.01, with the
   measurement as the reason.
3. **pass 3 RED (6):** the side-wall flip fixed (section 2), lamps found
   standing INSIDE the stone door frame (door at x -1.0, frame 1.603 wide spans
   -1.80..-0.20, lamps were at -1.55), twelve metres of blank stone on the
   tower's street face under a crier promising lit windows.
4. **pass 4 GREEN.** Then I looked, and the list in section 7 is what I see.

**THREE OF THE FOUR FLOORS I INVENTED WERE WRONG, ALL IN THE SAME DIRECTION:
THEY FAILED CORRECT WORK.** `DRESS_FLOOR` 900 failed t1 at 644 because it was
derived from OPEN shutters while t1 carries CLOSED ones (0.867 m wide against
1.606); then 70 px failed it again at 54. A fixed pixel count cannot be right
for tiers whose ortho scales differ 2.7x. The height floors are now **derived
from the hero in the same frame** - a 1.519 m shutter against the 2.453 m
knight is 0.62, gated at 0.45; the 0.95 m bell is 0.39, gated at 0.18 because
it hangs inside a timber frame that legitimately hides part of it. The faults
these gates exist for read exactly ZERO, so a lower floor still catches them.

**AND `SHEET BORDER 2` WAS MY OWN CAPTION.** I blamed the spire and widened the
pad twice, then blamed the ground plane and cut it 34 m -> 26 m. The number
stayed at exactly 2 each time, which should have told me at once it was not the
framing: at scale 2 a glyph is 12 px, 1860 px holds 155 characters, and that
line was 160. The gate was right three times and I read it wrong twice. The
captions are now length-checked in code.

## 7. WHAT I SEE IN THE PICTURES - the honest list

Looked at: `_tiers_side_by_side.png`, t1 front and three-quarter, t3 front,
three-quarter and back, t2 front.

GOOD: the progression reads at a glance - small timber+thatch, stone with a
short tower, two storeys of stone under a high tower. Both bells are legible in
their belfries. T3's windows read lit and the two door lamps burn. The door
sits left of centre on all three and does not move. Gable ends are CLOSED on
every tier (the hall shipped that hole twice).

FAULTS, none fixed this run:
1. **T3's gable panels are plaster and timber on an all-stone temple.**
   `Roof_Front_Brick8` is another lying name - it renders as a timber-framed
   plaster gable with two blind arches. The pack has no stone gable front.
2. **T1's thatch reads as stacked flat boards** rather than straw at this
   distance. Inherited from `hallgen.thatch`, which shipped on the hall.
3. **The t1 candle is faint** - 189 px moved, 20 px tall. It is a candle and
   the spec says "it is enough", but at stream distance it is a pale sliver,
   not a warm point.
4. **T2's nave back wall is blank** for its whole 12 m - no window on the
   chancel end.
5. The tower roof's skirt crosses the nave roof on t2 and t3; the seam is
   visible from three-quarter.
6. T1 reads as a small house more than a chapel - no cross, no bell. That is
   content's own t1 line ("one room, one candle") followed literally.

## 8. WHAT THE GATES STILL CANNOT SEE

Colour and value separation between tiers (only looking says it). Whether the
t2 -> t3 step reads as RICHER rather than merely BIGGER. Backface winding on
the pack's own modules. Whether the belfry reads as a belfry rather than as a
hole. And nothing here asks "is this still a chapel".
