extends SceneTree
## Phase 1 movement measurement. Independent of the game's own footprint list: the solid cells
## are rasterised from the MESHES that stand between 0.5 and 1.5 m above the ground.
##   P1_LEVEL=<1..12>  town level      P1_MIN=<sim minutes, default 10>    P1_HEROES=<fake viewers, 20>
## run: sh tools/test_run.sh --headless --fixed-fps 60 --script res://tools/_p1_move.gd
const CELL := 0.25
const X0 := -200.0
const Z0 := -130.0
const NX := 1600
const NZ := 1040
const SAMPLE := 6          # physics frames between samples (0.1 s)

var _t: Node3D
var _f := 0
var _level := 1
var _frames := 36000
var _heroes := 20
var _grid := PackedInt32Array()          # 0 free, else index into _names
var _names: Array = [""]
var _ax := 178.0
var _az := 100.0
var _wn := 4.0
var _gates: Array = []
var _a := {}                             # id -> per-agent state
var _n := 0
var _in := 0
var _in_by := {}
var _in_ex: Array = []
var _cross := 0
var _cross_ex: Array = []
var _walk := 0
var _road := 0
var _jit := {}
var _stuck := {}
var _ex_stuck: Array = []
var _ex_jit: Array = []

func _initialize() -> void:
	_level = maxi(1, int(OS.get_environment("P1_LEVEL")))
	var m := OS.get_environment("P1_MIN")
	_frames = int((float(m) if m != "" else 10.0) * 3600.0)
	var h := OS.get_environment("P1_HEROES")
	if h != "":
		_heroes = int(h)
	seed(1219)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _setup_level() -> void:
	var eco = _t.get("economy")
	eco.town_level = _level
	_t.call("show_level", _level, true)
	var classes := ["knight", "mage", "ranger", "barbarian", "cleric", "rogue"]
	for i in _heroes:
		_t.call("chat_line", "p1_%d" % i, "Walker%d" % i, "!enlist " + classes[i % classes.size()])

func _is_agent(n: Node) -> bool:
	return n.get_script() != null and String(n.get_script().resource_path).get_file() in ["townsfolk.gd", "hero_body.gd", "monster.gd", "animal.gd", "hero_pet.gd", "cavalry.gd"]

func _raster() -> void:
	_grid.resize(NX * NZ)
	var st: Array = [_t]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		if _is_agent(nd):
			continue
		for c in nd.get_children():
			st.append(c)
		if nd is MeshInstance3D and not String(_label(nd)).begins_with("character-") and not String(_label(nd)).contains("gatespan") and not _soft(String(_label(nd))):
			var mi := nd as MeshInstance3D
			if mi.mesh == null or not mi.is_visible_in_tree() or mi.visibility_range_begin > 0.0:
				continue
			_tris(mi.mesh, mi.global_transform, _label(mi))

## ankle plants are walked through by design
func _soft(l: String) -> bool:
	for k in ["Clover", "Grass", "Fern", "Flower", "Mushroom", "Plant_"]:
		if l.begins_with(k):
			return true
	return false

func _label(n: Node) -> String:
	var p := n
	while p != null and p != _t:
		if p.scene_file_path != "":
			return p.scene_file_path.get_file().get_basename()
		p = p.get_parent()
	return "proc:" + String(n.get_parent().name)

