extends RefCounted
## The dungeon as one person, played through the player's own controls: walk (player.move), Tab-style target,
## the hotbar, E on chests and stairs, then climb out. Floors: BELOW_FLOORS (default 3).
## Run: JESTS_PLAY=1 JESTS_PLAY_DUNGEON=1 CAP_T=500 sh tools/_cap.sh tools/_play_below_test.gd below

var pl
var a
var t

func _steer(goal: Vector3) -> void:
	var d = a.below.delve
	var me: Vector3 = pl.body.global_position
	var path: Array = d._bfs_on(d._snap_cell(d._cell_of(me)), d._snap_cell(d._cell_of(goal)), d._blocked_cells())
	if path.is_empty():
		path = d._bfs_on(d._snap_cell(d._cell_of(me)), d._snap_cell(d._cell_of(goal)), {})
	var next := goal
	for p: Vector3 in path:
		if Vector2(p.x - me.x, p.z - me.z).length() > 1.0:
			next = p
			break
	pl.yaw = atan2(-(next.x - me.x), -(next.z - me.z))
	pl.test_move = Vector2(0, 1)

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func run(h):
	t = h.town
	await h.wait(25.0)
	pl = t.get_node("Player")
	a = pl.arena
	var floors := int(OS.get_environment("BELOW_FLOORS")) if OS.get_environment("BELOW_FLOORS") != "" else 3
	var top_at: Vector3 = pl.body.global_position
	var mouth: Vector3 = t._scar_info["mouth"]
	pl.body.global_position = mouth
	await h.wait(0.3)
	print("[BELOW] at the mouth, E offers: ", a.services.near())
	var start := int(OS.get_environment("BELOW_START")) if OS.get_environment("BELOW_START") != "" else 1
	if start > 1:
		a.below.go_down(start)
		floors = start + floors - 1
	else:
		a.services.interact()
	var waited := 0.0
	while not a.below.ready_below() and waited < 30.0:
		await h.wait(0.5)
		waited += 0.5
	print("[BELOW] floor built in s=", waited, " ready=", a.below.ready_below())
	if not a.below.ready_below():
		t.get_tree().quit()
		return
	var shot := {}
	var ms: Array = []
	var last := Time.get_ticks_usec()
	var tick := 0.0
	var t0 := Time.get_ticks_msec()
	var floor_t := Time.get_ticks_msec()
	var floor_no: int = a.below.delve.floor_no
	var low := 1.0
	var mark := Vector3.ZERO
	var mark_at := Time.get_ticks_msec()
	var walking := false
	var settle := 0
	var ms_in: Array = []      # frames more than 3 s after a floor was built
	var warps := 0
	var chests := 0
	var slot := 0
	while a.below.active() and Time.get_ticks_msec() - t0 < 330000:
		await t.get_tree().process_frame
		var now := Time.get_ticks_usec()
		if a.below.ready_below():
			ms.append((now - last) / 1000.0)
			if Time.get_ticks_msec() - floor_t > 3000:
				ms_in.append((now - last) / 1000.0)
		tick -= (now - last) / 1000000.0
		last = now
		if tick > 0.0 or not a.below.ready_below():
			continue
		tick = 0.15
		var d = a.below.delve
		if d.floor_no != floor_no:
			floor_no = d.floor_no
			floor_t = Time.get_ticks_msec()
		var frac: float = float(a.me["hp"]) / float(a.me["max"])
		low = minf(low, frac)
		if not shot.has(floor_no) and Time.get_ticks_msec() - floor_t > 6000:
			shot[floor_no] = true
			await _shot("floor%d" % floor_no)
			print("[BELOW] goal line: ", a.below.goal_text().replace("\n", " | "))
		if pl.frozen or pl.body.fallen:
			pl.test_move = Vector2.ZERO
			continue
		if frac < 0.5 and OS.get_environment("BELOW_NOHEAL") == "":
			a.use_slot(4)       # second wind
			a.use_slot(6)       # potion
		var foes: Array = a.foes.filter(a.alive)
		var goal := Vector3.ZERO
		var what := ""
		var chest_list: Array = d._unsearched()
		var near_foes := foes.filter(func(f): return f.has_meta("awake"))
		if not foes.is_empty():
			var pick: Array = near_foes if not near_foes.is_empty() else foes
			pick.sort_custom(func(x, y): return x.global_position.distance_squared_to(pl.body.global_position) < y.global_position.distance_squared_to(pl.body.global_position))
			var f = pick[0]
			goal = f.global_position
			what = "foe"
			var gap := Vector2(goal.x - pl.body.global_position.x, goal.z - pl.body.global_position.z).length()
			var reach: float = 9.0 if a.ranged() else 2.0 + f._height() * 0.2
			if gap <= reach and d._clear_line(pl.body.global_position, goal):
				pl.test_move = Vector2.ZERO
				pl.body.rotation.y = atan2(goal.x - pl.body.global_position.x, goal.z - pl.body.global_position.z)
				a.set_target(f)
				a.start_attack()
				slot = (slot + 1) % 4
				a.use_slot(slot)
				walking = false
				continue
		elif not chest_list.is_empty():
			goal = chest_list[0]["node"].global_position
			what = "chest"
		else:
			goal = d.dun.info["exit"] + d.dun.global_position
			what = "stairs"
		var n: Array = a.below.near()
		if not n.is_empty() and ((what == "chest" and n[0] == "chest") or (what == "stairs" and n[0] == "stairs")):
			pl.test_move = Vector2.ZERO
			if n[0] == "chest":
				chests += 1
				a.services.interact()
			else:
				print("[BELOW] floor ", floor_no, " done in s=", int((Time.get_ticks_msec() - floor_t) / 1000.0), " hp now=", snappedf(frac, 0.01), " lowest=", snappedf(low, 0.01), " kills=", d._kills, " gold=", d._gold, " chests=", chests, " warps=", warps)
				low = 1.0
				if floor_no >= floors:
					break
				a.services.interact()
			walking = false
			continue
		_steer(goal)
		# stuck: walking for 4 s and not 1.5 m from where it was. Note where, and carry the body on
		if not walking or pl.body.global_position.distance_to(mark) > 1.5:
			mark = pl.body.global_position
			mark_at = Time.get_ticks_msec()
		walking = true
		if Time.get_ticks_msec() - mark_at > 4000:
			warps += 1
			print("[BELOW] STUCK floor ", floor_no, " going to ", what, " at ", pl.body.global_position - d.dun.global_position, " to ", goal - d.dun.global_position)
			var to: Vector3 = d._cell_world(d._snap_cell(d._cell_of(goal)))
			to.y = d.dun.global_position.y
			pl._warp(to, pl.body.rotation.y)
			walking = false
	pl.test_move = Vector2.ZERO
	print("[BELOW] loop over: active=", a.below.active(), " floor=", floor_no, " end=", a.below.last_end, " s=", int((Time.get_ticks_msec() - t0) / 1000.0))
	if a.below.active() and a.below.ready_below():
		var d = a.below.delve
		pl._warp(d.dun.info["entry"] + d.dun.global_position, 0.0)
		await h.wait(0.5)
		print("[BELOW] at the entry, E offers: ", a.services.near().slice(0, 1))
		a.services.interact()
	await h.wait(6.0)
	var back: Vector3 = pl.body.global_position
	print("[BELOW] after: end=", a.below.last_end, " active=", a.below.active(), " back above=", back.y > -100.0, " body visible=", pl.body.visible,
		" frozen=", pl.frozen, " foes above=", a.foes.size(), " hero alive=", t.roster.get_hero(pl.uid).get("alive"), " hp=", int(a.me["hp"]))
	await _shot("back")
	ms.sort()
	if not ms.is_empty():
		var sum := 0.0
		for v in ms:
			sum += v
		var cut: Array = ms.slice(int(ms.size() * 0.99))
		var cs := 0.0
		for v in cut:
			cs += v
		print("[BELOW] fps avg=", snappedf(1000.0 * ms.size() / sum, 0.1), " low1=", snappedf(1000.0 * cut.size() / cs, 0.1), " worst_ms=", snappedf(ms.back(), 0.1), " frames=", ms.size())
	ms_in.sort()
	if not ms_in.is_empty():
		var sum2 := 0.0
		for v in ms_in:
			sum2 += v
		var cut2: Array = ms_in.slice(int(ms_in.size() * 0.99))
		var cs2 := 0.0
		for v in cut2:
			cs2 += v
		print("[BELOW] fps on built floors avg=", snappedf(1000.0 * ms_in.size() / sum2, 0.1), " low1=", snappedf(1000.0 * cut2.size() / cs2, 0.1), " worst_ms=", snappedf(ms_in.back(), 0.1))
	t.get_tree().quit()
