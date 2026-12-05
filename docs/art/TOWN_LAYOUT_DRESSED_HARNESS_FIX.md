# TOWN LAYOUT PROOF - THE WHITE HOUSES WERE MY HARNESS, NOT THE MESHES (30 Nov 2026, art)

The 11:58 layout proof showed house A-D at tier 3 (and some others) near-white. I logged it "OBSERVED, NOT FIXED".
Cause, found by reading the glb material tables: house_a..d t1/t2/t3 ship KIT material NAMES with flat 0.8 grey
and NO texture (housegen.py says so on purpose: town.gd _dress() swaps each name for the shared kit .tres in-engine).
The harness never ran that swap, so sun 4.0 on 0.8 grey blew out. The meshes are correct; no art change needed.

FIX (harness only): `townlayout.py --dress` mirrors _dress(): any untextured kit-named material gets its
assets/kit/textures T_*_BaseColor (or the .tres flat colour for metal/vine/glass). Already-textured glbs untouched.
Re-render: `renders/art/town/layout_dressed/` (top, tq, sq per tier + t1_vs_t3 sheets for tq and sq).
Result: t3 houses read red tile + plaster, as the game will show them. The committed undressed set is left for comparison.

GATES: opaque > 20% and 1-px border zero-alpha pass on top and tq, t1 and t3 (border 0.0). sq fills with ground by design (blank gate only).
Opaque px t1/t3: top 2485208, tq 1878673.
STILL PALE at t3 wide view: barracks, granary, one tower - they are textured (pink plaster/rock), not blown out. Judge in-engine.
WIRING: none. Game build: nothing to do for this item.
