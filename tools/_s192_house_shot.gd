extends SceneTree
## S192: the S191 house shot for ANY shape with a ladder (`-- --shape=b`, default b), and the shape-a
## re-shoot after art's roof-gable fix (`-- --shape=a`). Same verdict as S191: S192_HOUSE_<X> OK only
## if the street-eye levels resolved town_house_<x>_t1, t2, t3 in that order AND the same non-zero
## number of plots wore the tier at every level AND the chosen plot's own base mesh is hidden while
## its tier mesh shows; anything else prints S192_HOUSE_<X> FAIL. Windowed.
## -> renders/cycles/20261129_s192/<shape>_*.png
var _shape := "b"
var _t: Node3D
var _cam: Camera3D
var _f := 0
var _steps: Array = []
var _dir := ""
var _paths: Array = []
var _counts: Array = []
var _own: Array = []
var _plot: Dictionary = {}

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	_dir = ProjectSettings.globalize_path("res://renders/cycles/20261129_s192/")
	DirAccess.make_dir_recursive_absolute(_dir)
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--shape="):
			_shape = String(a).substr(8)

func _eye(at: Vector3, from: Vector3) -> void:
	_cam.global_position = from
	_cam.look_at(at, Vector3.UP)

func _plan() -> bool:
	_t.set("house_%s_tier_on" % _shape, true)
	var n := 0
	for pl in _t.get("plots"):
		if String(pl.get("shape", "")) == _shape and not pl.has("landmark") and String(pl.get("shop", "")) == "" and is_instance_valid(pl.get("node", null)):
			n += 1
			if _plot.is_empty():
				_plot = pl
	print("SHAPE_", _shape.to_upper(), " plain plots=", n)
	if _plot.is_empty():
		return false
	var h: Node3D = _plot["node"]
	var w: Vector3 = h.global_position
	var fz: Vector3 = h.global_transform.basis.z
	fz.y = 0.0
	fz = fz.normalized()
	var sd := Vector3(-fz.z, 0, fz.x)
	print("HOUSE_", _shape.to_upper(), " plot pos=", w, " district=", _plot.get("district", ""))
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 4.0, 0), w + fz * 20.0 + sd * 7.0 + Vector3(0, 4.5, 0)), "street_level%d" % lv, lv])
	for lv in [1, 5, 9]:
		_steps.append([func() -> void:
			_t.call("show_level", lv, true)
			_eye(w + Vector3(0, 2.0, 0), w + fz * 34.0 - sd * 26.0 + Vector3(0, 30.0, 0)), "high_level%d" % lv, lv])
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
			print("S192_HOUSE_", _shape.to_upper(), " FAIL no plain plot of that shape")
			return true
	if _f > 15:
		(_t.get("economy") as Economy).clock = 12.5 / 24.0
	if _f >= 20:
		var i := int((_f - 20) / 25)
		var k := (_f - 20) % 25
		if i >= _steps.size():
			var want: Array = []
			for tt in [1, 2, 3]:
				want.append("res://assets/buildings/town_house_%s_t%d.glb" % [_shape, tt])
			var ok := _paths.size() == 3
			for j in range(mini(_paths.size(), 3)):
				if String(_paths[j]) != String(want[j]):
					ok = false
			var cnt_ok: bool = _counts.size() == 3 and int(_counts[0]) > 0 and _counts[0] == _counts[1] and _counts[1] == _counts[2]
			var own_ok: bool = _own == [true, true, true]
			print("SWAPPED by level=", _counts, " own_plot_swapped=", _own)
			ok = ok and cnt_ok and own_ok
			print("S192_HOUSE_", _shape.to_upper(), (" OK " if ok else " FAIL "), _paths)
			return true
		if k == 0:
			(_steps[i][0] as Callable).call()
		if k == 24:
			var nm: String = _steps[i][1]
			root.get_texture().get_image().save_png(_dir + _shape + "_" + nm + ".png")
			if nm.begins_with("street_"):
				_paths.append(String(_t.get("_house_%s_path" % _shape)))
				_counts.append(int(_t.get("house_%s_swapped" % _shape)))
				var m = _plot.get("tier_mesh", null)
				var base_hidden := true
				for c in (_plot["node"] as Node3D).get_children():
					if c is Node3D and c != m and (c as Node3D).visible:
						base_hidden = false
				_own.append(is_instance_valid(m) and (m as Node3D).visible and base_hidden)
			print("SAVED ", nm, " lv=", _steps[i][2], " house=", _t.get("_house_%s_path" % _shape))
	return false
