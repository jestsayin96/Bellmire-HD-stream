# TOWN BANK LADDER (System 25) - town_bank_t1 / t2 / t3

2 Dec 2026, ~15:50 CT. Art lane. Standing order 1 (TOWN FIRST): every existing building already had a ladder; THE BANK had only a hub tile icon (places/bank.png) and NO building. This is the building.

Generator: `tools/art/bankgen.py` (derived from guildtiergen v2: Z-up modular grid, MegaKit pieces, front = Blender -Y = game +Z).
Output: `assets/buildings/town_bank_t1.glb`, `_t2.glb`, `_t3.glb`. Door markers `Door_Bank_T1/T2/T3` (front, greatest glTF z). Proofs in `renders/art/town/bank_sig/`.

## WEAR (rule 2) / PLAINNESS (rule 1)
- t1 counting room: ONE storey, plaster, drab old roof, three scrap patches on the front wall, scrap iron over the one window, a plank over the door, a lockbox on a post in the yard. Make-do.
- t2 two storeys, brick below, plaster above, tile roof, barred windows both floors, iron straps across a round door, a coin sign on a bracket, a bench, a chest.
- t3 brick both storeys, every window barred, strap-iron door, iron fences, lanterns, dark banners, two chimneys, two chests under the fence. Proud, but a bank is still a locked room: no gold on the roof.

## WHAT I CHECKED FOR FIRST
1. Does a bank building exist? No glb, no generator, no plot in bellmire.json. Only a hub tile icon.
2. Every other building has a 3-tier ladder (hall, chapel, granary, houses A-D, inn, mine, sawmill, watermill, windmill, workshop, well, wall, market, stables, guild, barracks, bathhouse, mage tower).
3. FIRST RENDER FAILED A LOOK: the t1 roof (Roof_Wooden_2x1 rows, copied from guildtiergen) reads as a SAWTOOTH with the BACK OPEN from the side and back. Same flaw is latent in guild_t1 and specialtiergen bathhouse/mage_tower t1 (not touched, not my change to make unasked - flagged). Fixed here with the closed gable roof, material swapped to a drab MI_RoofOld.
4. t3 had a bar set behind the fence that did nothing; removed.

## FIT PROOF
Each tier rendered front, side, back, and with the Knight hero beside it (renders/art/town/bank_sig/town_bank_tX_{front,side,back,hero}.png), then all three side by side (town_bank_tiers_side_by_side.png). Looked at t1 hero/back (worst case) and t3 hero/side, t2 front, side-by-side.
Body width 8.25 m (roof overhang) vs guild plot 7.76; depth 9.9-10.45 m vs 9.66; heights 8.0 / 11.1 / 11.3 m. NO bank plot exists in bellmire.json yet, so the footprint is the guild's plot, not a measured fit: the game build must give the Bank a plot at least 8.3 x 10.5 m.
Preview colours are flat tints (FBX textures not on disk), same as the other ladders.

## BLANK AND BORDER
render_to() asserts opaque > 100 px, border == 0 on all four edges, and subject > 6% of frame. 15/15 PNGs passed (opaque 21.6-30.0%, side-by-side 11.3%, border 0 on every one).

## KNOWN WEAKNESS
t1 window bars and the lockbox are small at 1024 px; legible in the hero, faint in the front view. t1 roof is tall for a one-storey shell, so t1 is not as small beside t2 as it could be.

## WIRING (game build)
Add a `bank` plot to the town layout and dress it by level: level 1 town_bank_t1.glb, 2 -> t2, 3 -> t3 (town.gd _dress swaps by name). No .gd touched by art.
