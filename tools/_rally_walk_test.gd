extends SceneTree
## Reproduces Mr E's 15 Dec bug: the hub says "walks to the arena", the hero never moves.
## A viewer with a roster hero but NO body in the world presses Join through the real HubActions.decide path.
var _t: Node3D
var _f := 0
var _stage := 0
var _hub
var _t0 := 0.0

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _process(_d: float) -> bool:
	_f += 1
	var nav = _t.get("nav")
	if _stage == 0:
		if _f < 60 or nav == null or not nav.ready_ok or not nav.synced():
			return false
		_t.chat_line("1001", "Viewer1001", "!enlist knight")
		_stage = 1
		_f = 0
		return false
	if _stage == 1 and _f == 30:
		var hs: Dictionary = _t.get("heroes")
		print("T enlisted, body in world: ", hs.has("1001"))
		if hs.has("1001"):                       # take the body away: a hero that exists only in the roster
			var b = hs["1001"]
			(_t.get("people") as Array).erase(b)
			hs.erase("1001")
			b.queue_free()
		print("T body removed, heroes=", hs.size())
		_hub = load("res://scripts/hub_actions.gd").new()
		_hub.set("town", _t)
		_t.get("rally").call("_begin_rally")
		var v: Dictionary = _hub.call("decide", {"twitch_id": "1001", "viewer_login": "viewer1001", "kind": "rally_join", "args": {}})
		print("T decide -> ", v)
		_stage = 2
		Engine.time_scale = 4.0
		_f = 0
		return false
	if _stage == 2:
		var hs2: Dictionary = _t.get("heroes")
		if hs2.has("1001"):
			var b2 = hs2["1001"]
			var a: Dictionary = _t.get("rally").call("_arena_info")
			var ac: Vector3 = a["pos"]
			var d := Vector2(b2.global_position.x - ac.x, b2.global_position.z - ac.z).length()
			if _f % 120 == 0:
				print("T frame ", _f, " errand=", b2.errand, " dist_to_arena=", "%.0f" % d)
			if d < float(a["r"]) - 1.0:
				print("T RESULT: hero reached the arena sand after ", _f, " frames")
				quit()
		elif _f % 120 == 0:
			print("T no hero body yet")
		if _f > 6000:
			print("T RESULT: hero did NOT reach the arena")
			quit()
	return false
