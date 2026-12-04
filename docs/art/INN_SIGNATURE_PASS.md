# INN SIGNATURE PASS (30 Nov 2026, ~14:50 CT)
Generator: tools/art/inngen.py (signature(), tankard(), table(), dray_cart() added). Signature = the inn is where people SIT AND DRINK. Wear tracks tier.
- t1 (Ale House): two clay mugs on the bench, one foamed mug on the barrel head. Nothing else - the barrel is still the best thing here.
- t2 (Inn): a trestle table with a bench each side and six pewter-grey mugs out front left of the door; two barrels by the lantern side.
- t3 (Inn of the Bell): two trestle tables flanking the door (twelve pewter mugs) and a flat dray cart of three hooped barrels in the paved cart-yard, shafts toward the inn.
Dims (m): {"inn_t1": [7.5852, 7.1399, 6.319], "inn_t2": [13.3909, 11.995, 11.1637], "inn_t3": [15.3249, 14.23, 11.1637]}
Fit proof: front/side/back/three-quarter per tier with Knight beside, + 3-tier side-by-side; every view opaque>0, border_alpha=0, subject_moved>=1500; solidity gates green; verdict GREEN. Looked at: side-by-side, t3 three-quarter (before and after the cart fix), t3 side, t1 front. First cart placement jammed under the stable roof beside the crates and trough; moved to the open yard band.
Known rough edges: t1 mugs are small at full-building framing; tankards are flat-tinted boxes/cones (no lettering). Nothing within 0.9 m of the door line.
Wiring for game build: GLBs replaced in place (town_inn_t1/t2/t3.glb); pivot and door markers unchanged (pivot gate passes). New materials tankard_1-3, tankard_foam, table_wood_*, cart_wood_3, cart_iron, cartbarrel_3. t3 grew 12.2 -> 14.2 m deep (yard side) from the cart/tables; footprint of core unchanged. Re-check .import files after re-export.
