extends RefCounted
## investigate only: the market hall, the market and the fountain at town level 12 - positions and pictures
func run(h):
	var t = h.town
	await h.wait(18.0)
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	await h.wait(25.0)
	await h.solo()
	var g = null
	for c in t.get_children():
		if "specials" in c:
			g = c
	var mh: Dictionary = g.specials.get("market_hall", {}) if g else {}
	print("[HALL] market_pos=%s well_at=%s hall_plot=%s hall_node=%s mesh=%s" % [t._market_pos.snappedf(0.1), t._well_at.snappedf(0.1),
		(mh["plot"]["pos"] as Vector3).snappedf(0.1) if not mh.is_empty() else "none", mh["node"].global_position.snappedf(0.1) if not mh.is_empty() else "none", mh.get("mesh", "")])
	for n in t.find_children("*", "Node3D", true, false):
		var f: String = n.scene_file_path.get_file()
		if f.begins_with("town_market") or f.begins_with("town_well"):
			var b: AABB = t._mesh_box(n)
			print("[HALL] %s at=%s box=%s..%s" % [f, n.global_position.snappedf(0.1), b.position.snappedf(0.1), b.end.snappedf(0.1)])
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	var at := Vector3(4.0, 0.0, -13.0)
	for v in [["top", Vector3(0, 30, 0.1)], ["side", Vector3(-14, 7, -14)], ["front", Vector3(0, 6, -18)]]:
		cam.global_position = at + v[1]
		cam.look_at(at + Vector3(0, 1.5, 0))
		await h.wait(1.0)
		await RenderingServer.frame_post_draw
		t.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [OS.get_environment("SHOT_DIR"), v[0]])
	h.get_tree().quit()
