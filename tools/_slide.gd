extends RefCounted
## foot sliding: a hero is carried across the square at set speeds while its own gait code drives the legs.
## While a foot is on the ground it should hold still: slide = how fast the planted foot moves / how fast the body moves.
func run(h):
	var t = h.town
	await h.wait(16.0)
	await h.solo()
	t.chat_line("sl", "Slider", "!enlist knight")
	await h.wait(6.0)
	var b = t.heroes["sl"]
	b.set_physics_process(false)
	var cam := Camera3D.new()
	t.add_child(cam)
	cam.current = true
	var tree: SceneTree = h.get_tree()
	for v: float in [1.1, 1.8, 2.5, 3.9, 5.85, 7.0, 8.4]:
		var start := Vector3(-30, 0, 10)
		b.global_position = start
		b.rotation.y = PI / 2.0
		b.visible = true
		Rig.play(b._anim, "Walking_A")
		var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
		var feet := [sk.find_bone("ball_l"), sk.find_bone("ball_r")]
		var samples: Array = []
		var x := 0.0
		var t0 := Time.get_ticks_msec()
		var last := Time.get_ticks_usec()
		var shots := 0
		while Time.get_ticks_msec() - t0 < 4500:
			await tree.physics_frame
			var dt := 1.0 / Engine.physics_ticks_per_second
			x += v * dt
			b.global_position = start + Vector3(x, 0, 0)
			cam.global_position = b.global_position + Vector3(0, 1.3, 5.0)
			cam.look_at(b.global_position + Vector3(0, 0.9, 0))
			await tree.process_frame
			if Time.get_ticks_msec() - t0 > 2000:
				var row: Array = []
				for f: int in feet:
					row.append(sk.global_transform * sk.get_bone_global_pose(f).origin)
				samples.append([row, b.global_position])
		var low := 1e9
		for s in samples:
			low = minf(low, minf(s[0][0].y, s[0][1].y))
		var moved := 0.0
		var body := 0.0
		for i in range(1, samples.size()):
			for f in 2:
				var a: Vector3 = samples[i - 1][0][f]
				var c: Vector3 = samples[i][0][f]
				if a.y < low + 0.05 and c.y < low + 0.05:
					moved += Vector2(c.x - a.x, c.z - a.z).length()
					body += Vector2(samples[i][1].x - samples[i - 1][1].x, samples[i][1].z - samples[i - 1][1].z).length()
		print("[SLIDE] v=%.2f clip=%s speed_scale=%.2f planted_frames_slide=%.2f samples=%d" % [v, b._anim.current_animation, b._anim.speed_scale, moved / maxf(0.001, body), samples.size()])
	h.get_tree().quit()
