extends Node
## U274: windowed Chronicle town-band sweep at LV 5/8/12 x 100/125/150%.
func _find_cs(n: Node) -> Node:
	for c in n.find_children("*", "", true, false):
		if c.has_method("set_town") and c.has_method("band_rect"):
			return c
	return null
func _ready() -> void:
	var inst: Node = (load("res://Town.tscn") as PackedScene).instantiate()
	add_child(inst)
	for i in range(240):
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	var eco = inst.get("economy")
	var scr: Script = eco.get_script()
	var lv: Array = scr.get_script_constant_map().get("TOWN_LEVELS")
	var cs = _find_cs(get_tree().root)
	print("U274: cs=", cs, " levels=", lv.size())
	if cs == null:
		get_tree().quit()
		return
	var caps = UiTheme.town_captions()
	var mock: Array = [
		{"part": "wall", "name": "Wall", "tier": 3, "tier_max": 3},
		{"part": "keep", "name": "Keep", "tier": 2, "tier_max": 3},
		{"part": "market", "name": "Market", "tier": 2, "tier_max": 3},
		{"part": "church", "name": "Church", "tier": 1, "tier_max": 3}]
	for target in [5, 8, 12]:
		var tp: Dictionary = {}
		for sc in range(0, 200000, 5):
			tp = UiTheme.town_progress(lv, sc)
			if int(tp.get("level", 1)) == target:
				# nudge into the level so the bar is part-filled
				tp = UiTheme.town_progress(lv, sc + 12)
				break
		var ti: int = int(target) - 1
		tp["caption"] = String((caps["card"] as Array)[ti])
		tp["caption_short"] = String((caps["short"] as Array)[ti])
		tp["tier_count"] = tp.get("tiers", 12)
		tp["tiers"] = mock
		print("U274: level ", tp.get("level"), " keys ", tp.keys())
		for s in [1.0, 1.25, 1.5]:
			UiTheme.set_scale(s)
			for i in range(20):
				await get_tree().process_frame
			cs = _find_cs(get_tree().root)
			if cs == null:
				print("U274: cs lost")
				continue
			var fh: Node = null
			for c in get_tree().root.find_children("*", "", true, false):
				if c.has_method("_push_town"):
					fh = c
					break
			if fh != null:
				fh.set("_town_t", 1.0e9)
			var had: float = cs.band_h()
			cs.set_town(tp)
			if fh != null and absf(cs.band_h() - had) > 0.5:
				fh._place_chrome()
				fh._rebuild()
				cs = _find_cs(get_tree().root)
				cs.set_town(tp)
			for i in range(4):
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var p: String = "res://renders/u274_lv%d_%d.png" % [target, int(s * 100)]
			img.save_png(p)
			print("U274: SAVED ", p, " ", img.get_width(), "x", img.get_height())
	get_tree().quit()
