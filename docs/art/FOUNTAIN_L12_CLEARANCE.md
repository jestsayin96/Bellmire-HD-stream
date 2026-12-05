# FOUNTAIN_L12_CLEARANCE - does the t4 fountain (4.48 m) fit the square at L12?  YES.
1 Dec 2026, ~14:50 CT. Art lane, measure only. No wiring, no change to any glb.

WHAT I CHECKED FOR FIRST: the work plan's ART row (polish within the freeze) and the fountain doc's open item "clearance of the 4.48 m
footprint against the square's neighbours". Engine geometry read from scripts/town.gd: well on the market hex-cell centre, six stalls on a
13.5 m ring at the mid-angles between hex neighbours (each carved 2.6 m radius, the well 2.2 m), the t4 market (14.73 x 9.30 m) standing on
the stall slot with the most room, front to the well, centred on that slot (pivot = footprint centre).

## Numbers (real shipped glbs, tools/art/squareclear.py, renders/art/square_clear_t4/square_clear.json)
- well_t4 radius 2.24 m, sits on z=0.
- t4 market nearest vertex to the well centre 8.90 m -> GAP fountain to market 6.66 m.
- Nearest other stall carve to the fountain edge 8.66 m.
- Market t4 to its two neighbouring stall carves: 2.24 m and 3.10 m (positive, but the tightest spot in the square; the market, not the fountain).
- Fountain vs the well's 2.2 m nav carve: 2.24 m is 4 cm wider. Cosmetic; the carve is the game's.
Verdict: at L12 the fountain clears every neighbour in the square by more than 6 m. WELL_TIER_SCALE can stay 1.0.

## Fit proof
Plan, three-quarter and side, headless Blender 5.2, with Knights beside the fountain bench and on the market front (feet on the ground,
2.54 m tall as the unscaled kit mesh). All three PNGs asserted non-blank, border alpha 0. I looked at all three. My first side shot floated the
Knights a metre up (whole-body bbox); fixed by standing them on the lowest leg vertex and re-shot.

## Still not mine
scripts/town.gd _show_well_tier cap 3 -> 4 (game build). The art plan layout is representative, not the engine's procedural plots, so
a house plot could still crowd the square; the 13.5 m ring leaves roughly one hex (14 m) to the nearest house centre. Godot screenshot stays the
game build's.
