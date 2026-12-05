# TOWN STREET LANTERN LADDER (growth.gd _street_lanterns, town level 3+)

Written 4 Dec 2026 ~19:55 CT by the ART firing. Generator: `tools/art/lanterngen.py`. No external assets (boxes, cylinders, cones, spheres), so no licence line.

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row said "bank/market_hall/stables/guild". STALE: bank, stables, guild and market (t1-t4) and every other tiered town building already have t1-t3 glbs on `art`; all six `data/town/bellmire.json` sites (sawmill, mine, range, 3 farms) have meshes.
- The standing town gap is the STREET DRESSING. `growth.gd _FEATURE_KEYS` unlock text for lanterns, benches, awnings, banners, flower boxes, chimney smoke, produce stands - but `lore_lines.json` says of each: "NO `see` key on purpose: the prop is the same at every tier". The crier text says "The First Lamps" -> "The Lit Streets" while the player sees one and the same post. That is a stat without a picture. Lanterns are on every main road from town level 3, so they go first.
- No street_lantern mesh existed on `art` (searched assets/ for lantern/awning/bench/banner/flower).

## THE THREE (metres, Z-up, front = glTF +Z; the lamp arm hangs out over the street on the front)
| key | footprint x*y | height | glb |
|---|---|---|---|
| street_lantern_t1 "The First Lamps" | 0.89 x 1.11 | 2.61 | assets/props/street/street_lantern_t1.glb |
| street_lantern_t2 "The Road Lamps" | 0.87 x 1.41 | 3.22 | assets/props/street/street_lantern_t2.glb |
| street_lantern_t3 "The Lit Streets" | 0.88 x 1.91 | 3.74 | assets/props/street/street_lantern_t3.glb |
Origin is the post centre on the ground. Lamp panes use an emissive `R_glow` material (exported in the glb).
- WEAR: t1 a grey leaning timber post lashed with rope, a patch of cloth nailed on, a short crooked wooden bracket, a small tin box lantern on a rope, a ring of loose stones at the foot, a spilled oil can and a taper stub on the ground. t2 a squared plank post on a stone footing, iron straps, a lamplighter's pole hook, a curved iron arm with a brace, a chained glass-and-iron lantern with a gabled cap. t3 a stepped cut-stone plinth with a brass plaque, a turned iron post with collars, a lamplighter's crossbar, a long scroll arm with a six-sided glazed lantern, a second small lamp on the back, gilt finials.

## FIT PROOF
Ground disc as the body; each tier rendered front / side / back plus a hero with the KayKit Knight at 1.15 m for scale, and the three tiers SIDE BY SIDE (`renders/art/town/lantern/`). Looked at: side-by-side, t1 side (the worst case: sparsest, leaning), t3 hero. The wear reads left to right; t1 is a post and a tin box, t3 is a street lamp. Every PNG asserted opaque (>100 px, >=2-3% of frame) with ZERO opaque border pixels. Ladder-gate check (TOWN_LADDER_GATE.md): smallest tier height / sheet height = 0.403 (floor 0.16); heights asserted to grow 2.61 < 3.22 < 3.74. Each mesh asserted on z=0 (t1's leaning post dipped 2 cm under ground; the generator now lifts it flush).
Found and fixed on the way: the first sheets used a ground plane that clipped the frame edge (border assert caught it three times) and floated the tiers off it; replaced with one disc per tier. A profile-angle sheet kept clipping because the tiers stack in depth from that side; dropped it (the per-tier side renders cover profile).

## KNOWN WEAKNESS
The knight hero shows t3 only at 2x the knight; the t1/t2 heroes are in the folder too. t1 is deliberately sparse; at desk distance the tin box on the grey post is the whole read. Parts are boxes and cones: plain on purpose.

## WIRING THE GAME BUILD MUST DO
`growth.gd _street_lanterns`: pick `res://assets/props/street/street_lantern_t{1,2,3}.glb` by town tier (levels 1/5/9, matching `town_buildings.tier_levels` and the lore_lines tiers) instead of the single committed lamp post. Origin is the post foot; front (+Z) faces the street, so yaw the post so the arm overhangs the road. Same pattern wanted next for front_benches, door_awnings (tier 2/3 only), street_banners (tier 2/3 only), window_flower_boxes - I will take them one at a time.