var _faces := {}
func _tris(mesh: Mesh, x: Transform3D, label: String) -> void:
	var box := x * mesh.get_aabb()
	if box.position.x > X0 + NX * CELL or box.end.x < X0 or box.position.z > Z0 + NZ * CELL or box.end.z < Z0:
		return
	if box.size.x > 120.0 or box.size.z > 120.0:
		return                      # ground, river, sky sheets
	var c := box.get_center()
	var g := float(_t.call("height_at", c.x, c.z))
	if box.end.y < g + 0.5 or box.position.y > g + 1.5:
		return
	if not _faces.has(mesh):
		_faces[mesh] = mesh.get_faces()
	var f: PackedVector3Array = _faces[mesh]
	var id := _names.find(label)
	if id < 0:
		id = _names.size()
		_names.append(label)
	for i in range(0, f.size(), 3):
		var a := x * f[i]
		var b := x * f[i + 1]
		var d := x * f[i + 2]
		var lo := minf(a.y, minf(b.y, d.y))
		var hi := maxf(a.y, maxf(b.y, d.y))
		var tg := float(_t.call("height_at", a.x, a.z))
		if hi < tg + 0.5 or lo > tg + 1.5:
			continue
		var n := maxi(1, int(ceil(maxf(a.distance_to(b), maxf(a.distance_to(d), b.distance_to(d))) / 0.2)))
		for u in n + 1:
			for v in n + 1 - u:
				var p := a + (b - a) * (float(u) / n) + (d - a) * (float(v) / n)
				if p.y < tg + 0.5 or p.y > tg + 1.5:
					continue
				var gx := int((p.x - X0) / CELL)
				var gz := int((p.z - Z0) / CELL)
				if gx >= 0 and gx < NX and gz >= 0 and gz < NZ:
					_grid[gz * NX + gx] = id

func _cell(p: Vector3) -> int:
	var gx := int((p.x - X0) / CELL)
	var gz := int((p.z - Z0) / CELL)
	if gx < 0 or gx >= NX or gz < 0 or gz >= NZ:
		return 0
	return _grid[gz * NX + gx]

func _wall_f(p: Vector3) -> float:
	return pow(absf(p.x / _ax), _wn) + pow(absf(p.z / _az), _wn)

func _on_road(p: Vector3) -> bool:
	var sq: Rect2 = _t.get("_square_rect")
	return sq.grow(0.5).has_point(Vector2(p.x, p.z)) or float(_t.call("road_dist", p)) < 0.5

func _physics_process(_dt: float) -> bool:
	_f += 1
	if _f == 90:
		_setup_level()
		var w: Dictionary = (_t.get("_auth") as Dictionary).get("wall", {})
		_ax = float(w.get("ax", _ax))
		_az = float(w.get("az", _az))
		_wn = float(w.get("n", _wn))
		for g in w.get("gates", []):
			_gates.append(Vector2(float(g[0]), float(g[1])))
	if _f == 600:
		var t0 := Time.get_ticks_msec()
		_raster()
		var solid := 0
		for v in _grid:
			if v != 0:
				solid += 1
		print("P1 level=%d raster_ms=%d solid_cells=%d meshes=%d people=%d" % [_level, Time.get_ticks_msec() - t0, solid, _names.size(), (_t.get("people") as Array).size()])
	if _f < 900 or _f % SAMPLE != 0:
		return false
	for o in _t.get("people"):
		_sample(o)
	if (_f - 900) % 7200 == 0:
		print("P1 t=%ds n=%d in=%d cross=%d jit=%d stuck=%d" % [(_f - 900) / 60, _n, _in, _cross, _jit.size(), _stuck.size()])
	if _f - 900 >= _frames:
		_report()
		return true
	return false

func _by_seat(p: Vector3) -> bool:
	for st in _t.get("seats"):
		if Vector2(p.x - st["p"].x, p.z - st["p"].z).length() < 0.8:
			return true
	return false

