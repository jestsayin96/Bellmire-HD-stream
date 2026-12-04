# Icons-20: Reputation (hub_reputation_text)

8 icons at 128px for the Reputation hub panel. Generator: `tools/art/hubicons20.py` (framework of hubicons19.py). Outputs: `assets/icons/reputation/` and `web/icons/reputation/`.

Plainness is the voice. Wear tracks state: the same stone doorway at every standing. Stranger: shut, barred with an iron strap. Known: ajar, a slit of light. Friendly: open, a loaf on the step. Trusted: a brass key on the peg. Valued: a pewter cup on the hearth table. Cold: shutters up, a heap of ash. Hostile: barred with crossed planks and a red wax mark. No figures.

| key | name | rarity | opaque | span | subject |
|---|---|---|---|---|---|
| rep_stranger | Standing: Stranger, Door Shut | common | 0.313 | 0.688 | 0.246 |
| rep_known | Standing: Known, Door Ajar | common | 0.313 | 0.688 | 0.247 |
| rep_friendly | Standing: Friendly, Loaf on the Step | uncommon | 0.292 | 0.648 | 0.253 |
| rep_trusted | Standing: Trusted, Key on the Peg | uncommon | 0.304 | 0.664 | 0.25 |
| rep_valued | Standing: Valued, Cup at the Hearth | rare | 0.292 | 0.648 | 0.267 |
| rep_cold | Standing: Cold, Ash and Shutters | common | 0.328 | 0.688 | 0.284 |
| rep_hostile | Standing: Hostile, Door Barred | uncommon | 0.313 | 0.688 | 0.246 |
| rep_perk | Standing: What Good Name Buys | rare | 0.191 | 0.82 | 0.173 |

## Checks
- Every 256 and 128 render asserted opaque and border-clear (alpha < .02), subject-without-plinth check, span > .6. All 8 passed.
- Fit proof: front / side / back of the four worst (cold, hostile, trusted, perk) in `renders/art/hub20_icons/_views_front_side_back.png`, looked at. First sheet showed glow blown to white, hostile planks yawed out of the frame and ash reading as snow; all three fixed and re-rendered.
- Known limit: the back of a door icon is a dark void (the doorway is a frame, not a room). Icons are used front/3-quarter only.

## Wiring for the game/hub build
Hub Reputation panel: state_stranger/known/friendly/trusted/valued/cold/hostile -> rep_stranger/rep_known/rep_friendly/rep_trusted/rep_valued/rep_cold/rep_hostile; perk_title/perk_line -> rep_perk. Path `icons/reputation/<key>.png`.
