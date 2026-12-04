extends SceneTree
## S244: town progression – overview at tier 1 (lv4), tier 2 (lv8), tier 3 (lv12),
## plus well-t4 clearance shots at lv12.  -> renders/town_progression/
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/town_progression/")
	DirAccess.make_dir_recursive_absolute(_dir)

func _eye(at: Vector3, frm: Vector3) -> void:
	_cam.global_position = frm
	_cam.look_at(at, Vector3.UP)

func _plan() -> void:
	var w: Vector3 = _t.get("_well_at")
	for lv in [4, 8, 12]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(Vector3(0, 1.0, 0), Vector3(18.0, 28.0, 22.0)), "overview_lv%02d" % lv, lv])
	_steps.append([func() -> void:
		_t.call("show_level", 12, true)
		_eye(w + Vector3(0, 1.2, 0), w + Vector3(7.0, 5.0, 9.0)), "well_t4_close", 12])
	_steps.append([func() -> void:
		_t.call("show_level", 12, true)
		_eye(w + Vector3(0, 1.0, 0), w + Vector3(-22.0, 16.0, 26.0)), "well_t4_wide", 12])

func _process(_d: float) -> bool:
	_f += 1
	if _f == 15:
		_cam = Camera3D.new()
		_t.add_child(_cam)
		_cam.make_current()
		_cam.fov = 60.0
		_t.get("raids").set("_raid_t", 99999.0)
		_plan()
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			print("S244_TOWN_PROGRESSION DONE – ", _steps.size(), " shots saved to ", _dir)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + nm + ".png")
			print("SAVED ", nm, " lv=", _steps[i][2])
	return false
