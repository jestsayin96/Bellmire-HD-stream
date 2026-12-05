extends SceneTree
## U242: LIVE town_captions -> set_town path (no injection) on merged main, windowed, 100/125/150, L12 + L6
var _t: Node3D
var _f := 0
var _step := 0
const OUT := "res://renders/cycles/20261129_u242"
const PLAN := [[12,1.0],[12,1.25],[12,1.5],[6,1.5],[1,1.0]]
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
func _fh() -> FeedHUD:
	for n in root.find_children("*", "", true, false):
		if n is FeedHUD:
			return n
	return null
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	var fh := _fh()
	if _f < 60 or fh == null:
		return false
	var k := _f - 60
	var ph := k % 70
	var pl: Array = PLAN[_step]
	if ph == 1:
		UiTheme.set_scale(float(pl[1]))
		var eco: Object = _t.get("economy")
		var lv: Array = (eco.get_script() as Script).get_script_constant_map()["TOWN_LEVELS"]
		var need := int(lv[int(pl[0]) - 1]["at"]) + 2
		var base := int(eco.call("town_score")) - int(eco.get("renown")) * 2
		eco.set("renown", maxi(0, int(ceil((need - base) / 2.0))))
		fh._town_t = 0.0
	elif ph == 40:
		var cs := fh._panel as HudDock.ChronicleScroll
		var tp := UiTheme.town_progress((( _t.get("economy") as Object).get_script() as Script).get_script_constant_map()["TOWN_LEVELS"], int((_t.get("economy") as Object).call("town_score")))
		var caps := UiTheme.town_captions()
		var ti := int(tp["level"]) - 1
		print("U242 want_lv=%d scale=%s got_lv=%s to_next=%s card='%s' short='%s' band=%s" % [pl[0], pl[1], tp["level"], tp.get("to_next"), (caps["card"] as Array)[ti], (caps["short"] as Array)[ti], cs.band_rect()])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/lv%d_s%d.png" % [pl[0], int(float(pl[1]) * 100)]))
		_step += 1
		if _step >= PLAN.size():
			print("U242_DONE")
			return true
	return false
