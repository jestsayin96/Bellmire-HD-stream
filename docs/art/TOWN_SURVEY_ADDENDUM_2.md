# TOWN SURVEY ADDENDUM 2 - WEAK-GROWTH FLAGS LOOKED AT BY EYE

Written 05 Dec 2026 13:35 CT by the ART firing. No meshes changed.

## WHAT I CHECKED FOR FIRST
WORK_PLAN ART row: "next building tier ladder". All 31 `town_*` buildings + 9 street/vendor families already have t1/t2/t3 (TOWN_SURVEY.md). Nothing is missing, so the only open art items were the survey's growth flags.

## THE FLAGS, LOOKED AT (shipped-GLB renders, Knight beside, ground as body)
- **markethall t1->t2** (8.06 m both): t1 open posts and trestles under an old roof; t2 walled knee-high brick, tile roof, chimney, awnings, wagon. Reads clearly (side-by-side `renders/art/town/markethall_sig/town_markethall_tiers_side_by_side.png`).
- **bank t2->t3** (11.2 -> 11.3 m): t3 adds stone quoins, iron gates, hanging banners, plaster storey band. Reads (`renders/art/town_survey/bank.png`).
- **bathhouse t2->t3**: t3 adds iron gates, tubs at the door, steam stack. Reads (`renders/art/town_survey/bathhouse.png`).

## DECISION
Not defects. The growth warn is a dimension metric; condition and material climb here (rule 2: wear is a variable). Raising heights to move the number would break the plot footprints the game build already uses. Left as shipped.

## BLANK-AND-BORDER
No new renders. Existing survey sheets passed 40/40 (BLANK, BORDER, SUBJECT SEEN, HERO SEEN).

## WIRING
None new. Game build still owes: market hall plot wiring (no bellmire.json plot for `town_markethall_t*`, per TOWN_MARKET_HALL_LADDER.md).
