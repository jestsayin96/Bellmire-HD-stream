# BATHHOUSE SIGNATURE PASS 2 - steam, flues, sign (art lane, 30 Nov 2026, ~08:50 CST)

## Checked first
Prior note (BUILDING_WORLD_BOUNDS_AUDIT.md) said the tubs hide under the roof overhang and the bathhouse still reads like the guild at game camera,
and t2/t3 had identical bounds (8.25x9.68x8.06). Asked for a taller signature. Took that.

## Made (tools/art/specialtiergen.py: signboard(), flue(), steam(), pipe())
- t1: plain wood board over the door, ONE cold chimney, no steam (a washhouse).
- t2: bigger board with a blue water-drop panel, boiler cask piped to roof, one tall flue with a 3-puff plume.
- t3: stone board with drop panel, twin stone boilers, TWO tall flues with 5- and 3-puff plumes. Height 8.02 -> 11.18 m (t2 and t3 no longer share a height).
Steam is real geometry (MI_Steam, alpha 0.62), so it exports in the .glb.

## Fit proof
Front/side/back/hero x3 plus side-by-side, 1024 px, headless Blender 5.2. Every PNG asserted opaque>100, border==0, >6% of frame (all passed; log renders/art/_bath_sig3.log).
Looked at t3 front, t1 front, t3 back, side-by-side: upright, front (-Y Blender = +Z game) to camera, standing on the ground plane.
Dims: t1 7.13x9.56x6.31, t2 8.25x9.68x8.02, t3 8.29x9.68x11.18. Plot half-width 4.01 - t3 is 8.29 wide (0.28 over; the roof overhang, same as before).

## Honest verdict
Steam is what reads at game distance: cold -> one puff -> two plumes. The sign is small; it reads on t3 and barely on t1. First sign placement (side bracket) was
hidden by the fence and the eave in all three tiers - the render showed it, so it moved over the door. The boilers sit at the left flank under the overhang and are NOT
visible from front or back; only from the side. Puffs are low-poly spheres - look like balloons up close.

## Wiring (game build)
None. town_bathhouse_t1/t2/t3.glb re-exported in place, same names and door markers. t3 is now 11.18 m tall (was 8.06): check it against the town camera.
