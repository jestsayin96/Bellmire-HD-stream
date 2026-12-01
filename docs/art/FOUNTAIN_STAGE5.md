# THE FOUNTAIN OF THE SQUARE - STAGE 5 OF THE WELL LADDER (art lane, 1 Dec 2026, ~13:10 CT)

Generator: tools/art/fountainbuild.py (run through townbuildgen.py --mod fountainbuild --tag _fountain).
Asset: assets/buildings/town_well_t4.glb. Pictures: renders/art/town/well_t4/{front,three_quarter,side,back}.png and
renders/art/town/_tiers_side_by_side__fountain.png (t1 to t4, one pivot, one camera, one knight).

## What I checked for first
- lore_lines.json town_buildings.well_to_fountain has FIVE stages: Well (L1), Stone Well (L3), Pump Well (L6), Basin (L9),
  Fountain of the Square (L12). assets/buildings holds three well meshes. town.gd _show_well_tier caps the lookup at
  mini(ib, 3), so level 12 shows the same mesh as the Basin. Its own "see" line - "tiered, with water falling and a paved
  ring of benches" - had no paving and no bench anywhere in the art.
- All 21 building ladders and all 21 signature passes are on the branch (stables included, af8e7bf2). 520 of 520 icons exist
  for every item in items.json with none extra; a fresh regeneration matches the committed icons (index metadata identical,
  85 files differ by <=5% of pixels = render noise on gems and edges, alpha coverage equal). Icons are current.

## Made
well_t3 is called and left alone (its glb is byte-unchanged). t4 adds, on the same pivot: a paved ring (disc + two courses
of alternating slabs), four benches on the diagonals with stone ends and a timber seat at 0.42 m (hips 0.3916), a plaque on
a plinth on the front axis (bronze plate, three lettered lines - MEASURE THE GRAIN. COUNT THE FLASKS. KEEP THE DOOR.), a jet
thrown 0.55 m above the finial and four more arcs off the upper bowl.
Dims t3 2.52 x 2.52 x 1.64 m; t4 4.48 x 4.48 x 2.17 m. Footprint growth is the point of the stage (GROWTH = free).

## Fit proof
Front, three-quarter, side, back at 900x760 plus the four-tier side-by-side with the Knight, headless Blender 5.2. Every PNG
asserted non-blank, border alpha 0, subject moved by a with/without-body difference; harness verdict GREEN, errors []. I looked at
front, side, back and the sheet: upright, plaque on the front face, benches at hip height beside the Knight, ring sits on the ground.

## Honest weak spots
The plaque lettering is three bars, not letters; it reads as a lettered plate, not as words. The four benches and the plaque
read at desk distance; at stream distance it is the 4.5 m paved disc that tells t4 from t3, not the furniture.
The jet is a thin spike and can look like a mast. 4.5 m wide: check it clears the square's neighbours.

## Wiring - NOT mine, game build
scripts/town.gd _show_well_tier: change `range(mini(ib, 3), 0, -1)` to cap at 4, and check what stage_index returns for L12 so
the Basin (L9) keeps t3 and the Fountain (L12) takes t4. The mesh has the same pivot (centre, ground) so no offset. t4 is 4.48 m
wide against 2.52 m for t3: check WELL_TIER_SCALE and plot clearance in the engine before turning anything on.

## PASS 2 - 1 Dec 2026, ~14:00 CT (two of the three weak spots above, closed)
WHAT I CHECKED FOR FIRST: the work plan's ART row (polish within the freeze, no wiring owed) and this doc's own "Honest weak spots".
- Plaque: the three bars are now real letters - a 3x5 block font in pale raised glyphs on the bronze plate, set on the plate's tilt.
  MEASURE THE GRAIN. / COUNT THE FLASKS. / KEEP THE DOOR. read as words in the front render and in the tier sheet. Plate widened
  to 1.04 m and plinth to 1.16 m to carry them (still inside the 4.48 m footprint; dims 4.48 x 4.48 x 2.20).
- Jet: no longer a thin mast. A thick tapered column blooms at the top and eight arcs fall from the bloom to the upper bowl.
- Unchanged: well_t3 (not rebuilt), the ring, the benches, the pivot. glb 145 KB -> 347 KB (390 parts) - still small.
- Fit proof: front, three-quarter, side, back and the four-tier sheet with the Knight, headless Blender 5.2, harness GREEN, errors [],
  every PNG non-blank, border alpha 0. I looked at front, side, back and the sheet.
- Still weak: the lettering reads at desk distance only; at stream distance the paved disc is what says t4. Clearance of the 4.48 m
  footprint against the square's neighbours is still the game build's check. Wiring (town.gd cap 3 -> 4) is still NOT mine.
