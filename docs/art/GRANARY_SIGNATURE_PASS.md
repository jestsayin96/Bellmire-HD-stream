# GRANARY SIGNATURE PASS (30 Nov 2026, ~20:45 CT, art lane)

Generator: tools/art/granarygen.py (`signature()` and prop helpers added). Signature = THE GRAIN IS KEPT HERE, AND YOU CAN SEE HOW. The granary's t2 and t3 floors stand 0.95 m in the air (staddles, plinth) and until now their doors had NO WAY UP to them. Wear tracks tier by COUNT, TIDINESS and COLOUR.

- t1 (The Grain Loft): loose grain heaped on the dirt, a winnowing basket and a leaning flail (west); a slumped patched sack, a fallen one and a spill (east); grain trodden out of the door.
- t2 (The Granary): two stone mounting steps up to the barred door (the way up the staddles); sacks laid 2-1 on a pallet, necks one way (west); a hooped measure, a shovel against the wall and a stood sack (east).
- t3 (The Great Granary): a cut-stone loading dock with a timber deck across both iron-bound doors, a stair at its east end; eight clean pale sacks laid square in four layers on the dock; sacks squared on a pallet (west); a measure (east). The carts stay town.gd's runtime yard (a 4 m wagon does not fit the plot; see the file header).

All props procedural, no pack assets, no licence concern. All inside lm_granary's plot (x +-4.1249, front -4.854); granarygen gates GREEN (front line, roof edge, door leaf, pivot, plot, spec, light, see-through, dress seen). Pass 1 went RED on t1 plot X (-4.148) from the grain heap; moved it in.

Honest weak spots, by looking: t1's props are small and the grain heap barely reads at desk distance; t2's steps and t3's dock are plain pale stone, flat-looking against the textured walls. The t3 dock and sacks are the one clear read.

Fit proof: renders/art/town/granary/<tier>/ front, side, back, three_quarter, `_tiers_side_by_side.png`. Sheet: 420,944 opaque px, 0 border alpha px, silhouettes 51,678 -> 81,447 -> 119,922.

Wiring: none. Same glb names (town_granary_t1..t3.glb). Game build: the granary is also every farm barn (town.gd:3098); check no runtime props at x +-3.1..4.1 on the flanks double these, and note the t2/t3 steps/dock occupy the front 0.8 m (y to -4.82), so the runtime yard prop at `front + f*1.6` should clear them.
