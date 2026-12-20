extends RefCounted
## side-on frames of a hero walking and running, for judging foot sliding by eye
func run(h):
	var t = h.town
	await h.wait(14.0)
	await h.solo()
	t.chat_line("sl", "Slider", "!enlist knight")
	await h.wait(5.0)
	var b = t.heroes["sl"]
	b.set_physics_process(false)
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	var tree: SceneTree = h.get_tree()
	var out := OS.get_environment("FOOT_OUT")
	for v: float in [1.8, 5.85]:
		var start := Vector3(-30, float(t.call("height_at", -30.0, 10.0)), 10)
		b.global_position = start
		b.rotation.y = PI / 2.0
		b.visible = true
		Rig.play(b._anim, "Walking_A")
		var x := 0.0
		for i in 140:
			await tree.physics_frame
			x += v / Engine.physics_ticks_per_second
			b.global_position = start + Vector3(x, 0, 0)
			cam.global_position = b.global_position + Vector3(0, 1.1, 3.6)
			cam.look_at(b.global_position + Vector3(0, 0.8, 0))
			if i >= 80 and i % 2 == 0:
				await RenderingServer.frame_post_draw
				t.get_viewport().get_texture().get_image().save_png("%s/%d_%03d.png" % [out, int(v), i])
	h.get_tree().quit()
