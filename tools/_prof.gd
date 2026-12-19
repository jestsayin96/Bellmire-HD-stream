extends RefCounted
## Phase A profiler (capture harness): town level 12, 14 test heroes. Prints the census, then hides one
## group at a time and reports frame time, draw calls and render CPU/GPU for each.
var t: Node
var vps: Array = []

func _vps() -> void:
	vps = [t.get_viewport()]
	for v in t.get_tree().root.find_children("*", "SubViewport", true, false):
		vps.append(v)
	for v in vps:
		RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)

func meas(h, label: String, secs := 5.0) -> void:
	await h.wait(1.5)
	var tree: SceneTree = h.get_tree()
	var n := 0
	var dc := 0.0
	var prim := 0.0
	var pp := 0.0
	var ph := 0.0
	var rc := 0.0
	var rg := 0.0
	var worst := 0.0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < secs * 1e6:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
		n += 1
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		prim += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		pp += Performance.get_monitor(Performance.TIME_PROCESS)
		ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
		for v in vps:
			if is_instance_valid(v):
				rc += RenderingServer.viewport_get_measured_render_time_cpu(v.get_viewport_rid())
				rg += RenderingServer.viewport_get_measured_render_time_gpu(v.get_viewport_rid())
	var ms := (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("[PROF] %-22s ms=%.1f fps=%.0f worst=%.0f draws=%.0f prims=%.2fM proc=%.1f phys=%.1f rcpu=%.1f gpu=%.1f" % [
		label, ms, 1000.0 / ms, worst, dc / n, prim / n / 1e6, pp / n * 1000.0, ph / n * 1000.0, rc / n, rg / n])

func census() -> void:
	var by := {}
	var kinds := {}
	var st: Array = [t]
	while not st.is_empty():
		var nd: Node = st.pop_back()
		st.append_array(nd.get_children())
		kinds[nd.get_class()] = int(kinds.get(nd.get_class(), 0)) + 1
		if nd is GeometryInstance3D and (nd as GeometryInstance3D).is_visible_in_tree():
			var top: Node = nd
			while top.get_parent() != t and top.get_parent() != null:
				top = top.get_parent()
			var key := String(top.name).rstrip("0123456789@_")
			if top.scene_file_path != "":
				key = top.scene_file_path.get_file()
			elif top.get_script() != null:
				key = top.get_script().resource_path.get_file()
			var surf := 1
			if nd is MeshInstance3D and (nd as MeshInstance3D).mesh != null:
				surf = (nd as MeshInstance3D).mesh.get_surface_count()
			var e: Array = by.get(key, [0, 0])
			by[key] = [e[0] + 1, e[1] + surf]
	var keys := by.keys()
	keys.sort_custom(func(a, b): return by[a][1] > by[b][1])
	for k in keys.slice(0, 30):
		print("[CENSUS] ", k, " instances=", by[k][0], " surfaces=", by[k][1])
	print("[KINDS] ", kinds)

func hide_nodes(list: Array) -> Array:
	var out: Array = []
	for n in list:
		if is_instance_valid(n) and n.visible:
			n.visible = false
			out.append(n)
	return out

func back(list: Array) -> void:
	for n in list:
		if is_instance_valid(n):
			n.visible = true

func run(h):
	t = h.town
	await h.wait(18.0)
	var cls := ["knight", "mage", "ranger", "cleric", "rogue", "barbarian", "bard", "monk", "druid", "warlock", "paladin", "sage", "duelist", "warden"]
	for i in 14:
		t.chat_line("s%d" % i, "Soaker%d" % i, "!enlist " + cls[i])
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	await h.wait(40.0)
	var sp = t.get("spotlight")
	print("[PROF] window=", t.get_viewport().size, " spotlight=", sp != null, " scale3d=", t.get_viewport().scaling_3d_scale)
	_vps()
	for v in vps:
		print("[VP] ", v.get_path(), " size=", v.size)
	census()
	await meas(h, "baseline", 8.0)
	await h.shot("prof_base", 0.2)
	var x := hide_nodes(t.people)
	await meas(h, "no people")
	back(x)
	x = hide_nodes(t.animals)
	await meas(h, "no animals")
	back(x)
	x = hide_nodes(t.find_children("*", "Label3D", true, false))
	await meas(h, "no 3d labels")
	back(x)
	x = hide_nodes(t.find_children("*", "MultiMeshInstance3D", true, false))
	await meas(h, "no multimeshes")
	back(x)
	var lights: Array = t.find_children("*", "DirectionalLight3D", true, false)
	var sh: Array = []
	for l in lights:
		sh.append(l.shadow_enabled)
		l.shadow_enabled = false
	await meas(h, "no sun shadow")
	for i in lights.size():
		lights[i].shadow_enabled = sh[i]
	x = hide_nodes(t.find_children("*", "OmniLight3D", true, false))
	await meas(h, "no omni lights")
	back(x)
	x = hide_nodes(t.find_children("*", "MeshInstance3D", true, false).filter(func(m): return t.people.all(func(p): return not p.is_ancestor_of(m))))
	await meas(h, "no static meshes")
	back(x)
	x = hide_nodes(t.get_tree().root.find_children("*", "CanvasLayer", true, false))
	await meas(h, "no HUD layers")
	back(x)
	await h.solo()
	await h.look(Vector3(0, 0, 0), 120.0, 0.0, -35.0)
	await meas(h, "overview solo", 6.0)
	await h.shot("prof_over", 0.2)
	h.get_tree().quit()
