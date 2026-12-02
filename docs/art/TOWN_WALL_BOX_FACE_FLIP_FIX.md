# TOWN WALL-BOX FACE-FLIP FIX

**When:** 29 Nov 2026 17:49 CT
**What:** Fixed wall_box() W/E rotation in hallgen.py — stone faces now show outboard on hall, inn and barracks side walls.

## The defect

`hallgen.wall_box()` placed W-wall modules at rotation `+π/2` and E-wall modules at `-π/2`.
The wall module's outward (stone) face points local −Y.
Rotating (0,−1,0) by +π/2 at x=−W/2 gives world (+1,0,0) → stone faces INBOARD.

All three buildings that call `wall_box()` shipped with plaster outboard and stone inboard on their long (W/E) walls:
- town_hall_t1, t2, t3
- town_inn_t1, t2, t3
- town_barracks_t1, t2, t3

The chapel already had a local fix (`SIDE_WALL_RZ`) and was NOT affected.

## The fix

In `hallgen.py:wall_box()`, lines 430–431:

**Before:**
```python
place(picker('W', j, s), (-W / 2.0, y, z), math.pi / 2.0, objs)
place(picker('E', j, s), (W / 2.0, y, z), -math.pi / 2.0, objs)
```

**After:**
```python
place(picker('W', j, s), (-W / 2.0, y, z), -math.pi / 2.0, objs)
place(picker('E', j, s), (W / 2.0, y, z), math.pi / 2.0, objs)
```

Signs swapped. Now matches chapelgen's proven `SIDE_WALL_RZ = {"W": -π/2, "E": +π/2}`.

## Re-export

All 9 tier meshes re-exported via their generators (hallgen, inngen, barracksgen).
All three generators returned GREEN gate verdicts.

| Building  | T1 dims (m)        | T2 dims (m)          | T3 dims (m)           |
|-----------|--------------------|----------------------|-----------------------|
| Hall      | 5.48 × 6.96 × 5.46 | 8.25 × 11.05 × 11.34 | 13.80 × 15.71 × 22.41 |
| Inn       | 7.59 × 7.14 × 6.32 | 13.39 × 9.99 × 11.16 | 15.32 × 12.16 × 11.16 |
| Barracks  | 7.54 × 5.50 × 6.21 | 14.39 × 10.12 × 11.16 | 17.18 × 12.45 × 11.34 |

Side-by-side tier sheets re-rendered for all three buildings. Stone faces now visible outboard on W/E walls in all renders.

## Files changed

- `tools/art/hallgen.py` — wall_box() rotation fix (2 lines)
- `assets/buildings/town_hall_t{1,2,3}.glb` — re-exported
- `assets/buildings/town_inn_t{1,2,3}.glb` — re-exported
- `assets/buildings/town_barracks_t{1,2,3}.glb` — re-exported
- `renders/art/town/hall/` — re-rendered
- `renders/art/town/inn/` — re-rendered
- `renders/art/town/barracks/` — re-rendered
