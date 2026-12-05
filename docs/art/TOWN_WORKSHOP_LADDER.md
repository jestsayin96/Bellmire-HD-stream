# Town Workshop — Tier Ladder

**Filed:** 29 Nov 2026, ~11:05 CT. Art lane.  
**Generator:** `tools/art/workshopgen.py`  
**Engine:** BLENDER_EEVEE (Blender 5.2.3 LTS)  
**Verdict:** GREEN — zero errors, all gates passed.

## The Spec (from content)

| Tier | Name                   | Lvl | Description |
|------|------------------------|-----|-------------|
| t1   | The Smith's Shed       |  1  | A lean-to forge, an anvil on a stump, a glowing coal bed. |
| t2   | Craft Row              |  2  | Several workshops trailing smoke, a sign over each door. |
| t3   | The Guildhall of Crafts|  3  | A big stone hall, chimneys, a shopfront, a covered yard. |

## Growth Mode: MONOTONIC

Height grows at every step: t1 is an open lean-to (4.98m), t2 is a row of
workshops (7.32m), t3 is a two-storey guildhall (13.20m). The largest jump in
silhouette area in the whole town ladder: 25,638 → 89,670 → 161,373 px.

## Measurements

| Tier | Storeys | Dims (m)               | GLB (MB) | Tri    | Obj |
|------|---------|------------------------|----------|--------|-----|
| t1   | 0       |  6.34 ×  6.10 × 4.98  | 0.074    |    392 |  56 |
| t2   | 1       |  9.13 × 12.74 × 7.32  | 1.259    | 29,116 |  77 |
| t3   | 2       |  9.95 × 14.13 × 13.20 | 1.893    | 52,218 | 155 |

## Tier Separation — What I Saw

**MASS:** The loudest progression in the town. t1 is an open lean-to with an
anvil (0 storeys, 33% see-through — it IS a shed). t2 is a closed row of
workshops (1 storey). t3 is a proper two-storey stone guildhall.

**WALL:** t1 has no walls (lean-to). t2 is plaster/timber with signs. t3 is
stone with chimneys and a shopfront. The t1→t2 jump from open to closed is
the most dramatic wall change in the town.

**HOLE FRACTION:** t1 at 33% is deliberate — a smith's shed is an open-air
structure so the forge reads from outside. t3 at 0.2% is nearly solid — a
guildhall should look impregnable.

## Sheet Gates

- **Blank:** 436,766 opaque px ✓
- **Border:** 0 alpha px ✓
- **Subject seen:** 332,601 moved px ✓
- **Labels:** all carry ink (t1=3540, t2=3472, t3=3948 px) ✓
- **Silhouette growth:** t1=25,638 → t2=89,670 → t3=161,373 px (monotonic) ✓

## Renders

- Side-by-side sheet: `renders/art/town/workshop/_tiers_side_by_side.png`
- Per-tier views: `renders/art/town/workshop/<tier>/`

## Wiring the Game Build Must Do

The workshop tiers are imported. The game build must wire the tier swap.

## Asset Sources

MegaKit CC0: walls, roof, floor. Authored pieces (anvil, forge, coal bed,
signs, chimney stacks, shopfront) are procedural geometry in `workshopgen.py`.
No CC-BY or restricted assets.
