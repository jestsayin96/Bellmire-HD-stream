extends RefCounted
## the arena boss with its name and health bar
func run(h):
	var t = h.town
	await h.wait(14.0)
	await h.solo()
	t.chat_line("k1", "Fighter", "!enlist knight")
	await h.wait(3.0)
	t.rally._begin_rally()
	await h.wait(3.0)
	t.rally.boss_hp = int(t.rally.boss_hp_max * 0.6)
	var a: Dictionary = t.rally._arena_info()
	var at: Vector3 = t.rally.boss_node.global_position
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	var tw: Vector3 = a["toward"] if not a.is_empty() else Vector3(0, 0, 1)
	cam.global_position = at + tw * 13.0 + Vector3(0, 6.0, 0)
	cam.look_at(at + Vector3(0, 2.2, 0))
	await h.wait(1.5)
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT"))
	var bar = t.rally.boss_node.get_node_or_null("hpbar")
	print("[BOSS] bar=%s visible=%s name=%s hp=%d/%d" % [bar != null, bar != null and bar.visible, t.rally.boss_name, t.rally.boss_hp, t.rally.boss_hp_max])
	h.get_tree().quit()
