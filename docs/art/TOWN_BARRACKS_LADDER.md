# Town Barracks — Tier Ladder

**Filed:** 29 Nov 2026, ~10:55 CT. Art lane.  
**Generator:** `tools/art/barracksgen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content)

| Tier | Name           | Lvl | Description |
|------|----------------|-----|-------------|
| t1   | The Watch Hut  |  1  | A low timber hut, a spear rack, a brazier. |
| t2   | The Barracks   |  5  | A timber barracks with a fenced yard, straw dummies, a flag. |
| t3   | The Garrison   |  9  | A stone barracks and a gravelled yard, archers on the roof, E3PO's post on the wall. |

## Growth Mode: FREE (not monotonic)

t2 and t3 are both two storeys under the same 8.25 m-span tile roof, so both
ridge at the same height and the silhouette height does not grow t2→t3. The
progression is material (plaster → uneven brick ALL THE WAY UP, because
content's crier is "RAISED IN STONE", not "stone below, beam above"), length,
yard and dressing. The monotonic gate is NOT carrying this sheet — MY EYE IS.

## Note on Content's t3 — Two Things Are Not Mesh

"Archers on the roof" — an archer is an NPC, not a landmark mesh. The mesh
carries the PLACE an archer stands: a roof-edge hoarding walk, railed, reached
by an exterior stair. The archers are the game build's to spawn.

"E3PO's post on the wall" — likewise a named NPC's station. t3 carries a
raised sentry post on the yard wall. The post is the mesh; the sentry is not.

## Measurements

| Tier | Footprint | Storeys | Core dims (m)        | Full dims (m)         | GLB (MB) | Tri    | Obj |
|------|-----------|---------|----------------------|-----------------------|----------|--------|-----|
| t1   | 6×4       | 1       |  7.54 × 4.40 × 6.20 |  7.54 ×  5.50 × 6.21  | 1.047    |  1,959 |  45 |
| t2   | 6×8       | 2       |  8.25 × 9.99 × 11.14| 14.39 × 10.12 × 11.16 | 1.248    |  9,480 | 109 |
| t3   | 6×10      | 2       |  9.36 × 12.16 × 11.15| 17.18 × 12.45 × 11.34| 1.711    | 36,862 | 164 |

## Pivot Contract

All three tiers pass the pivot gate:
- `core_centre_dx_dy` = [0, 0] for all tiers
- `base_dz_m` = 0 for all tiers
- Door on centre bay at x=0 in every tier
- `half` is from t3's roof extent (the game build must take this)

## Tier Separation — What I Saw

**ROOF:** t1 is authored thatch, heavily sagging. t2/t3 are MegaKit round tile.
Thatch-to-tile reads clearly at every distance.

**MASS:** t1 is a single-storey hut (silhouette 196×233px on the sheet). t2/t3
are two-storey (360×373px and 373×487px). The jump from one storey to two is
the loudest read.

**WALL:** t1 is plaster with wood corners. t2 is plaster both storeys with
shutters. t3 is uneven BRICK both storeys — content's "raised in stone" goes
all the way up, unlike the inn's "stone below, beam above".

**THE RACK:** The piece that makes it a barracks. t1: 3 spears with ONE OUT OF
ITS SLOT and leaning (10 rack objects). t2: 6 spears, square (16 rack objects).
t3: 8 spears plus a bill (22 rack objects). Rack visible in all three tiers
on the sheet (1886/2995/3308 px).

**DRESSING:** t1 has a brazier. t2 adds a fenced dirt yard, two straw dummies,
a flag. t3 adds the hoarding walk (5426 px visible in three-quarter view),
sentry post, gravel yard.

## Solidity (see-through test)

| Tier | Silhouette px | Hole px | Hole frac | See-through cap |
|------|---------------|---------|-----------|-----------------|
| t1   |  99,163       |  4,592  |  4.4%     | 18%             |
| t2   |  76,102       | 14,937  | 16.4%     | 18%             |
| t3   |  70,300       | 11,298  | 13.9%     | 30%             |

t2's higher hole fraction is the fenced yard openings and upper-storey windows.
t3's elevated cap is deliberate — the hoarding walk's gaps are part of the design.

## Sheet Gates (side-by-side tier sheet)

- **Blank:** 395,508 opaque px ✓
- **Border:** 0 alpha px on 1-px frame ✓
- **Subject seen:** 268,410 moved px ✓
- **Labels:** all carry ink (t1=2240, t2=2844, t3=2832 px) ✓
- **Silhouette growth:** t1=30,647 → t2=75,639 → t3=96,972 px (monotonic) ✓
- **Rack seen:** all three tiers (1886/2995/3308 px) ✓

## Renders

- Side-by-side sheet: `renders/art/town/barracks/_tiers_side_by_side.png` (1860×820)
- Per-tier views (front, three_quarter, side, back): `renders/art/town/barracks/<tier>/`
- Each at 1280×1160, all with border=0 and subject/hero visible

## Wiring the Game Build Must Do

The barracks tiers are already imported (`.glb.import` files exist for all
three). `mesh_see` lines exist (commit 3ffe5588). The game build must take
t3's `half` from this report for plot sizing. `lm_barracks.glb` is the
original landmark and is NOT superseded — it stays as-is.

## Asset Sources

MegaKit CC0: walls, roof (round tile), floor, fence. All authored pieces
(spear rack, brazier, straw dummies, flag, hoarding walk, sentry post) are
procedural geometry in `barracksgen.py`. No CC-BY or restricted assets.
