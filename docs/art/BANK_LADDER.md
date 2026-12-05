# BANK building tier ladder (System 25) - art, 2 Dec 2026 ~15:50 CT

Generator: tools/art/bankgen.py (Z-up modular grid; front = Blender -Y = game +Z).
GLBs: assets/buildings/town_bank_t1.glb, _t2.glb, _t3.glb (MegaKit pieces, names kept so town.gd _dress() can swap).
Renders: renders/art/town/bank_sig/ (front/side/back/hero per tier + town_bank_tiers_side_by_side.png).

WEAR (rule 2): t1 one-storey counting room, plaster, patched plank roof, shut barred window, lockbox on post.
t2 two storeys, stone below, brick/plaster above, tiles, iron-banded door.
t3 stone base, every window barred, iron gate fence, lanterns. PLAINNESS (rule 1): a bank is a locked room - no gold on the roof.

CHECKED: 13/13 PNG have opaque pixels (10-30%), border alpha 0. Footprint t1 6.3x9.2, t2/t3 8.2x9.9-10.4 m.
WIRING (game build): town.gd bank plot should load town_bank_t{1,2,3}.glb by bank level; the tier-1 footprint is smaller than t2/t3.
Preview colour is flat-tint (FBX textures not on disk); in-game _dress() applies real materials.
