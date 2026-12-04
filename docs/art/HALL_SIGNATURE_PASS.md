# HALL SIGNATURE PASS (1 Dec 2026, ~02:10 CT, art lane)

Generator: tools/art/hallgen.py (`_notice_board`, `_bell`, `_sheets`, `_face_east` added). Signature = A HALL IS WHERE THE TOWN'S BUSINESS IS POSTED AND CALLED. Content's hall lines give a bench, a lamp, banners and a guard; none of them is a notice or a bell. Wear tracks tier by MATERIAL, COUNT and TIDINESS.

- t1 (The Moot Hall): a leaning two-post board with three scraps nailed to it by the door; a gallows post with a rusty iron ring hung on a cord and a striker bar leaning against it.
- t2 (The Chief's Hall): a plank board under a little plank hood, eight sheets in two rows, beside the stair; a small bronze bell on a two-post timber frame with a rope.
- t3 (The Hall of Bellmire): a framed oak board on stone feet with iron trim, fifteen sheets in ruled rows with red seals; a large bronze bell under a stone arch with a rope, knot and step. Both stand IN the measured court (east flank) facing the road, so the court railing is opened 3 m in front of each.

All procedural, no pack assets, no licence concern. Same glb names (town_hall_t1..t3.glb).

Checks: fit gate GREEN on all tiers. t3 footprint vs plot +0.0013 / +0.0059 m (limit 0.01), so nothing overhangs. New gate `SIGNATURE SEEN`: render each tier with and without every sig_ object through the front and side cameras, count moved pixels, gate the best against 500 px, RED on empty. t1 4874 front, t2 8556 front, t3 10464 side. Sheet: opaque 340,109 px, border 0, ladder gate GREEN. All 12 view renders have border 0 and opaque pixels. Verdict GREEN, errors [].

WORST CASE, LOOKED AT: t3. First pass put the board and bell in the court facing the street; the tower hid them from the front (91 px) and the court railing hid them from the east (701 px). Fixed by facing them east and opening the railing. From the FRONT the t3 props are still hidden behind the tower; they read from the east side and three-quarter only.

Honest weak spots: t1's rusty ring is small and reads close to a lantern; t1 and t2 props are small at sheet scale. The clear reads are t2's board and bell frame and t3's stone-arch bell.

Wiring: none. Same glb names. Game build: props sit east of the t3 nave (court) and either side of the t1/t2 door; runtime board/bell/crier NPC at those spots would double them. The quest board system could stand beside this board, not on it. The guard at the steps remains the game build's NPC.
