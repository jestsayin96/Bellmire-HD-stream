extends SceneTree
## U245: L74 theme half - every HUD panel at 100/125/150, windowed 1920x1080. Logs visible panel rects,
## flags clipped/overlapping panels, saves one frame per scale.
var _t: Node3D
var _f := 0
var _step := 0
const OUT := "res://renders/cycles/20261129_u245"
const SC := [1.0, 1.25, 1.5]
func _initialize() -> void:
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)
func _panels() -> Array:
	var out: Array = []
	for n in root.find_children("*", "Control", true, false):
		var c := n as Control
		if c == null or not c.is_visible_in_tree():
			continue
		if not (c is PanelContainer or c is Panel):
			continue
		var r := c.get_global_rect()
		if r.size.x < 40 or r.size.y < 20:
			continue
		out.append([c.name, r])
	return out
func _process(_dt: float) -> bool:
	_f += 1
	if _f == 20:
		var eye := RtsCamera.new()
		_t.add_child(eye)
		eye.setup(_t)
	if _f < 80:
		return false
	var k := _f - 80
	var ph := k % 60
	if ph == 1:
		UiTheme.set_scale(float(SC[_step]))
	elif ph == 45:
		var ps := _panels()
		var vp := Rect2(Vector2.ZERO, Vector2(1920, 1080))
		var clipped := 0
		var overl := 0
		for i in ps.size():
			var r: Rect2 = ps[i][1]
			if not vp.encloses(r.grow(-1.0)):
				clipped += 1
				print("U245 CLIP scale=%s %s %s" % [SC[_step], ps[i][0], r])
			for j in range(i + 1, ps.size()):
				var q: Rect2 = ps[j][1]
				if r.intersects(q) and not r.encloses(q) and not q.encloses(r):
					overl += 1
					print("U245 OVERLAP scale=%s %s %s | %s %s" % [SC[_step], ps[i][0], r, ps[j][0], q])
		print("U245 scale=%s panels=%d clipped=%d overlaps=%d" % [SC[_step], ps.size(), clipped, overl])
		root.get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + "/s%d.png" % int(float(SC[_step]) * 100)))
		_step += 1
		if _step >= SC.size():
			print("U245_DONE")
			return true
	return false
