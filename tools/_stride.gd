extends RefCounted
## the ground speed each gait clip is made for, on this body: how fast the planted foot travels back under a body
## standing still (metres a second at speed 1, per unit of model scale)
func run(h):
	var t = h.town
	await h.wait(14.0)
	var st = load("res://tools/_stage.gd").new()
	st.open(t, Vector2i(400, 300))
	var UB = load("res://scripts/universal_body.gd")
	for female in [false, true]:
		var b: Node3D = UB.hero("knight", female, 1)
		st.add(b, Vector3.ZERO)
		var sk: Skeleton3D = b.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = b.find_children("*", "AnimationPlayer", true, false)[0]
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		ap.playback_default_blend_time = 0.0
		for clip in ["Walking_A", "Running_B", "Running_A"]:
			ap.play(clip, 0.0)
			var length := ap.get_animation(clip).length
			var n := 240
			var pts: Array = []
			var low := 1e9
			for i in n:
				ap.seek(length * i / n, true)
				ap.advance(0.0)
				var row: Array = []
				for f in ["ball_l", "ball_r"]:
					var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(f)).origin
					row.append(p)
					low = minf(low, p.y)
				pts.append(row)
			var sum := 0.0
			var cnt := 0
			for i in range(1, n):
				for f in 2:
					if pts[i][f].y < low + 0.05 and pts[i - 1][f].y < low + 0.05:
						sum += -(pts[i][f].z - pts[i - 1][f].z) / (length / n)
						cnt += 1
			print("[STRIDE] %s female=%s mps=%.2f per_scale=%.2f stance_share=%.2f length=%.2f scale=%.2f" % [clip, female, sum / maxf(1, cnt), sum / maxf(1, cnt) / b.scale.x, cnt / float(2 * n), length, b.scale.x])
	h.get_tree().quit()
