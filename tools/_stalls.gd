extends RefCounted
## close-ups of each kind of market stall at town level 12: the two ring props, the Exchange counter, the market
func run(h):
	var t = h.town
	await h.wait(18.0)
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	await h.wait(25.0)
	await h.solo()
	var spots: Array = []
	var seen := {}
	for n in t.find_children("*", "Node3D", true, false):
		var p := String(n.scene_file_path)
		if (p.contains("Stall") or p.contains("town_market") or p.contains("vendor")) and n.is_visible_in_tree() and int(seen.get(p, 0)) < 2:
			seen[p] = int(seen.get(p, 0)) + 1
			spots.append(n)
	print("[STALL] found ", seen)
	var cam := Camera3D.new()
	cam.fov = 45.0
	t.add_child(cam)
	var i := 0
	for n in spots:
		var at: Vector3 = n.global_position + Vector3(0, 1.3, 0)
		var front: Vector3 = n.global_transform.basis.z.normalized()
		var far := 13.0 if String(n.scene_file_path).contains("town_market") else 5.0
		var up := far * (0.55 if far > 6.0 else 0.18)
		cam.global_position = at + front.rotated(Vector3.UP, 0.6) * far + Vector3(0, up, 0)
		cam.look_at(at)
		cam.current = true
		await h.wait(0.6)
		await h.shot("stall_%d" % i, 0.2)
		print("[STALL] ", i, " ", n.scene_file_path, " scale=", n.global_transform.basis.get_scale(), " up=", n.global_transform.basis.y)
		if far > 6.0:
			for side in 4:
				cam.global_position = at + Vector3(sin(side * PI * 0.5), 0.65, cos(side * PI * 0.5)) * 11.0
				cam.look_at(at)
				await h.wait(0.4)
				await h.shot("market_%d" % side, 0.2)
		i += 1
	h.get_tree().quit()
