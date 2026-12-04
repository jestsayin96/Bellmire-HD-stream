# TOWN PLAN - T1 / T2 / T3 SIDE BY SIDE (DRESSED)

Filed 1 Dec 2026, ~16:55 CT. Art lane, branch `art`. Answers the offer in TOWN_PROGRESSION_PROOF_ART_READ.md
("art can render a three-tier town plan from the layout data"): a clean capture with no 4-up broadcast layout
and no stale Chronicle banner.

## What it is
`tools/art/townlayout.py --tiers 1,2,3 --dress`: the 19 real shipped `assets/buildings/town_*_t<k>.glb`, on IDENTICAL
slots (fixed from the larger tier), so only the buildings change. Representative plan, NOT town.gd's own coordinates.
`--dress` mirrors town.gd _dress() (kit textures by material name).
Sheets: `renders/art/town_plan_t123/TIERS_123_tq.png` (three-quarter), `TIERS_123_top.png` (plan), `TIERS_123_sq.png` (square close).

## What I looked at
- T1: thatch/turf roofs, low huts. T2: terracotta tile on the houses, the hall rises. T3: denser and taller (hall court, chapel, mage tower).
  The ladder reads in the three-quarter view without counting buildings. T2 vs T3 is the weaker read: both tile; the difference is height and the hall/chapel mass.
- WORST CASE, MINE: my first pass omitted `--dress` and rendered house_a..d flat white at T2/T3 (right-hand column). That was the
  harness, not the meshes. Re-run dressed: all houses textured. Do not render this plan without `--dress`.

## Checks
All nine PNGs have town pixels (>1.4M opaque each). Border alpha >0.05: ZERO in tq and top (nothing clipped).
`sq` is a ground close-up, so ground reaches the frame edge (3336/6400 border px) by design; no building touches it.

## Wiring (game build, not my lane)
None required. This is proof imagery. The game's own capture still needs the HUD refresh / Chronicle hiding noted in the S244 read.
