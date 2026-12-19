extends SceneTree
## what a walking route costs, and which part of it
var t: Node
var f := 0
func _initialize() -> void:
	t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(t)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 60:
		t.economy.renown = 4000
		t.economy.town_level = 12
		t.show_level(12, true)
	if f < 400:
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var pts: Array = []
	while pts.size() < 400:
		var p := Vector3(rng.randf_range(-150, 150), 0, rng.randf_range(-85, 85))
		if (t.call("solid_at", p, 0.5) as Array).is_empty():
			pts.append(p)
	t.call("route", pts[0], pts[1])
	var total: Array = []
	var nav_us := 0
	var road_us := 0
	for i in 200:
		var a: Vector3 = pts[i * 2]
		var b: Vector3 = pts[i * 2 + 1]
		var t0 := Time.get_ticks_usec()
		var direct: PackedVector3Array = t.nav.path(a, b)
		var t1 := Time.get_ticks_usec()
		if t.get("_roads") != null:
			t.get("_roads").better(a, b, direct)
		var t2 := Time.get_ticks_usec()
		nav_us += t1 - t0
		road_us += t2 - t1
		total.append((t2 - t0) / 1000.0)
	total.sort()
	print("[ROUTE] mean_ms=%.2f median=%.2f p90=%.2f max=%.2f | navmesh %.2f ms, street-keeping %.2f ms" % [(nav_us + road_us) / 200000.0, total[100], total[180], total[199], nav_us / 200000.0, road_us / 200000.0])
	var tm := {"share": 0, "ids": 0, "legs": 0}
	var R = t.get("_roads")
	for i in 100:
		var a: Vector3 = pts[i * 2]
		var b: Vector3 = pts[i * 2 + 1]
		var direct: PackedVector3Array = t.nav.path(a, b)
		var t0 := Time.get_ticks_usec()
		R._road_share(a, direct)
		var t1 := Time.get_ticks_usec()
		var x: int = R._as.get_closest_point(Vector3(a.x, 0, a.z))
		var y: int = R._as.get_closest_point(Vector3(b.x, 0, b.z))
		var ids: PackedInt64Array = R._as.get_id_path(x, y)
		var t2 := Time.get_ticks_usec()
		var last := a
		for id in ids:
			var p: Vector3 = R._as.get_point_position(id)
			t.call("_clear_line", last, p)
			R._free(p)
			last = p
		var t3 := Time.get_ticks_usec()
		tm["share"] += t1 - t0
		tm["ids"] += t2 - t1
		tm["legs"] += t3 - t2
	print("[ROUTE] parts per call: on-road share %.2f ms, graph search %.2f ms, leg checks %.2f ms" % [tm["share"] / 100000.0, tm["ids"] / 100000.0, tm["legs"] / 100000.0])
	return true
