# Icons-19: Starter Kit (hub_starter_text)

8 icons at 128px for the Starter Kit hub panel, the one unwired panel with no art. Generator: `tools/art/hubicons19.py` (framework of hubicons18.py). Outputs: `assets/icons/starter/` and `web/icons/starter/`.

Plainness is the voice. Wear tracks state: the kit waiting at the post is a rope-tied sack on a plank; handed over it is plain steel, leather and two coins, no gilt; the first steps climb from a bare peg to a quest board, a lantern at the scar's mouth, and the lit door home (rare rim).

| key | name | rarity | opaque | span | subject |
|---|---|---|---|---|---|
| starter_kit_waiting | Starter Kit: Bundle at the Post | common | 0.241 | 0.793 | 0.219 |
| starter_kit_handed | Starter Kit: Handed Over | uncommon | 0.211 | 0.887 | 0.198 |
| starter_step_wear | First Step: Put On Your Gear | common | 0.209 | 0.637 | 0.082 |
| starter_step_quest | First Step: Take a Quest | uncommon | 0.272 | 0.641 | 0.163 |
| starter_step_delve | First Step: Go Down the Scar | uncommon | 0.398 | 0.77 | 0.353 |
| starter_step_return | First Step: Come Back Up | rare | 0.35 | 0.73 | 0.31 |
| starter_new_enlisted | New to Bellmire: The Roll | common | 0.208 | 0.887 | 0.201 |
| starter_potion_oil | Starter Kit: Potion and Oil | common | 0.227 | 0.848 | 0.209 |

## Checks
- Every 256 and 128 render asserted opaque and border-clear (border alpha < .02). All 8 passed. Subject-without-plinth check passed.
- Fit proof: front / side / back views of the four weakest (handed, wear, potion_oil, waiting) in `renders/art/hub19_icons/_views_front_side_back.png`, looked at. Flat items were scaled up (GROW) after the first sheet read small.

## Wiring for the game/hub build
Hub Starter panel: kit not handed -> starter_kit_waiting; kit_given -> starter_kit_handed; consumables line -> starter_potion_oil; first-steps list -> starter_step_wear / _quest / _delve / _return; "New to Bellmire" recent list -> starter_new_enlisted. Path `icons/starter/<key>.png`.
