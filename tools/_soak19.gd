extends RefCounted
## One-hour soak (19 Dec) in the capture harness: town level 12, full cast with pets, weather turning,
## a reward or Power-up every 45 s. One [SOAK] line a minute. SOAK_MIN changes the length.
var t: Node
var es: Node
var _a := {}
var stuck := {}
var jit := {}
var frames := PackedFloat32Array()     # every frame's length in ms
var _last_us := 0

func _frame() -> void:
	var now := Time.get_ticks_usec()
	if _last_us > 0:
		frames.append((now - _last_us) / 1000.0)
	_last_us = now

func sample() -> void:
	var now := Time.get_ticks_msec()
	for o in t.people:
		if not is_instance_valid(o):
			continue
		var k: int = o.get_instance_id()
		if not o.visible or o.inside:
			_a.erase(k)
			continue
		var p: Vector3 = o.global_position
		var s: Dictionary = _a.get(k, {})
		if s.is_empty():
			_a[k] = {"p": p, "dir": Vector2.ZERO, "flips": [], "at": p, "since": now, "trail": []}
			continue
		var mv := Vector2(p.x - s["p"].x, p.z - s["p"].z)
		s["trail"].append(Vector2(snappedf(p.x, 0.01), snappedf(p.z, 0.01)))
		if s["trail"].size() > 8:
			s["trail"].pop_front()
		if mv.length() > 0.06 and mv.length() < 6.0:
			var d := mv.normalized()
			if s["dir"] != Vector2.ZERO and d.dot(s["dir"]) < -0.5:
				s["flips"].append(now)
			s["dir"] = d
		while not s["flips"].is_empty() and now - s["flips"][0] > 2000:
			s["flips"].pop_front()
		if s["flips"].size() > 6:
			if not jit.has(o.person_name) and jit.size() < 12:
				print("[JIT] ", o.person_name, " ", o.role, " at ", p.snapped(Vector3.ONE * 0.1), " route=", o._route.size(), " stay=", o.stay, " sat=", o._sat, " fest=", t.get("_fest_left"), " raid=", t.raids.raiders.size() if t.raids else 0, " trail=", s["trail"])
			jit[o.person_name] = true
		if o._route.is_empty() or o.stay or Vector2(p.x - s["at"].x, p.z - s["at"].z).length() > 1.0:
			s["at"] = p
			s["since"] = now
		elif now - int(s["since"]) > 10000:
			stuck[o.person_name] = true
		s["p"] = p

func run(h):
	t = h.town
	var mins := int(OS.get_environment("SOAK_MIN")) if OS.get_environment("SOAK_MIN") != "" else 60
	await h.wait(18.0)
	for i in 14:
		t.chat_line("s%d" % i, "Soaker%d" % i, "!enlist " + ["knight", "mage", "ranger", "cleric", "rogue", "barbarian", "bard", "monk", "druid", "warlock", "paladin", "sage", "duelist", "warden"][i])
	await h.wait(3.0)
	var kinds: Array = load("res://scripts/familiars.gd").KINDS.keys()
	var uids: Array = t.heroes.keys()
	for i in uids.size():
		var hero: Dictionary = t.roster.get_hero(String(uids[i]))
		if not hero.is_empty():
			hero["familiar"] = {"kind": kinds[i % kinds.size()], "name": "Pet%d" % i}
			hero["gold"] = 500
	t.economy.renown = 2000
	t.economy.town_level = 12
	t.show_level(12, true)
	es = load("res://scripts/twitch_eventsub.gd").new()
	es.offline = true
	t.add_child(es)
	es.setup(t)
	for k in es.REWARDS:
		es.reward_ids[k] = "rid_" + k
	var keys: Array = es.REWARDS.keys()
	var powers: Array = t.supporters.POWERUPS.keys()
	print("[SOAK] start heroes=", t.heroes.size(), " people=", t.people.size(), " minutes=", mins)
	var tree: SceneTree = h.get_tree()
	tree.process_frame.connect(_frame)
	print("[SOAK] mem_start=%.0f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	var t0 := Time.get_ticks_msec()
	var last_min := 0
	var next_fire := 30.0
	var next_wx := 5.0
	var n := 0
	var fps: Array = []
	var next_fps := 0.0
	while true:
		await h.wait(0.25)
		sample()
		if t.economy.town_level != 12:
			print("[SOAK] LEVEL DROPPED to ", t.economy.town_level)
			t.economy.renown = 4000
			t.economy.town_level = 12
			t.show_level(12, true)
		var el := (Time.get_ticks_msec() - t0) / 1000.0
		if el >= next_fps:
			next_fps += 1.0
			fps.append(Engine.get_frames_per_second())
		if el >= next_wx:
			next_wx += 240.0
			t._weather_state(["rain", "clear", "snow", "fog"][int(el / 240.0) % 4], 0.8)
		if el >= next_fire and not uids.is_empty():
			next_fire += float(OS.get_environment("SOAK_EVERY")) if OS.get_environment("SOAK_EVERY") != "" else 45.0
			n += 1
			var u := String(uids[n % uids.size()])
			var who := String(t.roster.get_hero(u).get("name", "Someone"))
			var base := {"user_id": u, "user_name": who, "user_login": who.to_lower()}
			if n % 3 == 0:
				var title: String = powers[(n / 3) % powers.size()]
				base.merge({"user_input": "rain", "custom_power_up": {"title": title, "bits": t.supporters.POWERUPS[title][1]}})
				es.handle_event("channel.custom_power_up_redemption.add", base)
			else:
				var k: String = keys[(n + n / 3) % keys.size()]
				base.merge({"id": "r%d" % n, "user_input": "red", "reward": {"id": "rid_" + k, "title": k}})
				es.handle_event("channel.channel_points_custom_reward_redemption.add", base)
			es._chat_q.clear()
		if int(el / 60.0) > last_min:
			last_min = int(el / 60.0)
			var sum := 0.0
			var low := 1e9
			for x in fps:
				sum += x
				low = minf(low, x)
			print("[SOAK] lvl=12 min=%d fps_avg=%.0f fps_min=%.0f mem_mb=%.0f nodes=%d people=%d fired=%d stuck=%d jitter=%d weather_done" % [
				last_min, sum / maxf(1.0, fps.size()), low, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT), t.people.size(), n, stuck.size(), jit.size()])
			fps.clear()
			if last_min % 15 == 0:
				await h.shot("soak_%02d" % last_min, 0.2)
			if last_min >= mins:
				break
	var all := Array(frames)
	all.sort()
	var sum_ms := 0.0
	var over := 0
	var over100 := 0
	for x in all:
		sum_ms += x
		if x > 50.0:
			over += 1
		if x > 100.0:
			over100 += 1
	print("[SOAK] frames=%d avg_fps=%.1f low1pct_fps=%.1f over50ms=%d over100ms=%d worst_ms=%.0f mem_end=%.0f" % [all.size(), 1000.0 * all.size() / sum_ms,
		1000.0 / all[int(all.size() * 0.99)], over, over100, all[all.size() - 1], Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0])
	print("[SOAK] done stuck=", stuck.keys(), " jitter=", jit.keys())
	h.get_tree().quit()
