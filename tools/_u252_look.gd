extends SceneTree
## U252: follow-up to U246 - FeedHUD DOES instantiate (U246 never printed NO FEED HUD); this clears the standing card first and logs stats/feed_log/_shown so the flood is accounted for. L74 - the Chronicle (town level chip + bar) AND the feed under a live flood at 150%, one frame.
## Windowed 1920x1080. Logs every visible panel rect + overlap/clip flags at two sample points, saves frames.
var _t: Node3D
var _f := 0
var SC := 1.0
const OUT := "res://renders/cycles/20261129_u252"
const W1 := ["moss","flint","ember","thistle","wren","cinder","barley","sorrel","tallow","hazel","pitch","bracken"]
func _initialize() -> void:
	var ua := OS.get_cmdline_user_args()
	if ua.size() > 0: SC = float(ua[0])
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
func _feed() -> FeedHUD:
	for c in _t.get_children():
		if c is FeedHUD: return c
	return null
func _report(tag: String) -> void:
	var ps: Array = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not c.is_visible_in_tree() or not (c is PanelContainer or c is Panel):
			continue
		var r := c.get_global_rect()
		if r.size.x >= 40 and r.size.y >= 20:
			ps.append([c.name, r])
	for n2 in root.find_children("*", "Label", true, false):
		var lb := n2 as Label
		if lb.is_visible_in_tree() and lb.text.begins_with("Now watching"):
			var fsz := lb.get_theme_font_size("font_size")
			var tw := lb.get_theme_font("font").get_string_size(lb.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			print("U252 NW %s fs=%d textw=%.0f boxw=%.0f trimmed=%s | %s" % [tag, fsz, tw, lb.size.x, str(tw + 26.0 > lb.size.x + 1.0), lb.text])
	var vp := Rect2(Vector2.ZERO, Vector2(1920, 1080))
	var clipped := 0
	var overl := 0
	for i in ps.size():
		var r: Rect2 = ps[i][1]
		print("U252 PANEL %s %s %s" % [tag, ps[i][0], r])
		if not vp.encloses(r.grow(-1.0)):
			clipped += 1
		for j in range(i + 1, ps.size()):
			var q: Rect2 = ps[j][1]
			if r.intersects(q) and not r.encloses(q) and not q.encloses(r):
				overl += 1
				print("U252 OVERLAP %s %s | %s" % [tag, ps[i][0], ps[j][0]])
	print("U252 %s panels=%d clipped=%d overlaps=%d" % [tag, ps.size(), clipped, overl])
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s%d_%s.png" % [int(round(SC * 100.0)), tag]))
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	if _f == 60:
		HudDock.TIER_ROW_ON = true
		FeedHUD.mock_built_tiers = [{"k":"Wall","t":2,"max":3},{"k":"Hall","t":1,"max":3}]
	if _f == 80:
		UiTheme.set_scale(SC)
	if _f == 100:
		var h := _feed()
		if h == null:
			print("U252 NO FEED HUD - NO VERDICT"); quit(2); return true
		print("U252 FEED OK class=%s card_showing=%s panel_vis=%s" % [h.get_class(), h.card_showing(), h._panel.visible])
		h._card_t = 0.0
		h._card.visible = false
		for w in W1:
			h.source.append("Goodwife %s picks up a %s log" % [w, w])
			h.source.append("Goodwife %s chops a %s bough" % [w, w])
		for w in W1.slice(0, 6):
			h.source.append("A %s caravan reaches the market square" % w)
		for w in W1.slice(0, 4):
			h.source.append("Brother %s has fallen to the raiders at the %s gate" % [w.capitalize(), w])
	if _f == 400:
		var h2 := _feed()
		print("U252 STATS f=%d %s shown=%d pending=%d card=%s panel_vis=%s panel_rect=%s" % [_f, h2.stats, h2._shown.size(), h2._pending.size(), h2.card_showing(), h2._panel.visible, h2._panel.get_global_rect()])
		for l in h2.feed_log.slice(maxi(0, h2.feed_log.size() - 6)):
			print("U252 LOG ", l)
		_report("f%d" % _f)
	if _f == 410:
		var h3 := _feed()
		print("U252 BAND_H %.0f" % h3._panel.band_h())
	if _f == 420:
		print("U252_DONE")
		quit(0)
		return true
	return false
