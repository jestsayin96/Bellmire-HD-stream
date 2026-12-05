# WATERMILL SIGNATURE PASS (30 Nov 2026, ~19:50 CT, art lane)

Generator: tools/art/watermillgen.py (`signature()` and its prop helpers added). Signature = THE MILL GRINDS GRAIN, AND YOU CAN SEE WHAT GOES IN AND WHAT COMES OUT. Content names the wheel, the stone and the sluice; nothing showed grain or flour. Wear tracks tier by COUNT, TIDINESS and COLOUR.

- t1 (The Race and Wheel): three dull, patched sacks slumped on the west flank (one up, one leaning, one fallen), a split sack with meal spilled from it, and a bucket, east.
- t2 (The Watermill): a pyramid of lying sacks 3-2-1 on the west flank, necks all one way; a wheelbarrow with a sack in it and two flour casks east; flour dust on the doorstep.
- t3 (The Mill on the Ford): twelve clean pale sacks laid square in four even layers on a timber loading stage west; three iron-hooped casks racked on bearers east. No spill, no dust.

All props procedural, no pack assets, no licence concern. Props keep to the flanks and the front strip, inside lm_watermill's plot (x +-4.1249, y -4.854..4.829); the back band belongs to the engine's wheel and the sluice/weir. Each prop group is grounded on its own (a fallen sack does not lift the rest). All watermillgen gates GREEN (front line, roof edge, door leaf x and y, pivot, plot, spec, light, see-through, dress seen).

Honest weak spots, by looking: props are small against the building (a sack is half a metre), so at desk distance the t1 and t2 sets read as small clutter, not as a pile. At t3 the west sack stage is partly hidden behind the cut-stone plinth lip from the three-quarter view; it shows from front and back.

Fit proof: renders/art/town/watermill/<tier>/ front, side, back, three_quarter, `_tiers_side_by_side.png`.

Wiring: none. Same glb names (town_watermill_t1..t3.glb). Game build: check town.gd does not add runtime props on the flanks (x 3.1 to 4.1) that double these. The wheel ladder (t1 open wheel, t2 wooden, t3 iron-shod) is still town.gd's and still unwired.
