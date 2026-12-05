# WELL SIGNATURE PASS (1 Dec 2026, ART)

Town ladder, next building after the houses: the well. Every other town ladder already had a signature pass.
Generator `tools/art/townbuild.py` (WELL_SIG=0 builds the old mesh), gate `tools/art/_wellsig_gate.py`.

WHAT IT SHOWS (what a well is FOR, worn by tier)
- t1 The Well: slopped puddle, a second bucket kicked on its side with the bottom stove in, a coil of rope.
- t2 The Well Kept: a stone drinking trough with water in it, two pails upended on the cobbles.
- t3 The Fountain: two bronze cups on chains at the rim, spill water on the kerb step.

GATE (with/without, same generator, same cameras): GREEN 3/3. Moved px best view: t1 28709, t2 5629, t3 1980
(floor 500). Footprint growth x/y: t1 0.029/0.0, t2 0/0, t3 0/0. Border alpha 0 on all 12 views. Pivot and
base_dz unchanged, so the game build's swap at the unmoved spawn point still holds.

SAID PLAINLY: t3 is the weakest. Two small cups and puddles read at desk distance, not stream distance.
FAULT CAUGHT ON THE WAY: first t1 props grew the footprint 0.249 m, which also reframed the camera and made
the pixel gate meaningless (101k px "moved"). Props pulled inside the old radius; gate now also checks growth.
WIRING: none. Same GLB paths assets/buildings/town_well_t{1,2,3}.glb.
