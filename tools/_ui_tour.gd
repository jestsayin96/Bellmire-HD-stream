extends RefCounted
## Every screen, photographed at 1080p and 1440p. TOUR=before|after names the folder under docs/ui_round_28dec.
## Run: JESTS_PLAY=1 TOUR=after CAP_T=400 sh tools/_cap.sh tools/_ui_tour.gd tour
var t
var pl
var a
var res := ""

func _wait(s: float) -> void:
	await t.get_tree().create_timer(s, true, false, true).timeout

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = t.get_viewport().get_texture().get_image()
	img.save_jpg(OS.get_environment("JESTS_CAP") + "/%s_%s.jpg" % [name, res], 0.85)

func _go(at: Vector3, face: Vector3) -> void:
	at.y = t.height_at(at.x, at.z)
	pl.body.global_position = at
	pl.body.reset_physics_interpolation()
	pl.yaw = atan2(-(face.x - at.x), -(face.z - at.z))

func run(h):
	t = h.town
	await h.wait(22.0)
	pl = t.get_node("Player")
	pl.no_save = true
	a = pl.arena
	var have := func(prop: String) -> bool: return prop in pl
	var sizes := [Vector2i(1920, 1080), Vector2i(2560, 1440)]
	if OS.get_environment("UI_720") != "":
		sizes = [Vector2i(1280, 720)]
	for size in sizes:
		res = str(size.y)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		DisplayServer.window_set_position(DisplayServer.screen_get_position(DisplayServer.get_primary_screen()))
		DisplayServer.window_set_size(size)
		await _wait(2.0)
		print("[TOUR] window ", DisplayServer.window_get_size())
		if have.call("title"):
			pl.title.show_title()
			await _wait(2.5)
			await _shot("title")
			pl.title.show_loading(0.6)
			await _wait(1.0)
			await _shot("loading")
			pl.title.hide_all()
		# the town square, hotbar and quest
		a.guide.step = 4
		_go(t._market_pos + Vector3(4, 0, 9), t._market_pos)
		await _wait(2.0)
		await _shot("hud_town")
		# a fight
		var f = a.foes.filter(a.alive)[0]
		_go(f.global_position + Vector3(1.0, 0, -3.2), f.global_position)
		a.set_target(f)
		a.start_attack()
		await _wait(0.4)
		a.use_slot(0)
		f.hurt(7.0, true)
		a.me["hp"] = float(a.me["max"]) * 0.22
		await _wait(0.5)
		await _shot("hud_fight")
		a.me["hp"] = a.me["max"]
		a.feel.banner("LEVEL 7", "JestSayin96 grows stronger")
		a.stream.note("Viewer One raises a toast to you")
		a.stream.note("Viewer Two votes wild (wild 1, calm 0)")
		await _wait(0.8)
		await _shot("banner_feed")
		if a.hud.has_method("hover"):
			a.hud.hover(0)
			await _wait(0.4)
			await _shot("tooltip")
			a.hud.hover(-1)
		a.set_target(null)
		# panels
		for kind in ["store", "bank", "jobs"]:
			_go(t._market_pos + Vector3(4, 0, 9), t._market_pos)
			a.services.open = kind
			a.services._at = pl.body.global_position
			a.services._show(String(a.services.TITLES.get(kind, kind)).capitalize(), "What will it be?")
			await _wait(0.8)
			await _shot("shop_" + kind)
			a.services.close()
		var folk: Array = t.people.filter(func(v): return is_instance_valid(v) and v.is_visible_in_tree() and not a.services.TITLES.has(String(v.role)) and String(v.get("person_name")) != "")
		if not folk.is_empty():
			var v = folk[0]
			_go(v.global_position + Vector3(0, 0, 1.6), v.global_position)
			await _wait(0.4)
			a.services.interact()
			await _wait(1.5)
			await _shot("talk")
			a.services.close()
		if have.call("sheet"):
			pl.sheet.show_sheet("character")
			await _wait(1.2)
			await _shot("character")
			pl.sheet.show_sheet("bags")
			await _wait(0.8)
			await _shot("bags")
			pl.sheet.close()
		if have.call("map"):
			await _shot("minimap")
			pl.map.toggle()
			await _wait(0.8)
			await _shot("worldmap")
			pl.map.toggle()
		for page in ["pause", "settings", "keys", "pad", "coop"]:
			pl.menu.show_menu()
			pl.menu._page(page)
			await _wait(0.6)
			await _shot("menu_" + page)
			pl.menu.close()
		pl.enter(t._post_clear(a.services.places.filter(func(p): return p[0] == "door")[0][1], 0.4), "tavern")
		await _wait(1.0)
		await _shot("inside")
		pl.leave()
		await _wait(0.5)
	var dir := ProjectSettings.globalize_path("res://docs/ui_round_28dec/" + OS.get_environment("TOUR"))
	DirAccess.make_dir_recursive_absolute(dir)
	print("[TOUR] done")
	t.get_tree().quit()
