extends RefCounted
## Long frame probe: like _play_perf_test, but every slow frame is printed with what else happened on it.
## Play mode frame times: PERF_PHASE=town (camera turning, a new spot every 30 s) or fight (abilities every second).
## Run: JESTS_PLAY=1 PERF_PHASE=town CAP_T=400 sh tools/_cap.sh tools/_play_perf_test.gd perf_town
func run(h):
	var t = h.town
	await h.wait(30.0)
	var pl = t.get_node("Player")
	var a = pl.arena
	var fight := OS.get_environment("PERF_PHASE") == "fight"
	var secs := float(OS.get_environment("PERF_SECS")) if OS.get_environment("PERF_SECS") != "" else 300.0
	var spots := [t._market_pos + Vector3(4, 0, 9), Vector3(-52, 0, -8), Vector3(40, 0, -22), Vector3(0, 0, 45), Vector3(-30, 0, 40), Vector3(30, 0, 60)]
	var ms: Array = []
	var prof := {"draws": 0.0, "proc": 0.0, "phys": 0.0, "n": 0}
	var start := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var next_act := 0.0
	var spot := -1
	var tell := 60.0
	var vp: RID = t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var mon := [Performance.OBJECT_NODE_COUNT, Performance.OBJECT_COUNT, Performance.OBJECT_RESOURCE_COUNT,
		Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION]
	var was: Array = mon.map(func(m): return Performance.get_monitor(m))
	var slow: Array = []
	var mark := [0, 0, 0]      # usec: before draw, after draw, physics frame count
	RenderingServer.frame_pre_draw.connect(func() -> void: mark[0] = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: mark[1] = Time.get_ticks_usec())
	var parts: Array = []      # per frame: total, logic, draw, rest, physics ticks
	while (Time.get_ticks_msec() - start) / 1000.0 < secs:
		await t.get_tree().process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		if mark[0] > last and mark[1] >= mark[0]:
			parts.append([float(ms.back()), (mark[0] - last) / 1000.0, (mark[1] - mark[0]) / 1000.0, (now - mark[1]) / 1000.0, Engine.get_physics_frames() - mark[2]])
		mark[2] = Engine.get_physics_frames()
		last = now
		var is_now: Array = mon.map(func(m): return Performance.get_monitor(m))
		if float(ms.back()) > 40.0:
			var d: Array = []
			for i in range(mon.size()):
				d.append(int(is_now[i] - was[i]))
			slow.append([float(ms.back()), snappedf((Time.get_ticks_msec() - start) / 1000.0, 0.1), d,
				snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.1), snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.1),
				snappedf(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu(), 0.1), snappedf(RenderingServer.viewport_get_measured_render_time_gpu(vp), 0.1)])
		was = is_now
		var el := (Time.get_ticks_msec() - start) / 1000.0
		pl.yaw += 0.25 * float(ms.back()) / 1000.0
		if el >= tell:
			tell += 60.0
			var part := ms.duplicate()
			part.sort()
			var cut: Array = part.slice(int(part.size() * 0.99))
			var sum_all: float = part.reduce(func(x, y): return x + y, 0.0)
			var sum_cut: float = cut.reduce(func(x, y): return x + y, 0.0)
			print("[PERF] so far s=", int(el), " avg_fps=", snappedf(1000.0 * part.size() / sum_all, 0.1), " low1_fps=", snappedf(1000.0 * cut.size() / sum_cut, 0.1),
				" worst_ms=", snappedf(part.back(), 0.1), " mem_mb=", OS.get_static_memory_usage() / 1048576, " video_mb=", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576,
				" draws=", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		if fight:
			if el >= next_act:
				next_act = el + 1.0
				var foes: Array = a.foes.filter(a.alive)
				if not foes.is_empty():
					if not a.alive(a.target):
						var from: Vector3 = foes[0].global_position + Vector3(0, 0, -2.5)
						from.y = t.height_at(from.x, from.z)
						pl.body.global_position = from
						pl.body.reset_physics_interpolation()
						a.set_target(foes[0])
					a.start_attack()
					a.me["hp"] = a.me["max"]
					a.use_slot(int(el) % 4)
		elif int(el / 30.0) != spot:
			spot = int(el / 30.0)
			var p: Vector3 = t._post_clear(spots[spot % spots.size()], 0.6)
			p.y = t.height_at(p.x, p.z)
			pl.body.global_position = p
			pl.body.reset_physics_interpolation()
		if ms.size() % 120 == 0:
			prof["draws"] += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			prof["proc"] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
			prof["phys"] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			prof["n"] += 1
	var sorted := ms.duplicate()
	sorted.sort()
	var total := 0.0
	for v in ms:
		total += v
	var low: Array = sorted.slice(int(sorted.size() * 0.99))
	var low_sum := 0.0
	for v in low:
		low_sum += v
	var n := maxf(1.0, float(prof["n"]))
	print("[PERF] phase=", "fight" if fight else "town", " frames=", ms.size(), " avg_fps=", snappedf(1000.0 * ms.size() / total, 0.1),
		" low1_fps=", snappedf(1000.0 * low.size() / low_sum, 0.1), " worst_ms=", snappedf(sorted.back(), 0.1),
		" mem_mb=", OS.get_static_memory_usage() / 1048576, " video_mb=", int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) / 1048576,
		" draws=", int(prof["draws"] / n), " script_ms=", snappedf(prof["proc"] / n, 0.01), " physics_ms=", snappedf(prof["phys"] / n, 0.01))
	parts.sort_custom(func(x, y): return x[0] > y[0])
	for share in [[0, 0.01], [0.01, 0.10], [0.0, 1.0]]:
		var a0 := int(parts.size() * float(share[0]))
		var a1 := int(parts.size() * float(share[1]))
		var sum := [0.0, 0.0, 0.0, 0.0, 0.0]
		for i in range(a0, a1):
			for k in range(5):
				sum[k] += float(parts[i][k])
		var n2 := maxf(1.0, float(a1 - a0))
		print("[PARTS] slowest ", share, " total=", snappedf(sum[0] / n2, 0.1), " logic=", snappedf(sum[1] / n2, 0.1), " draw=", snappedf(sum[2] / n2, 0.1), " rest(physics, present)=", snappedf(sum[3] / n2, 0.1), " physics_ticks=", snappedf(sum[4] / n2, 0.01))
	for r in parts.slice(0, 6):
		print("[PARTS] worst ", r)
	slow.sort_custom(func(x, y): return x[0] > y[0])
	print("[SPIKE] frames over 40 ms: ", slow.size(), " of ", ms.size())
	print("[SPIKE] ms, at s, [nodes,objects,resources,pipe_mesh,pipe_surface,pipe_draw,pipe_spec] change, script_ms, physics_ms, render_cpu_ms, gpu_ms")
	for r in slow.slice(0, 40):
		print("[SPIKE] ", r)
	t.get_tree().quit()
