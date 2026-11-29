extends SceneTree
## S190: the town windmill at town levels 1, 5 and 9 from two eyes (street face, where the engine's
## sails turn, and a high three-quarter), with windmill_tier_on forced true (WINDMILL_TIER_MESHES stays
## as committed). Verdict: S190_WINDMILL OK only if the street-eye levels resolved town_windmill_t1, t2,
## t3 in that order AND the sail hub is HIDDEN at L1 (the t1 horse mill cannot carry it) and VISIBLE
## and TURNING at L5/L9; anything else prints S190_WINDMILL FAIL. Windowed. -> renders/cycles/20261129_s190/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []
var _hubvis: Array = []
var _spin_a: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261129_s190/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("windmill_tier_on", true)
	var h = _t.get("_windmill_node")
	if not (h is Node3D) or not (_t.get("_windmill_hub") is Node3D):
		return false
	var w: Vector3 = (h as Node3D).global_position
	var hub: Node3D = _t.get("_windmill_hub")
	var fz: Vector3 = hub.global_transform.basis.z.normalized()
	var sd: Vector3 = Vector3(-fz.z, 0, fz.x)
	print("WINDMILL_NODE pos=", w, " hub=", hub.global_position)
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 5.5, 0), w + fz * 24.0 + sd * 8.0 + Vector3(0, 6.0, 0)), "mill_level%d" % lv, lv])
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 4.0, 0), w + fz * 16.0 - sd * 18.0 + Vector3(0, 16.0, 0)), "high_level%d" % lv, lv])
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
			print("S190_WINDMILL FAIL no lm_windmill node or no sail hub")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = ["res://assets/buildings/town_windmill_t1.glb", "res://assets/buildings/town_windmill_t2.glb",
				"res://assets/buildings/town_windmill_t3.glb"]
			var ok := _paths.size() == 3
			for j in range(mini(_paths.size(), 3)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			var vis_ok := _hubvis == [false, true, true]
			var turned := _spin_a.size() >= 3 and absf(float(_spin_a[2]) - float(_spin_a[1])) > 0.05
			print("HUB visible_by_level=", _hubvis, " spin_rz=", _spin_a)
			ok = ok and vis_ok and turned
			print(("S190_WINDMILL OK " if ok else "S190_WINDMILL FAIL "), _paths)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			var hb = _t.get("_windmill_hub")
			if nm.begins_with("mill_"):
				_paths.append(String(_t.get("_windmill_path")))
				_hubvis.append(hb is Node3D and (hb as Node3D).is_visible_in_tree())
				if hb is Node3D and (hb as Node3D).get_child_count() > 0:
					_spin_a.append(snappedf(((hb as Node3D).get_child(0) as Node3D).rotation.z, 0.001))
			print("SAVED ", nm, " lv=", _steps[i][2], " mill=", _t.get("_windmill_path"))
	return false
