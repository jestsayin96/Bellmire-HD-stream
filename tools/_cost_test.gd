extends RefCounted
## What each script costs a frame in play mode: its nodes' _process and _physics_process are switched off for a
## few seconds, then on again, and the two are compared. Also animation players.
## Run: JESTS_PLAY=1 CAP_T=400 sh tools/_cap.sh tools/_cost_test.gd cost
const SECS := 5.0

var mark := [0, 0]

func _sample(t: Node, secs: float) -> Array:      # [frame ms, logic ms, rest ms]
	var last := Time.get_ticks_usec()
	var start := Time.get_ticks_msec()
	var sum := [0.0, 0.0, 0.0, 0.0]
	var n := 0
	while (Time.get_ticks_msec() - start) / 1000.0 < secs:
		await t.get_tree().process_frame
		var now := Time.get_ticks_usec()
		if mark[0] > last and mark[1] >= mark[0]:
			sum[0] += (now - last) / 1000.0
			sum[1] += (mark[0] - last) / 1000.0
			sum[2] += (now - mark[1]) / 1000.0
			sum[3] += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			n += 1
		last = now
	return sum.map(func(v): return v / maxf(1.0, n))

func run(h):
	var t = h.town
	await h.wait(35.0)
	var pre := func() -> void: mark[0] = Time.get_ticks_usec()
	var post := func() -> void: mark[1] = Time.get_ticks_usec()
	RenderingServer.frame_pre_draw.connect(pre)
	RenderingServer.frame_post_draw.connect(post)
	var groups := {}
	var stack: Array = [t.get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var key := ""
		var s: Script = n.get_script()
		if s != null and (n.is_processing() or n.is_physics_processing()):
			key = s.resource_path.get_file()
			if key == "":
				key = "inner:" + str(s.get_instance_base_type())
		elif n is AnimationPlayer and n.is_playing():
			key = "[AnimationPlayer]"
		elif n is GPUParticles3D and n.emitting:
			key = "[GPUParticles3D]"
		if key != "":
			if not groups.has(key):
				groups[key] = []
			groups[key].append(n)
	var names := groups.keys()
	names.sort_custom(func(a, b): return groups[a].size() > groups[b].size())
	print("[COST] groups ", names.map(func(k): return "%s x%d" % [k, groups[k].size()]))
	var only := OS.get_environment("COST_ONLY")
	if only != "":
		names = Array(only.split(","))
		var every: Array = []
		for k in groups:
			if not str(k).begins_with("["):
				every.append_array(groups[k])
		groups["all scripts"] = every
	for k in names:
		var was: Array = []
		var on1: Array = await _sample(t, SECS)
		for n in groups[k]:
			if not is_instance_valid(n):
				continue
			if k == "[AnimationPlayer]":
				was.append([n, n.active])
				n.active = false
			elif k == "[GPUParticles3D]":
				was.append([n, n.visible])
				n.visible = false
			else:
				was.append([n, n.is_processing(), n.is_physics_processing()])
				n.set_process(false)
				n.set_physics_process(false)
		var off: Array = await _sample(t, SECS)
		for w in was:
			if not is_instance_valid(w[0]):
				continue
			if k == "[AnimationPlayer]":
				w[0].active = w[1]
			elif k == "[GPUParticles3D]":
				w[0].visible = w[1]
			else:
				w[0].set_process(w[1])
				w[0].set_physics_process(w[2])
		var on2: Array = await _sample(t, SECS)
		print("[COST] %s x%d saves frame=%.2f logic=%.2f rest=%.2f ms, physics_step=%.2f (on %.2f) ms (with it on: frame %.2f)" % [k, groups[k].size(),
			(on1[0] + on2[0]) / 2.0 - off[0], (on1[1] + on2[1]) / 2.0 - off[1], (on1[2] + on2[2]) / 2.0 - off[2], (on1[3] + on2[3]) / 2.0 - off[3], (on1[3] + on2[3]) / 2.0, (on1[0] + on2[0]) / 2.0])
	RenderingServer.frame_pre_draw.disconnect(pre)
	RenderingServer.frame_post_draw.disconnect(post)
	t.get_tree().quit()
