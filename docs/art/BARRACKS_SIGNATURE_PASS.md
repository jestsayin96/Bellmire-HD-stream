# BARRACKS SIGNATURE PASS (30 Nov 2026, ~22:00 CT, art lane)

Generator: tools/art/barracksgen.py (`signature()` and prop helpers added). Signature = A BARRACKS IS WHERE MEN KEEP THEIR KIT, AND HOW TIDILY. Content's t1 plaque is "Boots off at the door" and no boot existed in any tier. Wear tracks tier by COUNT, TIDINESS and MATERIAL.

- t1 (The Watch Hut): one pair of boots at the door and one boot fallen over; a bedroll slumped against the east wall; firewood thrown in a heap on the west.
- t2 (The Barracks): two pairs of boots side by side; firewood stacked 3-2-1 (west); a barrel of practice wasters (west); a plain straw archery butt and a plank water trough in the drill yard.
- t3 (The Garrison): three pairs of boots in line; a shield-and-helm rack at the front corner (red and ochre shields, iron bosses); wasters racked; TWO archery butts with painted rings; a cut-stone trough.

All procedural, no pack assets, no licence concern. Pivot, door drift and rack gates unchanged and GREEN (barracksgen verdict GREEN, errors []). Same glb names (town_barracks_t1..t3.glb).

Honest weak spots, by looking: the boots are small and sit beside the bench and rack, so at desk distance they barely read; t1's bedroll is the same. The clear reads are t3's ringed butts and shield rack, t2's straw butt and waster barrel, t1's log heap.

Fit proof: renders/art/town/barracks/<tier>/ front, side, back, three_quarter, `_tiers_side_by_side.png`. Hero stands in every frame. Sheet 434,471 opaque px, 0 clipped border px.

Wiring: none. Same glb names. Game build: signature props sit in the yard (east) and on the west flank and front corner; the t3 shield rack is at x -3.85 (outside the wall corner) and the yard butts at the back of the gravel; runtime props at those spots would double them. The archers and E3PO remain the game build's NPCs.
