extends SceneTree
## S201: the town wall at town levels 1, 5 and 9 with wall_tier_on forced true (WALL_TIER_MESHES stays
## as committed). Also measures art's warning 2: the per-chord terrain delta (block height - 6.0) over
## every wall block, and checks the tier transforms hold the authored 6.0 height.
## Verdict: S201_WALL OK only if the three levels resolved town_wall_t1, t2, t3 in order, the block
## material_override is null for each, the merlons are hidden, and no tier block exceeds 6.0 tall.
## Windowed. -> renders/cycles/20261129_s201/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []
var _bad: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261129_s201/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("wall_tier_on", true)
	var bx: Array = _t.get("_wall_bx")
	if bx.is_empty():
		return false
	var mx := 0.0
	var sum := 0.0
	var over05 := 0
	var over1 := 0
	for x in bx:
		var d: float = (x as Transform3D).basis.y.length() - 6.0
		mx = maxf(mx, d)
		sum += d
		if d > 0.5:
			over05 += 1
		if d > 1.0:
			over1 += 1
	print("WALL_DELTA blocks=%d max=%.2f mean=%.2f over0.5=%d over1.0=%d" % [bx.size(), mx, sum / bx.size(), over05, over1])
	var w: Vector3 = (bx[int(bx.size() * 0.3)] as Transform3D).origin
	var out := Vector3(w.x, 0, w.z).normalized()
	var w2: Vector3 = (bx[int(bx.size() * 0.7)] as Transform3D).origin
	var out2 := Vector3(w2.x, 0, w2.z).normalized()
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 1.0, 0), w + out * 16.0 + Vector3(out.z, 0, -out.x) * 8.0 + Vector3(0, 5.0, 0)), "wall_level%d" % lv, lv])
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w2 + Vector3(0, 1.0, 0), w2 - out2 * 30.0 + Vector3(0, 22.0, 0)), "wide_level%d" % lv, lv])
	return true

func _process(_d: float) -> bool:
	_f += 1
	if _f == 15:
		_cam = Camera3D.new()
		_t.add_child(_cam)
		_cam.make_current()
		_cam.fov = 60.0
		_t.get("raids").set("_raid_t", 99999.0)
		if not _plan():
			print("S201_WALL FAIL no wall blocks")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = ["res://assets/buildings/town_wall_t1.glb", "res://assets/buildings/town_wall_t2.glb",
				"res://assets/buildings/town_wall_t3.glb"]
			var ok := _paths.size() == 3 and _bad.is_empty()
			for j in range(mini(_paths.size(), 3)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			print(("S201_WALL OK " if ok else "S201_WALL FAIL "), _paths, " bad=", _bad)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			if nm.begins_with("wall_"):
				_paths.append(String(_t.get("_wall_path")))
				# S201: the first verdict passed on paths alone while L1 drew only t1's earth bank and
				# L5 only t2's hoarding - each tier .glb holds SEVERAL meshes and the swap takes ONE.
				# Count the scene's meshes against the meshes the wall actually draws (1 MultiMesh).
				var ps = load(String(_t.get("_wall_path")))
				if ps is PackedScene:
					var rt: Node = (ps as PackedScene).instantiate()
					var nmesh := 0
					var st: Array = [rt]
					while not st.is_empty():
						var nd: Node = st.pop_front()
						if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
							nmesh += 1
						st.append_array(nd.get_children())
					rt.free()
					print("TIER_MESHES lv=%d in_scene=%d drawn=1" % [_steps[i][2], nmesh])
					if nmesh != 1:
						_bad.append("drops_%d_of_%d_meshes_lv%d" % [nmesh - 1, nmesh, _steps[i][2]])
				var mmi = _t.get("_wall_blocks_mmi")
				if (mmi as MultiMeshInstance3D).material_override != null:
					_bad.append("override_on_lv%d" % _steps[i][2])
				var me = _t.get("_wall_merl_mmi")
				if is_instance_valid(me) and (me as Node3D).visible:
					_bad.append("merlons_on_lv%d" % _steps[i][2])
				var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
				var tall := 0.0
				for q in range(mm.instance_count):
					var ab: AABB = mm.get_instance_transform(q) * mm.mesh.get_aabb()
					tall = maxf(tall, ab.size.y)
				print("TIER_TALL lv=%d max_block_y=%.2f" % [_steps[i][2], tall])
				if tall > 6.05:
					_bad.append("tall_lv%d=%.2f" % [_steps[i][2], tall])
			print("SAVED ", nm, " lv=", _steps[i][2], " wall=", _t.get("_wall_path"))
	return false
