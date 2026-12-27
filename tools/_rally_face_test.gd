extends RefCounted
## A rally: heroes still land blows, and they face the beast when they do.
## Run: CAP_T=200 sh tools/_cap.sh tools/_rally_face_test.gd rallyf
func run(h):
	var t = h.town
	await h.wait(20.0)
	for i in 4:
		t.chat_line("rf%d" % i, "Rallytester%d" % i, "!enlist knight")
	await h.wait(3.0)
	var r = t.rally
	r._begin_rally()
	for i in 4:
		r.join("rf%d" % i)
	for k in 8:
		await h.wait(10.0)
		var backs := 0
		var blows := 0
		for uid in r.participants:
			blows += int(r.participants[uid].get("blows", 0))
			var b = r._body(uid)
			if b != null and is_instance_valid(r.boss_node) and int(r.participants[uid].get("blows", 0)) > 0:
				var to: Vector3 = r.boss_node.global_position - b.global_position
				if absf(angle_difference(b.rotation.y, atan2(to.x, to.z))) > 1.0:
					backs += 1
		print("[RALLYF] t=", (k + 1) * 10, " blows=", blows, " boss_hp=", r.boss_hp, " turned away=", backs)
	t.get_tree().quit()
