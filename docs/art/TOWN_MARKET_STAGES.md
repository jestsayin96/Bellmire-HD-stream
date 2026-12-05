# THE MARKET / SQUARE STAGED GROWTH - FOUR STAGES, AUTHORED AND PROVEN
28 Nov 2026, 18:3x-19:0x CT. ART lane. Row: plan TAKE THIS NEXT, ART :34 (17:58 CT).

## WHAT I CHECKED FOR FIRST, MEASURED, NOT REMEMBERED
- `assets/buildings/` listed this run: well t1-t3, hall t1-t3, inn t1-t3, barracks t1-t3,
  eight `lm_*` landmarks and four `mk_house_*`. **NO market and NO square mesh.** Confirmed
  with a tree-wide find: the only matches on market/stall/square are an ambience ogg, two
  item icons, two nature pebble/path meshes and the two stall props below.
- `renders/art/town/` carries sheets for hall, inn, barracks and the well. No market.
- **`assets/props/Stall_Empty.gltf` and `Stall_Cart_Empty.gltf` DO exist and are cleared.**
  They are single finished stalls at ONE condition, which is the one thing a wear ladder
  cannot use - the whole item is that stage 1 and stage 4 are the same stall in different
  repair. They remain the right answer for dressing the town with individual props and the
  game build should keep using them for that. They are not a staged ladder.
- Kenney Fantasy Town Kit 2.0 (CC0, ASSET_SOURCES line 803) is cleared and its market pieces
  sit on the same 2 m grid whose `fountain-*` pieces were already rejected ON READ for the
  well. Same scale fight inside a 13 m district. Not used.
- **IT IS FOUR STAGES, NOT THREE.** `data/lore_lines.json -> town_buildings.market_growth`
  (read off origin/laptop this run) carries levels 1 / 4 / 8 / 12. Every other ladder in the
  house is three tiers; a three-column market would have silently dropped content's level-12
  stage. The stall counts below are CONTENT'S NUMBERS and the bodies are built to them.

## THE FOUR
| key | stage | level | stalls | footprint m | height m | parts | verts | glb |
|---|---|---|---|---|---|---|---|---|
| market_t1 | Rope and Trestles | 1 | 3 | 4.20 x 2.96 | 2.31 | 42 | 720 | 69 KB |
| market_t2 | Awnings | 4 | 8 | 6.70 x 3.76 | 2.36 | 143 | 1922 | 170 KB |
| market_t3 | The Cobbled Market | 8 | 16 | 10.50 x 6.62 | 2.99 | 832 | 8260 | 702 KB |
| market_t4 | The Market District | 12 | 28 | 14.73 x 9.30 | 4.36 | 1403 | 13930 | 1166 KB |

**PIVOT CONTRACT:** all four share ONE pivot - the centre of the footprint at ground level,
`base_dz_m` 0.000 / -0.001 / -0.001 / -0.009. The footprint grows AROUND it, so a spawn point
placed for stage 1 does not move when the district arrives. Same contract the well ships.

**WEAR IS THE SPEC, NOT A BACKGROUND PRINCIPLE.** One stall unit, four conditions: barked
poles and a lashed rope with planks on crossed sticks -> a boarded counter under a cloth
lean-to -> braced frames with ridged roofs on a cobbled floor with lanes cut in it ->
shopfronts with doors and shutters, a covered hall, painted trim and a caravan yard.

## THE FIT PROOF - I LOOKED
Renders: `renders/art/town/market_t{1..4}/{front,three_quarter,side,back}.png`, each on the
ground with the measured KayKit Knight beside it; gated sheet
`renders/art/town/_tiers_side_by_side_market.png`; overhead sheet
`renders/art/town/_tiers_overhead_market.png`. Report `renders/art/town/_report_market.json`
reads **GREEN, errors []**: 0 blanks, 0 border clips on 16 views + 2 sheets, every
`subject_moved_px` 14.7k-265k and every `hero_moved_px` 8.0k-73.7k against a 1500 floor.

**WHAT I CAN SEE AND IT IS NOT ALL GOOD:**
1. **Stage 2 and stage 3 read too alike from above.** Both are dominated by two rows of
   alternating red/ochre rectangles. The real differences - cobbles, lanes, ridged vs lean-to
   roofs, braces, the crier's step - are genuine but secondary to that pattern. At a glance
   stage 3 currently reads as "stage 2 but longer". THIS IS THE BIGGEST FAULT HERE.
2. **The cloth alternates strictly a/b/a/b and reads as a chequerboard**, not as individual
   traders' cloth. Markets are irregular. A third tone and a jittered assignment is the fix.
3. **The wear-in-colour on the cloth does not read.** Stage 2's faded red (0.52) and stage 4's
   rich red (0.70) look the same at sheet distance. The geometry carries the whole progression
   and the palette is not helping it.
4. **The crier's step is invisible.** Content names it in stage 3's own words; I placed it
   between the rows at the right-hand end and I cannot pick it out in any view.
