# MARKET SIGNATURE PASS (1 Dec 2026, ART)

Town ladder: the last building without a signature pass (the wall is the only one left). Generator
`tools/art/marketbuild.py` (MARKET_SIG=0 builds the old meshes), gate `tools/art/_marketsig_gate.py`.

WHAT IT SHOWS - a market is for agreeing what a thing weighs; the wear is how much the town has paid to agree
- stage 1 Rope and Trestles: an upturned crate for a seat, a sack of roots tipped out, a cracked pot and its shards.
- stage 2 Awnings: a hand-barrow with two baskets parked in the lane, a set of five iron weights on a flat stone.
- stage 3 The Cobbled Market: the STANDARD MEASURE - iron-banded stone bushel on a plinth with the strike-stick
  chained to it; a stone trough; a wooden lantern post at the lane mouth.
- stage 4 The Market District: the PUBLIC BEAM - stone posts, lintel, beam on chains, two pans (sack / stone weight);
  two iron lantern posts at the district edge.

GATE (with/without, same generator, same cameras): GREEN 4/4. Best-view moved px: s1 9086, s2 4476, s3 3829,
s4 6903 (floor 500). Footprint growth x/y 0.0/0.0 on all four (first draft put s4 lantern posts out 0.047 m; pulled in).
Border alpha 0 on all 16 views + both sheets. Pivot and base_dz unchanged.

SAID PLAINLY (looked at the pictures, worst case first):
- stage 1 props sit behind the trestles and are dark at 3/4 - they pass the pixel gate and are weak by eye.
- stage 4 beam is behind the shopfront row in the back view; readable at 3/4 only as a grey frame by the hall.
- stage 3 measure reads between the rows as a dark drum; the trough/lantern are small.
Not a fix for these this run; a future pass may move the beam to the lane mouth.
WIRING: none. Same GLB paths assets/buildings/town_market_t{1..4}.glb.
