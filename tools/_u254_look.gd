extends SceneTree
## U254: confirm town band renders with the restored import cache.
## Windowed 1920x1080 at 100%. TIER_ROW_ON stays false (gated).
var _t: Node3D
var _f := 0
const OUT := "res://renders/cycles/20261129_u254"
func _initialize() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
func _feed() -> FeedHUD:
	for c in _t.get_children():
		if c is FeedHUD: return c
	return null
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	if _f == 80:
		UiTheme.set_scale(1.0)
	if _f == 100:
		var h := _feed()
		if h == null:
			print("U254 NO FEED HUD"); quit(2); return true
		print("U254 FEED OK")
	if _f == 150:
		# Report panel stats
		var ps: Array = []
		for n in root.find_children("*", "Control", true, false):
			var c := n as Control
			if c == null or not c.is_visible_in_tree() or not (c is PanelContainer or c is Panel):
				continue
			var r := c.get_global_rect()
			if r.size.x >= 40 and r.size.y >= 20:
				ps.append([c.name, r])
		var vp := Rect2(Vector2.ZERO, Vector2(1920, 1080))
		var clipped := 0
		var overl := 0
		for i in ps.size():
			var r: Rect2 = ps[i][1]
			print("U254 PANEL %s %s" % [ps[i][0], r])
			if not vp.encloses(r.grow(-1.0)):
				clipped += 1
			for j in range(i + 1, ps.size()):
				var q: Rect2 = ps[j][1]
				if r.intersects(q) and not r.encloses(q) and not q.encloses(r):
					overl += 1
		print("U254 panels=%d clipped=%d overlaps=%d" % [ps.size(), clipped, overl])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s100_f150.png"))
		print("U254 SAVED")
	if _f >= 160:
		quit()
	return false