5. **The covered hall's roof reads as a floating plank** - a plain slab with no fascia, its
   ridge beam visible as a separate bar above it and its posts hidden underneath from every
   angle a viewer gets. It reads as a lid, not a building.
6. Stage 1's two rope poles are thin and lose themselves against a dark background.
7. The shopfronts DO read now (pale walls, a dark door, shutters) but their roofs are the same
   flat brown slabs as the hall's.
None of these is a clip, a float or a bad anchor; nothing intersects the ground or floats off
it. They are read faults and they are the next pass.

## TWO INSTRUMENT FINDINGS, BOTH FOUND BY LOOKING, NOT BY A GATE
**(a) `L.box` is centred on its origin and `L.cone` is NOT - its base is at z=0.** I placed
every cone at `loc z = h/2` the way a box wants. The first render reported stage 1 as
**3.4498 m tall with base_dz_m 0.0** - a 2.30 m pole floating 1.15 m off the ground - and
stage 2 the same. Blank, border, subject-seen and hero-seen were all GREEN over it: not one
of them asks "is it standing on the ground". The REPORTED DIMENSION caught it. The cheapest
gate in the file is printing the number and reading it.

**(b) `townbuildgen.ground()` was sized off the body's DIAGONAL x 2.6.** For the 2.5 m well
that is a sane 11 m apron; for a 14.7 x 9.3 x 4.4 district it is a 46 m slab, the camera
frames THE SLAB, and the subject becomes a speck in an empty grey field with the Knight too
small to see. That is what tripped `HERO REFERENCE NOT SEEN` on five views in the first pass.
**Raising the resolution made the gate pass and did NOT make the picture good** - I looked at
the picture and it was still 85% empty grey. Now derived from the larger plan dimension.

## AND A GATE I DELIBERATELY DID NOT SILENCE
Shot at el 38 the ladder gate went RED twice and **both were the instrument, not the art**:
- `SHEET TOO SMALL TO READ` - the floor is `h_px / resy` against 0.16, derived in `townlib`
  from well and hall sheets shot near the kerb. At el 38 a tier's pixel height is
  `height*cos(el) + depth*sin(el)`, so the shallow stage 1 shrinks though nothing about the
  camera changed.
- `TIERS NOT AT ONE SCALE` - the check divides `h_px` by height in metres and calls it px/m.
  At el 38 that quotient is dominated by DEPTH: stage 1 read 65.7 and stage 3 143.4 **off one
  ortho camera at one scale**. A 2.18x "spread" on a sheet that is provably one scale.
The right fix is to project the expected extent with the elevation, and that changes a SHARED
instrument three shipped ladders are gated on, whose floor was derived from known-good and
known-bad samples shot at el 11 and would have to be re-derived from samples re-shot. I did
not do that at the end of an hour **and I did not loosen a tolerance to get green either.**
So the gated sheet stays at the camera the gate was calibrated for (az 24 / el 11) and the
overhead sheet (az 26 / el 38) goes beside it, measured for blank, border, label and
subject-seen but NOT ladder-gated, and judged by eye - which is what "the progression reads at
a glance" has always actually been. `_report_market.json` records it with the reason attached.
**The overhead is the one to look at.** At the kerb angle the four stages are seen nearly
edge-on across 37 m: rank after rank of awning edges, with the cobbles, the lanes, the step,
the shopfronts and the yard all hidden behind the front row.

## WIRING THE GAME BUILD LANE MUST DO - I DID NOT DO IT, IT IS NOT MY FILE
`scripts/town_tiers.gd`, in `changes_between()`, the `for pool in ["well_to_fountain",
"market_growth"]` loop. It resolves a mesh for the well and leaves `market_growth` with
`mesh = ""`, because until this run there were no market bodies. The change is the same shape
as the well's, walking down from the reached stage so a half-shipped ladder still resolves:

    if pool == "well_to_fountain":
        for k in range(ib, 0, -1):
            if _has_mesh(BUILDINGS + "town_well_t%d.glb" % k):
                mesh = BUILDINGS + "town_well_t%d.glb" % k
                break
    elif pool == "market_growth":
        for k in range(ib, 0, -1):
            if _has_mesh(BUILDINGS + "town_market_t%d.glb" % k):
                mesh = BUILDINGS + "town_market_t%d.glb" % k
                break

All four `town_market_t1..t4.glb` are committed WITH their `.glb.import` siblings, generated
by a headless `--import` on the art worktree at 18:59-19:00 CT under a declared lock window,
so `_has_mesh()` (which requires both the `.import` and `ResourceLoader.exists`) answers true
for all four. NOTE the pool reaches stage index **4**, above the `TIERS = 3` constant - the
staged pools are not the three-tier building clock and four bodies exist for four stages.

## LICENCE
Everything in `tools/art/marketbuild.py` is procedural bmesh + numpy authored this run and is
therefore ORIGINAL. No pack geometry, no pack textures, no derivation. Recorded in
`docs/art/ASSET_SOURCES.md`.
