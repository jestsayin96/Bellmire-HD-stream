extends SceneTree
## S184: the market at town levels 1, 4, 8 and 12 (content's market_growth clock) from two eyes, with
## market_tier_on forced true (MARKET_TIER_MESHES stays as committed). Verdict: S184_MARKET OK only if the
## four levels resolved town_market_t1..t4 in that order; anything else (flag ignored, no slot, a stage
## missing) prints S184_MARKET FAIL. Windowed. -> renders/cycles/20261128_s186/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261128_s186/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("market_tier_on", true)
	if not bool(_t.call("_pick_market_slot")):
		return false
	var w: Vector3 = _t.get("_market_slot_at")
	var yaw: float = _t.get("_market_slot_yaw")
	var fz: Vector3 = Vector3(sin(yaw), 0, cos(yaw))
	var sd: Vector3 = Vector3(-fz.z, 0, fz.x)
	print("MARKET_SLOT pos=", w, " yaw=", yaw)
	for lv in [1, 4, 8, 12]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 3.0, 0), w + fz * 30.0 + sd * 14.0 + Vector3(0, 12.0, 0)), "market_level%d" % lv, lv])
	for lv in [1, 4, 8, 12]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w, w + fz * 0.5 + Vector3(0, 48.0, 0)), "top_level%d" % lv, lv])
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
			print("S184_MARKET FAIL no stall slot")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = []
			for k2 in range(1, 5):
				want.append("res://assets/buildings/town_market_t%d.glb" % k2)
			var ok := _paths.size() == 4
			for j in range(mini(_paths.size(), 4)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			print(("S184_MARKET OK " if ok else "S184_MARKET FAIL "), _paths)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			if nm.begins_with("market_"):
				_paths.append(String(_t.get("_market_path")))
			print("SAVED ", nm, " lv=", _steps[i][2], " market=", _t.get("_market_path"))
	return false
