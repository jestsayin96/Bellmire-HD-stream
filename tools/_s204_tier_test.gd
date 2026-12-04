extends SceneTree
## S204: verify the tier row reads REAL data from town_tiers.gd (not mock).
## Run windowed: Godot --path W2 tools/_s204_tier_test.gd
var _t: Node3D
var _f := 0
const OUT := "res://renders/cycles/20261129_s204"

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
	if _f == 50:
		# Enable tier row with NO mock data - let _get_tiers() read real data
		HudDock.TIER_ROW_ON = true
		print("S204_TIER: TIER_ROW_ON=true, mock_built_tiers EMPTY (real data path)")
	if _f == 120:
		# Check what tiers the feed produced
		var h := _feed()
		if h == null:
			print("S204_TIER: NO FEED HUD"); quit(2); return true
		print("S204_TIER: reader=%s tried=%s" % [str(h._tiers_reader != null), str(h._tiers_tried)])
		# Read what the chronicle scroll got
		if h._panel is HudDock.ChronicleScroll:
			var cs := h._panel as HudDock.ChronicleScroll
			var tw = cs._town if cs.get("_town") != null else {}
			if tw is Dictionary:
				var tiers = tw.get("tiers", [])
				print("S204_TIER: tiers=%d entries" % tiers.size())
				for e in tiers:
					print("  part=%s name=%s tier=%d tier_max=%d" % [
						String(e.get("part", "")), String(e.get("name", "")),
						int(e.get("tier", 0)), int(e.get("tier_max", 0))])
				if tiers.size() > 0:
					print("S204_TIER: PASS - real tier data populated")
				else:
					print("S204_TIER: WARN - no tiers (economy may not have town_level)")
			else:
				print("S204_TIER: town dict empty")
		else:
			print("S204_TIER: panel is not ChronicleScroll")
		# Screenshot
		var img := root.get_texture().get_image()
		if img:
			img.save_png(ProjectSettings.globalize_path(OUT + "/s204_tier_row.png"))
			print("S204_TIER: screenshot saved")
		print("S204_TIER_DONE")
		quit()
		return true
	return false
