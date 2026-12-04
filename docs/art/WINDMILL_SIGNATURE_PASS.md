# WINDMILL SIGNATURE PASS (30 Nov 2026, art lane)

Signature: THE MILL TURNS GRAIN INTO FLOUR, AND YOU CAN SEE THE FLOUR. Content names the machine at each tier and one produce noun (t2 "sacks at the door"); nothing showed the meal itself. Wear tracks tier by sack COLOUR and COUNT.

- t1: three dun, slumped grain sacks and an iron-hooped meal tub under the lean-to's high back edge (outside the mule's ring).
- t2: seven grain-stained sacks (a stack of three on the lee wall, four at the back), a boarded grain bin with a sloped lid on the weather wall. Added to the existing door sacks.
- t3: twelve clean flour-white sacks on two timber pallets and in the back band, plus two hooped meal barrels.

Everything stands in the 0.8 m band between tower and plot edge, behind the sail plane (y > -2.095), below z 1.4. Footprint, plot, door-leaf, front-edge and sail gates unchanged and GREEN (t1 sail margin 0.0965, t2 0.275, t3 0.0965). Props live in the `dress` group, so no spec-breach gate (t3 "no sacks group") is touched.

Generator: tools/art/windmillgen.py `signature()`. Renders: renders/art/town/windmill/ (front/side/back/three_quarter per tier, _tiers_side_by_side.png).
Also committed: the t2/t3 per-tier texture jpgs + .import for windmill and workshop that Godot extracted in the main repo.
Wiring: none. Same glb names; the game build picks the new meshes up on pull.
