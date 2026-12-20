extends RefCounted
## short run (HITCH_MIN, up to 8): every frame over 50 ms with what was happening; counts at the start and each 2 min
var t: Node
var es: Node
const PIPE := [Performance.PIPELINE_COMPILATIONS_CANVAS, Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW]

func counts(tag: String) -> void:
	print("[COUNT] %s nodes=%d objects=%d resources=%d orphans=%d mem=%.0f tex=%.0f buf=%.0f people=%d" % [tag,
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0, t.people.size()])

func pipes() -> int:
	var n := 0
	for p in PIPE:
		n += int(Performance.get_monitor(p))
	return n

func run(h):
	t = h.town
	await h.wait(18.0)
	var cls := ["knight", "mage", "ranger", "cleric", "rogue", "barbarian", "bard", "monk", "druid", "warlock", "paladin", "sage", "duelist", "warden"]
	for i in 14:
		t.chat_line("s%d" % i, "Soaker%d" % i, "!enlist " + cls[i])
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	es = load("res://scripts/twitch_eventsub.gd").new()
	es.offline = true
	t.add_child(es)
	es.setup(t)
	for k in es.REWARDS:
		es.reward_ids[k] = "rid_" + k
	var keys: Array = es.REWARDS.keys()
	var uids: Array = t.heroes.keys()
	await h.wait(30.0)
	counts("start")
	var mins := float(OS.get_environment("HITCH_MIN")) if OS.get_environment("HITCH_MIN") != "" else 6.0
	var tree: SceneTree = h.get_tree()
	var vp: RID = t.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var frames := PackedFloat32Array()
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var prev: Dictionary = MeshMerge.stats.duplicate()
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var res := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var pc := pipes()
	var note := ""
	var note_at := 0
	var next_fire := 3.0
	var raid_at := 45.0
	var wx_at := 20.0
	var count_at := 120.0
	var delve_at := 100.0
	var n := 0
	var said := (t.get("feed") as Array).size()
	while Time.get_ticks_msec() - t0 < mins * 60000.0:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		frames.append(ms)
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		var nn := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		var rn := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
		var pn := pipes()
		if ms > 50.0:
			var parts: Array = []
			for k in MeshMerge.stats:
				if String(k).begins_with("T_"):
					var d := (int(MeshMerge.stats[k]) - int(prev.get(k, 0))) / 1000.0
					if d > 4.0:
						parts.append([d, String(k).substr(2)])
			parts.sort_custom(func(a, b): return a[0] > b[0])
			var top := ""
			for p in parts.slice(0, 5):
				top += "%s=%.0f " % [p[1], p[0]]
			var feed: Array = t.get("feed")
			print("[TIMES] t=%.1f ms=%.0f process=%.0f physics=%.0f rcpu=%.0f rgpu=%.0f setup=%.0f" % [el, ms,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), RenderingServer.get_frame_setup_time_cpu()])
			print("[HITCH] t=%.1f ms=%.0f pipelines=%d nodes=%+d res=%+d raid=%d delve=%s phys=%.0f %s| %s | %s" % [el, ms, pn - pc, nn - nodes, rn - res,
				t.raids.raiders.size(), "-" if t.delve == null or not is_instance_valid(t.delve) else String(t.delve.state), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
				top, note if Time.get_ticks_msec() - note_at < 1500 else "", String(feed.back()).left(60) if not feed.is_empty() else ""])
		prev = MeshMerge.stats.duplicate()
		nodes = nn
		res = rn
		pc = pn
		if el >= next_fire and not uids.is_empty():
			next_fire += 9.0
			n += 1
			var u := String(uids[n % uids.size()])
			var who := String(t.roster.get_hero(u).get("name", "Someone"))
			var k: String = keys[n % keys.size()]
			note = "reward " + k
			note_at = Time.get_ticks_msec()
			es.handle_event("channel.channel_points_custom_reward_redemption.add", {"user_id": u, "user_name": who, "user_login": who.to_lower(),
				"id": "r%d" % n, "user_input": "red", "reward": {"id": "rid_" + k, "title": k}})
			es._chat_q.clear()
		if el >= raid_at:
			raid_at += 150.0
			note = "raid call"
			note_at = Time.get_ticks_msec()
			t.raids.raid("test")
		if el >= wx_at:
			wx_at += 60.0
			note = "weather"
			note_at = Time.get_ticks_msec()
			t.daylight.set_weather(["rain", "clear", "snow", "clear"][int(el / 60.0) % 4])
		if el >= delve_at:
			delve_at += 180.0
			note = "delve muster"
			note_at = Time.get_ticks_msec()
			for i in 5:
				t.chat_line("s%d" % i, "Soaker%d" % i, "!delve")
		if el >= count_at:
			count_at += 120.0
			counts("min%d" % int(el / 60.0))
	var all := Array(frames)
	all.sort()
	var sum := 0.0
	for x in all:
		sum += x
	print("[SUM] mins=%.1f frames=%d avg_fps=%.1f low1=%.1f low01=%.1f over50=%d over100=%d worst=%.0f" % [mins, all.size(), 1000.0 * all.size() / sum,
		1000.0 / all[int(all.size() * 0.99)], 1000.0 / all[int(all.size() * 0.999)], all.filter(func(x): return x > 50.0).size(), all.filter(func(x): return x > 100.0).size(), all[all.size() - 1]])
	counts("end")
	h.get_tree().quit()
