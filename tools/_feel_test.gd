extends RefCounted
## Heavy blows: first stand still and take them, then step out of each one. In town, then on floor 1.
## Run: JESTS_PLAY=1 CAP_T=300 sh tools/_cap.sh tools/_feel_test.gd feel
var t
var pl
var a

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func _stand(f) -> void:
	var p: Vector3 = f.global_position + Vector3(0, 0, -1.6)
	p.y = f.global_position.y
	pl.body.global_position = p
	pl.body.reset_physics_interpolation()

func _warnings(parent: Node) -> Array:
	return parent.get_children().filter(func(n): return n.get_script() == a.Telegraph)

func _round(label: String, parent: Node, heavies: Callable, dodged: Callable, dodge: bool, secs: float) -> void:
	var h0: int = heavies.call()
	var d0: int = dodged.call()
	var shot := false
	var t0 := Time.get_ticks_msec()
	var s0: int = a.feel.shakes
	var moved := {}
	while (Time.get_ticks_msec() - t0) / 1000.0 < secs:
		await t.get_tree().process_frame
		a.me["hp"] = a.me["max"] if float(a.me["hp"]) < float(a.me["max"]) * 0.4 else a.me["hp"]
		var w := _warnings(parent)
		if not w.is_empty():
			if not shot and dodge == false:
				shot = true
				await t.get_tree().create_timer(0.5).timeout
				await _shot("warn_" + label)
			if dodge and not moved.has(w[0].get_instance_id()):
				moved[w[0].get_instance_id()] = true
				var away: Vector3 = w[0].global_position + Vector3(4.2, 0, 0)
				away.y = pl.body.global_position.y
				pl.body.global_position = away
				pl.body.reset_physics_interpolation()
	print("[FEEL] ", label, " ", "stepping out" if dodge else "standing", ": warnings=", heavies.call() - h0, " dodged=", dodged.call() - d0, " shakes=", a.feel.shakes - s0)

func run(h):
	t = h.town
	await h.wait(25.0)
	pl = t.get_node("Player")
	a = pl.arena
	a.guide.step = 99
	a.me["h"]["level"] = 12
	var f = a.foes.filter(a.alive)[1]
	_stand(f)
	a.set_target(f)
	await _round("town", t, func(): return a.heavies, func(): return a.heavies_dodged, false, 14.0)
	# stepping back to the creature's side between warnings, then out again when one shows
	for i in 3:
		_stand(f)
		await _round("town", t, func(): return a.heavies, func(): return a.heavies_dodged, true, 6.0)
	# a critical hit on a creature pauses for a beat
	var p0: int = a.feel.pauses
	f.hurt(1.0, true)
	await h.wait(0.5)
	print("[FEEL] crit pause=", a.feel.pauses - p0, " time_scale after=", Engine.time_scale)
	a.feel.banner("THE BONE LORD HAS FALLEN", "Brought down by JestSayin96")
	await h.wait(0.6)
	await _shot("banner")
	a.below.go_down(1)
	var w := 0.0
	while not a.below.ready_below() and w < 30.0:
		await h.wait(0.5)
		w += 0.5
	var d = a.below.delve
	var m = d._foes()[0]
	_stand(m)
	await _round("floor1", d.dun, func(): return d.heavies, func(): return d.heavies_dodged, false, 14.0)
	for i in 3:
		if not d._foes().is_empty():
			_stand(d._foes()[0])
		await _round("floor1", d.dun, func(): return d.heavies, func(): return d.heavies_dodged, true, 6.0)
	t.get_tree().quit()
