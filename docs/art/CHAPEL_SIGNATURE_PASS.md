# CHAPEL SIGNATURE PASS (1 Dec 2026, ~00:50 CT, art lane)

Generator: tools/art/chapelgen.py (`signature()` and prop helpers added). Signature = A CHAPEL IS WHERE THE SICK ARE LAID AND THE DEAD ARE KEPT, AND HOW READY IT IS FOR EITHER. It is the healer's landmark and carries System 14's grave round, yet no tier showed a cot, a bier or a herb. Wear tracks tier by MATERIAL and READINESS.

- t1 (The Chapel): a straw cot with a grey blanket thrown down by the door; a plain wooden bucket; a spoil heap with the spade left standing in it on the west flank.
- t2 (The Chapel and Bell-Tower): a plank bier on trestles under linen (east of the tower); herbs drying on a timber rack (west); a hooped rain-barrel; a small neat heap with the spade.
- t3 (The Temple of the Scar): a cut-stone bier under linen with a candle at each end; a stone font; two stone-edged herb beds.

All procedural, no pack assets, no licence concern. Graves are NOT meshed: town.gd builds them outside the plot. Pivot, front line, door drift, plot and see-through gates unchanged and GREEN (chapelgen verdict GREEN, errors []). Same glb names (town_chapel_t1..t3.glb).

Gates added: `sig_seen_three_quarter` renders each tier with and without the props through one camera. Moved px: t1 681, t2 1019, t3 1803 (floor 250). Two plot-fit errors caught and fixed on the way: earth heaps sunk below the ground (base z -0.24) and a heap past the west plot edge (x -5.25).

Honest weak spots, by looking: the props are small against a 19 m tower at desk distance. The clear reads are t3's stone bier with candles, font and green beds, and t2's bier. t1's cot reads as a yellow smear. The t1 and t2 spoil heaps and spades sit on the WEST flank, which the east-facing side camera and the three-quarter never see, so they are not in the fit proof frames.

Fit proof: renders/art/town/chapel/<tier>/ front, side, back, three_quarter, and `_tiers_side_by_side.png`. Hero stands in every frame. Sheet 466,009 opaque px, 0 clipped border px.

Wiring: none. Same glb names. town.gd's runtime graves and bell are outside this pass; the cot/bier sit in front of the street wall, so runtime props at x -4.5..4 in front of the chapel would double them.
