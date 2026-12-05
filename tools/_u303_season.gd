extends SceneTree
## U303: windowed worst-case render of the U298 dropbag chip in the Chronicle town band.
## Longest town caption x 3 states x 100/125/150%. Run windowed --resolution 1920x1080.
var _t: Node3D
var _eye: RtsCamera
var _f := 0
var _fh: FeedHUD
var _cases: Array = []
var _ci := 0
var _at := 0
var _fails := 0
const OUT := "res://renders/cycles/20261204_u303"

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))

func _find() -> FeedHUD:
	for n in root.find_children("*", "", true, false):
		if n is FeedHUD:
			return n
	return null

func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		_eye = RtsCamera.new()
		_t.add_child(_eye)
		_eye.setup(_t)
	if _f == 80:
		_fh = _find()
		if _fh == null or not (_fh._panel is HudDock.ChronicleScroll):
			print("U303_NOCHRONICLE")
			return true
		var now := int(Time.get_unix_time_from_system())
		var life: int = Roster.BAG_LIFE_S
		# (tag, scale, bag count, seconds left)
		for sc in [1.0, 1.25, 1.5]:
			_cases.append(["n", sc, 3, 272, 12, 5])
			_cases.append(["hot", sc, 12, 45, 1, 0])
			_cases.append(["big", sc, 99, 7199, 123, 6])
			_cases.append(["nobag", sc, 0, 0, 7, 3])
		_start_case()
	if _f > 80 and _ci < _cases.size():
		var k := _f - _at
		if k == 15:
			_inject()
		if k == 30:
			_shoot()
			_ci += 1
			if _ci >= _cases.size():
				UiTheme.set_scale(1.0)
				print("U303_DONE cases=%d fails=%d" % [_cases.size(), _fails])
				return true
			_start_case()
	return false

func _start_case() -> void:
	var c: Array = _cases[_ci]
	UiTheme.set_scale(float(c[1]))
	var r: Roster = _t.get("roster")
	var now := int(Time.get_unix_time_from_system())
	r.bags = []
	for i in int(c[2]):
		r.bags.append({"owner": "x%d" % i, "name": "N%d" % i, "floor": 5, "gold": 10, "potions": 1, "oil": 0, "t": now - (Roster.BAG_LIFE_S - int(c[3]))})
	_fh = _find()
	_fh._town_t = 0.0
	_at = _f

func _shoot() -> void:
	var c: Array = _cases[_ci]
	var cs: HudDock.ChronicleScroll = _fh._panel
	# force the worst caption: the longest card caption the theme has
	var caps := UiTheme.town_captions()
	var longest := ""
	for s in (caps["card"] as Array):
		if String(s).length() > longest.length():
			longest = String(s)
	var tp: Dictionary = cs.town.duplicate()
	tp["caption"] = longest
	tp["season_n"] = int(c[4])
	tp["season_d"] = int(c[5])
	var br := cs.band_rect()
	br.position += cs.get_global_rect().position
	var tag := "%s_s%d" % [c[0], int(round(float(c[1]) * 100.0))]
	var img := root.get_texture().get_image()
	var crop := Rect2i(Vector2i(maxi(0, int(br.position.x) - 10), maxi(0, int(br.position.y) - 10)), Vector2i(mini(img.get_width() - maxi(0, int(br.position.x) - 10), int(br.size.x) + 20), mini(img.get_height() - maxi(0, int(br.position.y) - 10), int(br.size.y) + 20)))
	var cimg := img.get_region(crop)
	cimg.save_png(ProjectSettings.globalize_path(OUT + "/band_%s.png" % tag))
	img.save_png(ProjectSettings.globalize_path(OUT + "/full_%s.png" % tag))
	var ok: bool = cs.sheet_rect().encloses(br)
	if not ok:
		_fails += 1
	print("U303_SHOT %s band=%s bag_n=%s bag_s=%s sea=%s/%s capw=%d window=%s inside_sheet=%s" % [tag, br, str(cs.town.get("bag_n")), str(cs.town.get("bag_s")), str(cs.town.get("season_n")), str(cs.town.get("season_d")), longest.length(), root.size, ok])

func _inject() -> void:
	var c: Array = _cases[_ci]
	var cs: HudDock.ChronicleScroll = _fh._panel
	var caps := UiTheme.town_captions()
	var longest := ""
	for s in (caps["card"] as Array):
		if String(s).length() > longest.length():
			longest = String(s)
	var tp: Dictionary = cs.town.duplicate()
	tp["caption"] = longest
	tp["season_n"] = int(c[4])
	tp["season_d"] = int(c[5])
	_fh._town_t = -100000.0
	cs.set_town(tp)
