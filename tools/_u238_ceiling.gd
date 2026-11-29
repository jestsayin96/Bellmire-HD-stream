extends SceneTree
## U238: character ceiling of the Chronicle band name slot at 100/125/150%, windowed. Measures every growth_tiers.card.
var _t: Node3D
var _f := 0
var _si := 0
var _scs := [1.0, 1.25, 1.5]
var _cards: Array = []
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://data/lore_lines.json"))
	for tr in j["growth_tiers"]["tiers"]:
		_cards.append(str(tr["see"]))
	_cards.append("Dense streets, a ring of homes outside the wall, traffic at every gate.")
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	_t.set("market_tier_on", true)
	root.add_child(_t)
func _fh() -> FeedHUD:
	for n in root.find_children("*", "", true, false):
		if n is FeedHUD:
			return n
	return null
func _room(cs: HudDock.ChronicleScroll, r: Rect2, font: Font, fs: int, cap: String) -> float:
	var tsz := font.get_string_size("LV 12", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var plate_end := r.position.x + tsz.x + cs._p(14.0)
	var nfs := maxi(13, UiTheme.px(18))
	var nsz := font.get_string_size("19 to go", HORIZONTAL_ALIGNMENT_LEFT, -1, nfs)
	var nw := font.get_string_size(cap.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bar_w := clampf(r.size.x * 0.34, cs._p(120.0), cs._p(300.0))
	var bar_cap := r.end.x - nsz.x - cs._p(20.0) - (plate_end + cs._p(10.0)) - nw
	var barx := clampf(bar_cap, cs._p(70.0), bar_w)
	return (r.end.x - barx - nsz.x - cs._p(10.0)) - cs._p(10.0) - (plate_end + cs._p(10.0))
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	var fh := _fh()
	if _f < 60 or fh == null:
		return false
	fh._town_t = 1e9
	var k := _f - 60
	var ph := k % 60
	if ph == 1:
		UiTheme.set_scale(_scs[_si])
		if k < 5:
			_t.call("show_level", 12, true)
	elif ph == 20:
		var cs := fh._panel as HudDock.ChronicleScroll
		cs.set_town({"level": 12, "tiers": 12, "frac": 0.5, "maxed": false, "to_next": 19, "name": "X"})
		fh._place_chrome()
		fh._rebuild()
	elif ph == 50:
		var cs := fh._panel as HudDock.ChronicleScroll
		var r := cs.band_rect()
		var font := cs._wordmark_font()
		var fs := maxi(14, UiTheme.px(21))
		var floor_fs := maxi(12, int(float(fs) * 0.72))
		# the room depends on the name width (bar shrinks), so measure per caption
		var fit_full := 0
		var fit_floor := 0
		var longest := 0
		var best_full := 0
		var best_floor := 0
		for c in _cards:
			var s := str(c)
			var rm := _room(cs, r, font, fs, s)
			var wf := font.get_string_size(s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var wl := font.get_string_size(s.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, floor_fs).x
			if wf <= rm: fit_full += 1
			if wl <= rm: fit_floor += 1
			longest = maxi(longest, s.length())
		# ceiling by prefix of the longest caption (real letter mix)
		var longest_s := ""
		for c in _cards:
			if str(c).length() > longest_s.length(): longest_s = str(c)
		for n in range(1, longest_s.length() + 1):
			var p := longest_s.substr(0, n)
			var rm2 := _room(cs, r, font, fs, p)
			if font.get_string_size(p.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= rm2: best_full = n
			if font.get_string_size(p.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, floor_fs).x <= rm2: best_floor = n
		print("U238 scale=%s band_w=%.0f cards=%d longest=%d cards_fit_full=%d cards_fit_floor=%d ceiling_full=%d ceiling_floor=%d fs=%d floor_fs=%d" % [_scs[_si], r.size.x, _cards.size(), longest, fit_full, fit_floor, best_full, best_floor, fs, floor_fs])
		_si += 1
		if _si >= _scs.size():
			print("U238_DONE")
			return true
	return false
