# Icons-21: Gold Sinks (hub_gold_sinks_text)

8 icons at 128px for the Where Gold Goes hub panel. Generator: `tools/art/hubicons21.py` (framework of hubicons20.py). Outputs: `assets/icons/gold_sinks/` and `web/icons/gold_sinks/`; 256px renders in `renders/art/hub21_icons/`.

Plainness is the voice: each icon is the thing the gold buys, nothing else. Repair is a notched blade on the bench with a hammer and whetstone. Forge is a glowing bar on the anvil. Oil is one flask. Respec is a signpost at a fork in the road. Reroll is three dice on a trestle. Dye is cloth hung over the vat. Room is a straw bed with a key on the stool. Tax is the town chest with a ledger and a red wax seal. Rarity follows how seldom the cost is paid (tax rare; forge and respec uncommon). No figures.

| key | name | rarity | opaque | span | subject |
|---|---|---|---|---|---|
| sink_repair | Cost: Repair, Notched Blade on the Bench | common | 0.223 | 0.637 | 0.096 |
| sink_forge | Cost: Forge, Bar on the Anvil | uncommon | 0.187 | 0.637 | 0.084 |
| sink_oil | Cost: Oil, One Flask | common | 0.185 | 0.637 | 0.066 |
| sink_respec | Cost: Respec, Where the Road Forks | uncommon | 0.191 | 0.637 | 0.101 |
| sink_reroll | Cost: Reroll, Three Dice | common | 0.241 | 0.637 | 0.114 |
| sink_dye | Cost: Dye, Cloth in the Vat | common | 0.262 | 0.664 | 0.186 |
| sink_room | Cost: Room at the Inn, Bed and Key | common | 0.216 | 0.637 | 0.151 |
| sink_tax | Cost: Town Tax, Chest and Ledger | rare | 0.158 | 0.637 | 0.071 |

## Checks
- Every 256 and 128 render asserted opaque and border-clear (alpha < .02), subject-without-plinth check, span > .6. All 8 passed.
- Fit proof: front / side / back of the four smallest-subject icons (tax, oil, forge, repair) in `renders/art/hub21_icons/_views_front_side_back.png`, looked at. First pass had the tax ledger and coins hanging over the plinth ring; pulled in and re-rendered.
- Known limit: the forge hammer is mid-swing and floats above the anvil by design; the side view reads as a thin shape.

## Wiring for the game/hub build
Hub Gold Sinks panel: repair_title -> sink_repair, forge_title -> sink_forge, oil_title -> sink_oil, respec_title -> sink_respec, reroll_title -> sink_reroll, dye_title -> sink_dye, room_title -> sink_room, tax_title -> sink_tax. Path `icons/gold_sinks/<key>.png`.
