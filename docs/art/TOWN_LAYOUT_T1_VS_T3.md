# TOWN LAYOUT - TIER 1 vs TIER 3, SAME PLAN (30 Nov 2026, art)

Proof that the town visibly changes as it grows. `tools/art/townlayout.py` lays the 21 shipped
`assets/buildings/town_*_t<k>.glb` (well + 20 buildings) on ONE fixed three-ring plan and renders
tier 1 and tier 3 on identical ground. Slots are taken from the larger tier, so only the buildings change.

Sheets (t1 left, t3 right): `renders/art/town/layout/town_t1_vs_t3_{top,tq,sq}.png`
(top-down ortho, 3/4 ortho, close perspective on the square). Singles are beside them.

NOT the game's coordinates - town.gd places procedurally. This is a representative plan; wiring is unaffected.
Wall (segment piece) not placed. Market is shown at t1/t3 (it has a t4 too).

READ: t1 = thatch, bare timber, open frames, dark mine mouth. t3 = red tile, cut stone, towers, steam, banners.
OBSERVED, NOT FIXED: several t3 houses/the barracks read near-white under the sun at the wide view (plaster
overexposure at sun 4.0 in this harness). Worth a look in-engine before anyone calls it a texture fault.

GATES: blank (opaque > 20% of frame) and border (zero alpha on 1-px frame) pass on top and tq for both tiers
(border 0.0). The close `sq` view fills the frame with ground by design, so only the blank gate applies there.
Opaque px: t1 top 2485208, t3 top 2485208.
