# TOWN STREET BANNER LADDER (growth.gd _street_banners, every ~20 m of road wider than 3 m)

Written 4 Dec 2026 ~20:45 CT by the ART firing. Generator: `tools/art/bannergen.py`. No external assets (boxes, cones, spheres, prisms), so no licence line.

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row said "bank/market_hall/stables/guild". STALE again (see TOWN_STREET_LANTERN_LADDER.md): bank, stables, guild, market and every tiered building already have t1-t3 glbs. Took the next growth.gd street prop with no art: the banner. `_street_banners` is one 4.8 m pole + one flat box cloth in a livery colour at every tier; `lore_lines.json` has no `see` key for it.

## THE THREE (metres, Z-up, front = glTF +Z = the cloth face the street sees; crossbar along X)
| key | w x d | height | glb |
|---|---|---|---|
| street_banner_t1 | 0.81 x 0.76 | 3.42 | assets/props/street/street_banner_t1.glb (31K) |
| street_banner_t2 | 1.21 x 0.69 | 4.25 | assets/props/street/street_banner_t2.glb (31K) |
| street_banner_t3 | 1.64 x 0.90 | 4.89 | assets/props/street/street_banner_t3.glb (59K) |
Origin = pole centre on the ground. Cloth and crossbar hang in front of the pole on two arms so the pole never hides the cloth.
- WEAR: t1 a leaning grey pole in a ring of stones, a short crooked stick, a sack-cloth rag lashed on with rope, two patches, frayed uneven tongues and a torn side. t2 a squared timber pole on a stone footing, iron bands and brackets, a straight-hemmed dyed red banner with a cream stripe and hem, iron rings, cream tassels. t3 a stepped cut-stone plinth with brass plaque, a turned iron pole with collars and gold finial, an iron crossbar with gold ends, a red heraldic banner with gold bordure and fringe, cream cross, swallow-tail hem, gold tassels.
- COLOUR: the cloth is a fixed red here. The game recolours per livery (`LIVERY_BANNER`); mesh material `R_red` / `R_cloth` is the cloth.

## FIT PROOF
Ground disc as the body; each tier front / side / back + a hero with the KayKit Knight (1.15 m) for scale, plus the three tiers SIDE BY SIDE (`renders/art/town/banner/`, 13 PNGs). Looked at: side-by-side, t1 front (worst case: sparsest, grey on grey), t3 hero. Reads left to right: rag on a stick, dyed banner, heraldic banner. Every PNG asserted opaque with ZERO opaque border pixels. Ladder gate: smallest tier height / sheet height 0.297 (floor 0.16); heights asserted 3.42 < 4.25 < 4.89. Meshes asserted on the ground.
Found and fixed: the first pass put the cloth in the pole's plane, so the pole hid the emblem (as the game's own box does); moved cloth forward on arms. The sheet border assert failed twice (t3 too tall for the frame) until the camera pulled back.

## KNOWN WEAKNESS
t1 is deliberately drab; its cloth and pole are both grey-brown, so at desk distance it reads as a rag, not a flag. Back view shows the pole in front of the cloth (the street side is the front).

## WIRING (game build, not my lane)
`growth.gd _street_banners` builds pole/finial/crossbar/cloth from boxes. To show the ladder: instance `street_banner_t1/t2/t3.glb` by town tier, rotate so glTF +Z faces the road centre (`rotation.y = atan2(-perp.x*side, -perp.z*side)` as the lantern), recolour the `R_red`/`R_cloth` material by LIVERY_BANNER. Content may add a `see` key for town_street_banners.
