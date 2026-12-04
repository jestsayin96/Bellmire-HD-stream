extends SceneTree
## S189: the town watermill at town levels 1, 5 and 9 from two eyes (front and the river side, where
## the engine's wheel turns), with watermill_tier_on
## forced true (WATERMILL_TIER_MESHES stays as committed). Verdict: S189_WATERMILL OK only if the three levels
## resolved town_watermill_t1, t2, t3 in that order AND the wheel is still in the tree, visible, and its
## spinner turned between shots; anything else prints S189_WATERMILL FAIL. Windowed. -> renders/cycles/20261129_s189/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []
var _spin_a: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261129_s189/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("watermill_tier_on", true)
	var h = _t.get("_watermill_node")
	if not (h is Node3D):
		return false
	var w: Vector3 = (h as Node3D).global_position
	var fz: Vector3 = (h as Node3D).global_transform.basis.z.normalized()
	var sd: Vector3 = Vector3(-fz.z, 0, fz.x)
	print("WATERMILL_NODE pos=", w, " yaw=", (h as Node3D).rotation.y)
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 3.0, 0), w + fz * 17.0 + sd * 9.0 + Vector3(0, 7.0, 0)), "mill_level%d" % lv, lv])
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 2.0, 0), w + Vector3(0, 1.0, 0) - fz * 24.0 + sd * 14.0 + Vector3(0, 9.0, 0)), "river_level%d" % lv, lv])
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
			print("S189_WATERMILL FAIL no lm_watermill node")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = ["res://assets/buildings/town_watermill_t1.glb", "res://assets/buildings/town_watermill_t2.glb",
				"res://assets/buildings/town_watermill_t3.glb"]
			var ok := _paths.size() == 3
			for j in range(mini(_paths.size(), 3)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			var wh = _t.get("_watermill_wheel")
			var wheel_ok: bool = wh is Node3D and (wh as Node3D).is_inside_tree() and (wh as Node3D).is_visible_in_tree()
			var turned := _spin_a.size() >= 2 and absf(float(_spin_a[-1]) - float(_spin_a[0])) > 0.05
			print("WHEEL in_tree_visible=", wheel_ok, " spin_rx=", _spin_a)
			ok = ok and wheel_ok and turned
			print(("S189_WATERMILL OK " if ok else "S189_WATERMILL FAIL "), _paths)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			var wh2 = _t.get("_watermill_wheel")
			if wh2 is Node3D and (wh2 as Node3D).get_child_count() > 0:
				_spin_a.append(snappedf(((wh2 as Node3D).get_child(0) as Node3D).rotation.x, 0.001))
			if nm.begins_with("mill_"):
				_paths.append(String(_t.get("_watermill_path")))
			print("SAVED ", nm, " lv=", _steps[i][2], " mill=", _t.get("_watermill_path"))
	return false
