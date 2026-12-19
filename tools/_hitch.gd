extends RefCounted
## every frame over 50 ms in a busy level 12 town, with what had just happened; object counts per minute
var t: Node
var es: Node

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
	var mins := int(OS.get_environment("HITCH_MIN")) if OS.get_environment("HITCH_MIN") != "" else 6
	var tree: SceneTree = h.get_tree()
	var t0 := Time.get_ticks_msec()
	var last := Time.get_ticks_usec()
	var note := ""
	var note_at := 0
	var next_fire := 5.0
	var raid_at := 40.0
	var n := 0
	var minute := 0
	var nodes := 0
	var prev := {}
	while Time.get_ticks_msec() - t0 < mins * 60000:
		await tree.process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		var nn := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
		if ms > 50.0:
			var tt := ""
			for k2 in MeshMerge.stats:
				if String(k2).begins_with("T_"):
					tt += "%s=%.0f " % [String(k2).substr(2), (int(MeshMerge.stats[k2]) - int(prev.get(k2, 0))) / 1000.0]
			print("[T] ", tt, " phys=", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			print("[HITCH] t=%.0f ms=%.0f node_delta=%d weld_pending=%d %s" % [el, ms, nn - nodes, MeshMerge.pending(),
				note if Time.get_ticks_msec() - note_at < 1500 else ""])
		nodes = nn
		prev = MeshMerge.stats.duplicate()
		if el >= raid_at:
			raid_at += 110.0
			note = "raid"
			note_at = Time.get_ticks_msec()
			t.raids.raid("test")
		if el >= next_fire and not uids.is_empty():
			next_fire += 12.0
			n += 1
			var u := String(uids[n % uids.size()])
			var who := String(t.roster.get_hero(u).get("name", "Someone"))
			var k: String = keys[n % keys.size()]
			note = "after " + k
			note_at = Time.get_ticks_msec()
			es.handle_event("channel.channel_points_custom_reward_redemption.add", {"user_id": u, "user_name": who, "user_login": who.to_lower(),
				"id": "r%d" % n, "user_input": "red", "reward": {"id": "rid_" + k, "title": k}})
			es._chat_q.clear()
		if int(el / 60.0) > minute:
			minute = int(el / 60.0)
			print("[MEM] min=%d mem=%.0f objects=%d resources=%d nodes=%d orphans=%d vram=%.0f people=%d" % [minute,
				Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.OBJECT_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), nn, Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, t.people.size()])
	h.get_tree().quit()
