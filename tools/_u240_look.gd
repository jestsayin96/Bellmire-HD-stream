extends SceneTree
## U240: band caption selection (card vs card_short) at 100/125/150, windowed, market-ON L12 skyline.
var _t: Node3D
var _f := 0
var _si := 0
var _scs := [1.0, 1.25, 1.5]
const OUT := "res://renders/cycles/20261129_u240"
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	_t.set("market_tier_on", true)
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
	fh._town_t = 1e9
	var k := _f - 60
	var ph := k % 60
	if ph == 1:
		UiTheme.set_scale(_scs[_si])
		if k < 5:
			_t.call("show_level", 12, true)
	elif ph == 20:
		var cs := fh._panel as HudDock.ChronicleScroll
		cs.set_town({"level": 12, "tiers": 12, "frac": 0.5, "maxed": false, "to_next": 19, "name": "A Market-Day Town",
			"caption": "The guild post has a door, and a lamp over it.", "caption_short": "A guild post, a lamp."})
		fh._place_chrome()
		fh._rebuild()
	elif ph == 50:
		var cs := fh._panel as HudDock.ChronicleScroll
		var r := cs.band_rect()
		print("U240 scale=%s band_w=%.0f" % [_scs[_si], r.size.x])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s%d.png" % int(_scs[_si] * 100)))
		_si += 1
		if _si >= _scs.size():
			print("U240_DONE")
			return true
	return false
