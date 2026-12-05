# TOWN DOCKS LADDER - town_docks_t1 / t2 / t3

4 Dec 2026, CT. Art lane. WORK_PLAN ART row said "bank t1/t2/t3"; the bank ladder already exists (town_bank_t1-t3.glb, TOWN_BANK_LADDER.md), so I took the next building with NO ladder: the timber docks (town.gd `_build_docks()` puts a dock on the river bank with a fisher on it).

Generator: `tools/art/dockgen.py` (helpers from markethallgen; Z-up, front = Blender -Y = game +Z, pier runs from the bank at y=0 out over the water toward the front).
Output: `assets/buildings/town_docks_t1.glb` (61K), `_t2.glb` (112K), `_t3.glb` (381K). Marker `Door_Docks_T1/T2/T3` at the pier root (0,0,0).
Proofs: `renders/art/town/docks_sig/` - front/side/back/hero (Knight on the deck for scale) per tier + `town_docks_tiers_side_by_side.png`.

## WEAR (rule 2) / PLAINNESS (rule 1)
- t1 a 7 m plank walk on eight crooked stumps: planks at uneven heights, one missing, one lighter patch plank, a rowboat tied with a rope, a bucket, a basket, a rope coil, one mooring post.
- t2 a sound 9 m timber deck on paired pilings, squared stringers, a rail down the outer half, a lantern post, crates, barrels, sacks, a net drying on a rack on the bank, a skiff and a rowboat.
- t3 a brick quay with cobbled top at the root, an 11 m deck with rails and brick caps both sides, a hoist with an iron hook and a crate on the rope, quay lanterns, a brick tile-roofed warehouse on the bank (MegaKit roof, chimney, wagon), a sailing boat with a plain sail. No gold anywhere: a dock is a plank and a rope.

## WHAT I CHECKED FOR FIRST
1. WORK_PLAN ART row (bank ladder) against assets/buildings: town_bank_t1/t2/t3.glb, bank icons and BANK ladder docs all exist. Stale line; did not redo it.
2. Existing dock meshes: none (`*dock*` glb = none). town.gd builds docks from props only.
3. Packs: MegaKit has no pier or boat pieces, so timber, boats and hoist are box/cylinder primitives; MegaKit used for the t3 warehouse roof, chimney and wagon.
4. First render run failed BORDER on the side-by-side (ground wider than frame); reframed twice. A seam showed between the water and bank planes in the hero shots; water now runs under the bank.

## FIT PROOF
Footprints (m, x / depth / height, bank props included): t1 3.66 / 7.59 / 2.55, t2 8.64 / 11.57 / 3.71, t3 11.75 / 17.89 / 8.02. Depth includes the pier over the water (to y=-7.5 / -9.3 / -11.1) and the bank props behind y=0 (t3 warehouse to y=+6.8). Pier root and door marker at the origin. Deck tops sit at z=0.42 (t1), 0.62 (t2), 1.30 (t3); water plane is 0.35 below ground level, so the game build must place the dock with its origin on the bank line and the water below the deck.
Rendered front/side/back/hero with the Knight standing on the deck of every tier, bank and water as the ground. Looked at: t1 side and back (worst case: crooked deck with gaps reads as a deck, not as noise), t1 hero, t3 hero and front, side-by-side.

## BLANK-AND-BORDER CHECK
Every PNG asserted: opaque > 100 px, 4-edge border = 0, frame fraction > 4%. All 13 passed (12 per-tier + side-by-side).

## V2 (5 Dec 2026, ~04:45 CT) - the two gaps above are CLOSED
- t3 warehouse rebuilt to fit the MegaKit roof it wears: walls 4.2 x 6.0 m (was a 4.6 x 3.6 box under a 5.5 x 7.6 roof), brick gable infill at both ends, a hay door and two windows on the front. No sky shows through the gable in front, side or back views.
- Every boat (all three tiers) is now a lofted shell with wall thickness: full stern, pointed bow, sheer rising to the stem, flat bottom lifting at the bow. Hull colour still tracks wear (t1 darkest/plainest).
- Pilings no longer poke under the proof water plane (-0.75 m, was -1.6 m). The wagon moved beside the warehouse, off the quay.
- Footprints now: t1 3.64 / 7.59 / 2.55, t2 8.62 / 11.57 / 3.71, t3 12.54 / 18.79 / 7.17 (x / depth / height). Pier root and door marker unchanged at the origin, deck tops unchanged.
- Checked: t3 front, side, back, hero and t1 side (worst case) plus the three-tier side-by-side, all LOOKED AT. All 13 PNGs pass the generator's opaque and 4-edge-border assert (border = 0).
- Still open: brick/cobble use flat tints in the proofs; boats are still unpainted hulls (no planking lines).

## WIRING (game build)
Nothing is wired. town.gd `_build_docks()` currently builds timber docks from props; it can load `assets/buildings/town_docks_t{1,2,3}.glb` by town tier at each dock end (position/forward from `docks[]`). Water level is the game's river surface, not in the glb. If the plot is tight, drop nodes `Prop_Wagon` (t3) and the boats' hulls to trim the footprint.
