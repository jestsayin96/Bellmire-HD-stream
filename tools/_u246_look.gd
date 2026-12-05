extends SceneTree
## U246: L74 - the Chronicle (town level chip + bar) AND the feed under a live flood at 150%, one frame.
## Windowed 1920x1080. Logs every visible panel rect + overlap/clip flags at two sample points, saves frames.
var _t: Node3D
var _f := 0
const OUT := "res://renders/cycles/20261129_u246"
const W1 := ["moss","flint","ember","thistle","wren","cinder","barley","sorrel","tallow","hazel","pitch","bracken"]
func _initialize() -> void:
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
	var vp := Rect2(Vector2.ZERO, Vector2(1920, 1080))
	var clipped := 0
	var overl := 0
	for i in ps.size():
		var r: Rect2 = ps[i][1]
		print("U246 PANEL %s %s %s" % [tag, ps[i][0], r])
		if not vp.encloses(r.grow(-1.0)):
			clipped += 1
		for j in range(i + 1, ps.size()):
			var q: Rect2 = ps[j][1]
			if r.intersects(q) and not r.encloses(q) and not q.encloses(r):
				overl += 1
				print("U246 OVERLAP %s %s | %s" % [tag, ps[i][0], ps[j][0]])
	print("U246 %s panels=%d clipped=%d overlaps=%d" % [tag, ps.size(), clipped, overl])
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s150_%s.png" % tag))
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	if _f == 80:
		UiTheme.set_scale(1.5)
	if _f == 100:
		var h := _feed()
		if h == null:
			print("U246 NO FEED HUD - NO VERDICT"); quit(2); return true
		for w in W1:
			h.source.append("Goodwife %s picks up a %s log" % [w, w])
			h.source.append("A %s caravan reaches the market square" % w)
		h.source.append("Brother Flint has fallen to the raiders at the north gate")
		h.source.append("The town of Bellmire has grown to level 3")
	if _f == 130:
		_report("a")
	if _f == 190:
		_report("b")
		print("U246_DONE")
		quit(0)
		return true
	return false
