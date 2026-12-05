extends SceneTree
## S187: the granary at town levels 1, 5 and 9 from two eyes, with granary_tier_on
## forced true (GRANARY_TIER_MESHES stays as committed). Verdict: S187_GRANARY OK only if the three levels
## resolved town_granary_t1, t2, t3 in that order; anything else (flag ignored, no lm_granary node, a tier
## missing) prints S187_GRANARY FAIL. Windowed. -> renders/cycles/20261128_s187/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261128_s187/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("granary_tier_on", true)
	var h = _t.get("_granary_node")
	if not (h is Node3D):
		return false
	var w: Vector3 = (h as Node3D).global_position
	var fz: Vector3 = (h as Node3D).global_transform.basis.z.normalized()
	var sd: Vector3 = Vector3(-fz.z, 0, fz.x)
	print("GRANARY_NODE pos=", w, " yaw=", (h as Node3D).rotation.y)
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 3.0, 0), w + fz * 17.0 + sd * 9.0 + Vector3(0, 7.0, 0)), "granary_level%d" % lv, lv])
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 2.0, 0), w + fz * 34.0 - sd * 22.0 + Vector3(0, 20.0, 0)), "wide_level%d" % lv, lv])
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
			print("S187_GRANARY FAIL no lm_granary node")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = ["res://assets/buildings/town_granary_t1.glb", "res://assets/buildings/town_granary_t2.glb",
				"res://assets/buildings/town_granary_t3.glb"]
			var ok := _paths.size() == 3
			for j in range(mini(_paths.size(), 3)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			print(("S187_GRANARY OK " if ok else "S187_GRANARY FAIL "), _paths)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			if nm.begins_with("granary_"):
				_paths.append(String(_t.get("_granary_path")))
			print("SAVED ", nm, " lv=", _steps[i][2], " granary=", _t.get("_granary_path"))
	return false
