# SAWMILL SIGNATURE PASS (30 Nov 2026, ~18:25 CT, art lane)

Generator: tools/art/sawmillgen.py (signature() and its prop helpers added). Signature = THE SAWMILL TURNS LOGS INTO TIMBER, AND YOU CAN SEE THE STOCK. Content names the pit, the wheel and the wagon; nothing showed the wood. Wear tracks tier by SHAPE and TIDINESS.

- t1 (The Pit Saw): three bark-on logs jumbled west of the pit, one propped crooked on the other two; a drift of sawdust beside the pit on the east; a sawhorse with a half-cut plank behind the lean-to. All on the ground, nothing racked.
- t2 (The Sawmill): west flank, five bark logs of one length stacked 3 over 2 with end grain showing; at the back, eight layers of sawn planks stickered on three bearers (slightly ragged), and a smaller sawdust heap.
- t3 (The Lumberworks): west flank, squared sawn beams racked 3-2-1 and banded with two iron straps, then ten square layers of planks stickered on bearers. No bark, no sawdust heap, nothing leans. Beams are tinted warm so they separate from the stone (the workshop pass's ashlar lesson).

All props procedural, no pack assets, no licence concern. All sawmillgen gates GREEN (front line, roof edge, door leaf, plot x and y, pivot, spec-breach, see-through, wheel, saw, dress seen, lit). Props are in the dress list.

Defect found by looking: first west-flank render showed the t2 log stack floating at window height. Cause: my log builder translated the cone along y BEFORE rotating it, so the offset became vertical and the group-grounding step then lifted the logs relative to the planks. Fixed (translate along the cone axis, then rotate; end-grain caps flipped to the outward side). Re-rendered.

Fit proof: renders/art/town/sawmill/ per tier front/side/back/three_quarter, `_tiers_side_by_side.png`, and `_west_flank_t1_t2_t3.png` (the flank the sheet camera cannot see; script tools/art/_sm_west_look.py; image order is t3, t2, t1 left to right because the camera looks from the west). Flank view edge columns and rows carry no subject pixels (redness 0.004 left/right, 0 top/bottom); subject fills about 19 percent of the frame.

Note: the sheet caption still says "plank stacks, log piles and the water are not meshed - town.gd builds the stacks at runtime". That caption predates this pass and now only holds for the runtime stacks; the meshed stock here is additional. Game build: if town.gd also spawns plank/log stacks at runtime at the west flank or back of lm_sawmill, check for doubling.

Wiring: none. Same glb names (town_sawmill_t1..t3.glb); the game build picks the new meshes up on pull.
