# TOWN ARCHERY RANGE LADDER (site_003, landmark "range")

Written 4 Dec 2026 ~18:50 CT by the ART firing. Generator: `tools/art/rangegen.py`. No external assets (boxes, cones, discs), so no licence line.

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row said "bank/market_hall/stables/guild". STALE: bank, stables, guild, market (t1-t4) and all 22 other tiered town buildings already have t1-t3 glbs on `art`.
- `data/town/bellmire.json` sites: sawmill, mine, 3 x farm (done 4 Dec), and ONE `range` (site_003, level 1). `range` was the only site with no mesh. Taken.
- Barracks t2/t3 already carry archery butts as props; this is the standalone range site, not a reuse of those.

## THE THREE (metres, Z-up, front = glTF +Z, entrance and shooting end on the front edge, targets and backstop at the far end)
| key | footprint x*y | height | objects | glb |
|---|---|---|---|---|
| range_t1 | 12.6 x 20.2 | 1.5 | 70 | assets/buildings/town_range_t1.glb |
| range_t2 | 12.5 x 20.5 | 2.9 | 204 | assets/buildings/town_range_t2.glb |
| range_t3 | 13.4 x 20.4 | 5.3 | 527 | assets/buildings/town_range_t3.glb |
- WEAR: t1 ONE straw bale on two leaning stakes with a daubed ring, a scratched line and two pegs, a broken grey fence with gaps, a bow against a post, a sack, a stray arrow in the dirt, stones left on the lane, a lumpy dirt bank. t2 THREE painted straw butts (four rings) on plank stands, an earth backstop faced in boards, a plank shooting line, rope lane markers, sound fence and gate, roofed shooting shed with a bench, a rack of three bows and a quiver barrel. t3 FIVE-ring painted targets (cream, red, blue, red, gold) with wooden rims on stands, a cut-stone butt wall with piers and capstone, stone-kerbed line, distance stones, stone wall and iron gate piers, tiled gabled pavilion on stone piers with a rack of five bows, banner pole, lettered score board with seal.

## FIT PROOF
Ground plane as the body; renders front / side / back per tier, a Knight hero for scale at the gate, three tiers side by side and a top view, in `renders/art/town/range/`. Looked at: side-by-side, t1 front, t2 back, t3 hero. Wear reads left to right. Every PNG asserted non-blank with zero opaque border pixels and at least 3% opaque. Each mesh asserted to sit on z=0.
Found and fixed on the way: a t1 earth-bank block and the t3 buttress piers were centred so their bottoms sat 0.05 m below ground (assert caught both). The generator first wrote range renders into the farm folder (wrong output path); farm files were not touched, range files moved and the path fixed.

## KNOWN WEAKNESS
Subjects are small in frame (side-by-side 22% opaque, single views 8-12%). t1 is deliberately sparse; at desk distance the single bale is the whole read. Parts are boxes and cones: plain on purpose.

## WIRING THE GAME BUILD MUST DO
Site `"range"` (site_003) at levels tiering 1/5/9 (as the farms and vendor carts) -> `res://assets/buildings/town_range_t{1,2,3}.glb`. Origin is the footprint centre on the ground, front = +Z. Footprint is 13 x 20 m, far larger than a house plot; the game build should check it against the site's clearing.
