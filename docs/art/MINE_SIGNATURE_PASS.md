# MINE SIGNATURE PASS (30 Nov 2026, ~18:45 CT, art lane)

Generator: tools/art/minegen.py (`signature()`, `_heap()`, `_bay()` added). Signature = THE MINE DIGS ROCK, AND YOU CAN SEE WHAT COMES OUT. Content names the portal, the windlass and the headframe; nothing showed the spoil or the ore. Wear tracks tier by COUNT, TIDINESS and COLOUR.

- t1 (The Dig): a slumped, jumbled spoil heap beside the scrape (dirt brown), a wicker basket, a pick hung on the east prop.
- t2 (The Mine): a smaller spoil tip west, a separate rust-red ore heap east (spoil and ore are kept apart), a wheelbarrow.
- t3 (The Deep Mine): ore sorted by grade into two dressed-stone bays (rust and pale blue-grey) filled in level squared layers, and pit props racked square and banded west of the winding house. No heap, nothing leans.

All props procedural, no pack assets, no licence concern. All props sit behind the mouth face (y >= 0.1), outside the 3.0 x 3.4 m opening, inside the 9.0 m clearance radius. Props are in the dress list. All minegen gates GREEN (mouth plane, pivot, opening, front keep-clear, plot radius, spec-breach, see-through, sheave, light, dress seen, ladder growth, red proof).

Defects found by gates and fixed: (1) PIVOT DRIFT, base z -0.078, tilted heap rocks dipped below ground; lifted 0.09. (2) LIGHT NOT SEEN, 58 px vs floor 60 on t3: my first bay positions widened the frame (12.4 to 15.9 m) and shrank the brazier flame; bays pulled in (width 14.9 m) and the flame box enlarged 0.44 to 0.54 (a small change to existing art, t3 only).
Honest weak spot, by looking: at t3 the bays stand low behind the two bins, so from the front only the rust ore reads clearly; the blue-grey bay is mostly hidden. They show from the back/high view.

Fit proof: renders/art/town/mine/<tier>/ front/side/back/three_quarter, `_tiers_side_by_side.png`, and `_back_high_t3_t2_t1.png` (view from behind and above, script tools/art/_mn_look.py; image order t3, t2, t1 left to right).

Wiring: none. Same glb names (town_mine_t1..t3.glb). Game build: town.gd spawns rocks, rails and a wagon at runtime; check the east-side clearance (x 5 to 7) is not doubled by runtime rocks.
