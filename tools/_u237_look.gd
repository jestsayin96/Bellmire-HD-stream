extends SceneTree
## U237: the 71-char growth_tiers.card caption through the Chronicle town band's name slot, market-ON L12 skyline, windowed.
var _t: Node3D
var _f := 0
var _sc := 1.5
const CAP := "Dense streets, a ring of homes outside the wall, traffic at every gate."
const OUT := "res://renders/cycles/20261128_u237"
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.is_valid_float():
			_sc = float(a)
	root.size = Vector2i(1920, 1080)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	_t.set("market_tier_on", true)
	root.add_child(_t)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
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
	fh._town_t = 1e9
	if k == 1:
		UiTheme.set_scale(_sc)
		_t.call("show_level", 12, true)
	elif k == 40:
		var cs := fh._panel as HudDock.ChronicleScroll
		cs.set_town({"level": 12, "tiers": 12, "frac": 0.5, "maxed": false, "to_next": 19, "name": CAP})
		fh._place_chrome()
		fh._rebuild()
		fh.source.append("Odo mended a fence 3")
	elif k == 160:
		var cs := fh._panel as HudDock.ChronicleScroll
		var r := cs.band_rect()
		var font := cs._wordmark_font()
		var fs := maxi(14, UiTheme.px(21))
		var lv := 12
		var tsz := font.get_string_size("LV 12", HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		var plate_end := r.position.x + tsz.x + cs._p(14.0)
		var nfs := maxi(13, UiTheme.px(18))
		var nsz := font.get_string_size("19 to go", HORIZONTAL_ALIGNMENT_LEFT, -1, nfs)
		var nw := font.get_string_size(CAP.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var bar_w := clampf(r.size.x * 0.34, cs._p(120.0), cs._p(300.0))
		var bar_cap := r.end.x - nsz.x - cs._p(20.0) - (plate_end + cs._p(10.0)) - nw
		var barx := clampf(bar_cap, cs._p(70.0), bar_w)
		var room := (r.end.x - barx - nsz.x - cs._p(10.0)) - cs._p(10.0) - (plate_end + cs._p(10.0))
		var floor_fs := maxi(12, int(float(fs) * 0.72))
		var w_floor := font.get_string_size(CAP.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, floor_fs).x
		print("U237 scale=%s band_w=%.0f room=%.0f full_w=%.0f floor_fs_w=%.0f fs=%d floor_fs=%d fits_full=%s fits_floor=%s chars=%d" % [_sc, r.size.x, room, nw, w_floor, fs, floor_fs, nw <= room, w_floor <= room, CAP.length()])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s%d.png" % int(_sc * 100)))
		print("U237_DONE")
		return true
	return false