var _trace := {}
func _sample(o) -> void:
	if not is_instance_valid(o) or not ("_route" in o):
		return
	var k: int = o.get_instance_id()
	if not o.visible or o.inside or o._dead_body:
		_a.erase(k)
		return
	var p: Vector3 = o.global_position
	var s: Dictionary = _a.get(k, {})
	var excused: bool = o._sat or (o._route.is_empty() and _by_seat(p)) or (o._route.size() <= 1 and (o._enter_at != Vector3.ZERO or o._seat_i >= 0))
	_n += 1
	var cell := _cell(p)
	if cell != 0 and not excused:
		_in += 1
		var nm: String = _names[cell]
		_in_by[nm] = int(_in_by.get(nm, 0)) + 1
		if _in_ex.size() < 25 and _f % 60 == 0:
			_in_ex.append("%s %s (%.1f,%.1f) in %s route=%d leg=%d" % [o.person_name, o.role, p.x, p.z, nm, o._route.size(), o._dbg_leg])
	if s.is_empty():
		_a[k] = {"p": p, "dir": Vector2.ZERO, "flips": [], "at": p, "at_f": _f}
		return
	var last: Vector3 = s["p"]
	var mv := Vector2(p.x - last.x, p.z - last.z)
	if mv.length() < 6.0:          # not a teleport (door, delve)
		var f0 := _wall_f(last)
		var f1 := _wall_f(p)
		if (f0 < 1.0) != (f1 < 1.0):
			var gd := 1e9
			for g: Vector2 in _gates:
				gd = minf(gd, g.distance_to(Vector2(p.x, p.z)))
			if gd > 9.0:
				_cross += 1
				if _cross_ex.size() < 10:
					_cross_ex.append("%s %s (%.1f,%.1f) gate_d=%.0f" % [o.person_name, o.role, p.x, p.z, gd])
		if mv.length() > 0.03:
			if _wall_f(p) < 1.0:
				_walk += 1
				if _on_road(p):
					_road += 1
			var d := mv.normalized()
			if s["dir"] != Vector2.ZERO and d.dot(s["dir"]) < -0.5:
				(s["flips"] as Array).append(_f)
			s["dir"] = d
	var tr: Array = _trace.get(k, [])
	tr.append("(%.2f,%.2f)>%s n=%d" % [p.x, p.z, ("(%.1f,%.1f)" % [o._route[0].x, o._route[0].z]) if not o._route.is_empty() else "-", o._route.size()])
	if tr.size() > 14:
		tr.pop_front()
	_trace[k] = tr
	var fl: Array = s["flips"]
	while not fl.is_empty() and _f - int(fl[0]) > 120:
		fl.pop_front()
	if fl.size() > 6 and not _jit.has(k):
		_jit[k] = true
		if _jit.size() <= 3:
			print("P1_TRACE ", o.person_name, " ", " | ".join(tr))
		_ex_jit.append("%s %s (%.1f,%.1f) route=%d" % [o.person_name, o.role, p.x, p.z, o._route.size()])
	# stuck: has somewhere to go and has not left a 1 m circle for 10 s
	if o._route.is_empty() or o.stay or Vector2(p.x - (s["at"] as Vector3).x, p.z - (s["at"] as Vector3).z).length() > 1.0:
		s["at"] = p
		s["at_f"] = _f
	elif _f - int(s["at_f"]) > 600 and not _stuck.has(k):
		_stuck[k] = true
		_ex_stuck.append("%s %s (%.1f,%.1f) -> %s route=%d" % [o.person_name, o.role, p.x, p.z, str(o._route[0]), o._route.size()])
	s["p"] = p

func _report() -> void:
	var by: Array = _in_by.keys()
	by.sort_custom(func(x, y): return _in_by[x] > _in_by[y])
	print("P1_RESULT level=%d samples=%d inside=%d wall_cross=%d road_share=%.1f%% jitter_agents=%d stuck_agents=%d" % [
		_level, _n, _in, _cross, 100.0 * _road / maxf(1.0, _walk), _jit.size(), _stuck.size()])
	for k in by.slice(0, 15):
		print("P1_IN ", k, " ", _in_by[k])
	for x in _in_ex:
		print("P1_INEX ", x)
	for x in _cross_ex:
		print("P1_CROSS ", x)
	for x in _ex_jit.slice(0, 10):
		print("P1_JIT ", x)
	for x in _ex_stuck.slice(0, 10):
		print("P1_STUCK ", x)
