extends Node
## B2: the two orders. The WITCHES' COVEN (a hedge-hut with a cauldron, open to anyone) and the ASSASSINS' GUILD (a dark door
## beside the Shadow Hall, closed to the virtuous). A hero joins one, takes jobs, and climbs its ranks.
## A job is WORKED, not rolled: the hero walks to the building and is seen working there for JOB_WORK_S; gold and rank
## progress are paid only when that work finished with the hero still at the door (nothing credited unseen).
## Stored on the hero: hero["order"] = "witches"|"assassins", hero["order_jobs"] = completed jobs.

const ORDERS := {
	"witches": {
		"name": "Witches' Coven", "short": "coven", "place": "the Coven's hut",
		"ranks": [[0, "Initiate"], [3, "Hedge Witch"], [8, "Coven Sister"], [15, "Night Weaver"], [30, "Archwitch"]],
		"pay_mult": [1.0, 1.2, 1.4, 1.7, 2.2],
		"jobs": ["gathers moonroot at the edge of the wood", "stirs the coven's cauldron through the night", "reads the omens in smoke and ash",
				 "grinds bone-meal for the apothecary", "ties a ward over the well"],
		"line": "%s works for the Witches' Coven: %s. The coven pays %dg.",
		"morality": 1,
	},
	"assassins": {
		"name": "Assassins' Guild", "short": "blades", "place": "the Guild's dark door",
		"ranks": [[0, "Cutpurse"], [3, "Shade"], [8, "Knife"], [15, "Whisper"], [30, "Nightblade"]],
		"pay_mult": [1.0, 1.25, 1.5, 1.8, 2.4],
		"jobs": ["shadows a mark through the market", "lifts a sealed letter from a merchant's belt", "watches a door for three hours without moving",
				 "walks a stolen ledger across the river", "settles an old debt, quietly"],
		"line": "%s takes a contract for the Assassins' Guild: %s. It pays %dg.",
		"morality": -3,
	},
}
const JOB_COOLDOWN := 240.0
const JOB_WORK_S := 18.0
const PAY_MIN := 24
const PAY_MAX := 46
var town: Node
var _cd := {}          # uid -> msec of the last job
var _busy := {}        # uid -> true while a job is being worked
var door := {}         # order key -> Vector3 (where the hero stands to work)
var jobs_paid := 0
var jobs_unpaid := 0   # (tests) work that was cut short and therefore paid nothing

func setup(t: Node) -> void:
	town = t

func _hero(uid: String) -> Dictionary:
	return town.roster.get_hero(uid) if town != null and town.roster != null else {}

func rank_index(order: String, jobs: int) -> int:
	var r: Array = ORDERS[order]["ranks"]
	var idx := 0
	for i in r.size():
		if jobs >= int(r[i][0]):
			idx = i
	return idx

func rank_name(order: String, jobs: int) -> String:
	return String(ORDERS[order]["ranks"][rank_index(order, jobs)][1])

func next_rank_line(order: String, jobs: int) -> String:
	var r: Array = ORDERS[order]["ranks"]
	var i := rank_index(order, jobs)
	if i >= r.size() - 1:
		return "the highest rank"
	return "%d more job%s to %s" % [int(r[i + 1][0]) - jobs, "" if int(r[i + 1][0]) - jobs == 1 else "s", String(r[i + 1][1])]

func members(order: String) -> int:
	var n := 0
	for uid in town.heroes.keys():
		if String(_hero(String(uid)).get("order", "")) == order:
			n += 1
	return n

## the one door chat and the hub both use: !coven / !blades [join|job|rank|leave]
func command(uid: String, order: String, sub: String) -> String:
	var h := _hero(uid)
	if h.is_empty() or not ORDERS.has(order):
		return ""
	var o: Dictionary = ORDERS[order]
	var mine := String(h.get("order", ""))
	var jobs := int(h.get("order_jobs", 0))
	match sub.to_lower().strip_edges():
		"", "rank", "status":
			if mine != order:
				return "%s is not in the %s. !%s join to ask at the door. %d member%s now." % [h["name"], o["name"], o["short"], members(order), "" if members(order) == 1 else "s"]
			return "%s is %s of the %s with %d job%s done - %s. !%s job takes the next." % [h["name"], rank_name(order, jobs), o["name"], jobs, "" if jobs == 1 else "s", next_rank_line(order, jobs), o["short"]]
		"join":
			if mine == order:
				return "%s already belongs to the %s." % [h["name"], o["name"]]
			if mine != "":
				return "%s belongs to the %s. !%s leave first - the orders do not share." % [h["name"], ORDERS[mine]["name"], ORDERS[mine]["short"]]
			if order == "assassins" and town.morality != null and town.morality.score(uid) >= 20:
				return "The Assassins' Guild turns %s away at the door: too well thought of. Come back with a darker name." % h["name"]
			h["order"] = order
			h["order_jobs"] = 0
			town.roster.save_all()
			town.chronicle_line("%s is taken into the %s." % [h["name"], o["name"]], "town", [String(h["name"])])
			return "%s joins the %s as %s. !%s job to earn your place." % [h["name"], o["name"], rank_name(order, 0), o["short"]]
		"leave":
			if mine != order:
				return "%s is not in the %s." % [h["name"], o["name"]]
			h.erase("order")
			h.erase("order_jobs")
			town.roster.save_all()
			return "%s leaves the %s." % [h["name"], o["name"]]
		"job":
			return _start_job(uid, h, order)
	return "!%s join, !%s job, !%s rank or !%s leave." % [o["short"], o["short"], o["short"], o["short"]]

func _start_job(uid: String, h: Dictionary, order: String) -> String:
	var o: Dictionary = ORDERS[order]
	if String(h.get("order", "")) != order:
		return "%s is not in the %s. !%s join first." % [h["name"], o["name"], o["short"]]
	if _busy.has(uid):
		return "%s is already at work for the %s." % [h["name"], o["name"]]
	if not town.has_method("_hero_on_surface") or not town._hero_on_surface(uid):
		return "%s is %s. Jobs are worked in Bellmire." % [h["name"], String(town.chat.away.get(uid, "away"))]
	var now := float(Time.get_ticks_msec()) / 1000.0
	if _cd.has(uid) and now - float(_cd[uid]) < JOB_COOLDOWN:
		return "The %s has nothing for %s yet - try again in %d s." % [o["name"], h["name"], int(JOB_COOLDOWN - (now - float(_cd[uid])))]
	if not door.has(order) or not town.heroes.has(uid):
		return "The %s keeps no door open just now." % o["name"]
	_cd[uid] = now
	var job_text := String(o["jobs"][randi() % (o["jobs"] as Array).size()])
	_busy[uid] = {"order": order, "job": job_text, "worked": 0.0, "t": 0.0}
	town.chat.away[uid] = "at work for the " + String(o["short"])      # the hunt and errand systems leave an away hero alone
	if town.heroes.has(uid):
		(town.heroes[uid] as HeroBody).go(door[order], "order", func() -> void: pass)      # drops whatever route they were on (a hunt) and heads for the door
	_work_loop(uid)
	return "%s heads to %s to work: %s." % [h["name"], o["place"], job_text]

## every 1.5 s: if the hero is not at the door, send them back to it; if they are, they work (and only that time counts).
## Paid when JOB_WORK_S of seen work is done; given up, unpaid, after 150 s.
func _work_loop(uid: String) -> void:
	if not _busy.has(uid):
		return
	var st: Dictionary = _busy[uid]
	var order := String(st["order"])
	if not town.heroes.has(uid) or not is_instance_valid(town.heroes[uid]):
		_busy.erase(uid)
		town.chat.away.erase(uid)
		return
	var b: HeroBody = town.heroes[uid]
	var dst: Vector3 = door[order]
	st["t"] = float(st["t"]) + 1.5
	var near := Vector2(b.global_position.x - dst.x, b.global_position.z - dst.z).length() < 3.5 and b.visible
	if near:
		st["worked"] = float(st["worked"]) + 1.5
		b.stay = true
		var cur := String(b._anim.current_animation) if b._anim != null else ""
		if not cur.contains("Interact") and not cur.contains("Use_Item"):
			Rig.play(b._anim, "Interact")
	elif b._route.is_empty():
		b.go(dst, "order", func() -> void: pass)
	if float(st["worked"]) >= JOB_WORK_S:
		_finish_job(uid, order, String(st["job"]))
	elif float(st["t"]) > 150.0:
		_busy.erase(uid)
		town.chat.away.erase(uid)
		jobs_unpaid += 1
		print("[ORDERS] job given up unpaid for ", uid, " (worked ", snappedf(float(st["worked"]), 0.1), " s)")
		b.stay = false
	else:
		get_tree().create_timer(1.5).timeout.connect(func() -> void: _work_loop(uid))

func _finish_job(uid: String, order: String, job_text: String) -> void:
	_busy.erase(uid)
	town.chat.away.erase(uid)
	var h := _hero(uid)
	if h.is_empty() or not town.heroes.has(uid):
		return
	var b: HeroBody = town.heroes[uid]
	var o: Dictionary = ORDERS[order]
	var dst: Vector3 = door[order]
	# paid only if the work was really done: the hero is still at the door, on the surface and visible
	if not is_instance_valid(b) or not b.visible or Vector2(b.global_position.x - dst.x, b.global_position.z - dst.z).length() > 4.5 or not town._hero_on_surface(uid):
		jobs_unpaid += 1
		print("[ORDERS] job unpaid: dist=", snappedf(Vector2(b.global_position.x - dst.x, b.global_position.z - dst.z).length(), 0.1) if is_instance_valid(b) else -1.0, " visible=", b.visible if is_instance_valid(b) else false, " surface=", town._hero_on_surface(uid))
		return
	var jobs := int(h.get("order_jobs", 0))
	var ri := rank_index(order, jobs)
	var pay := int(round(float(randi_range(PAY_MIN, PAY_MAX)) * float(o["pay_mult"][ri])))
	town.roster.award(uid, pay, 4 + ri * 2)
	h["order_jobs"] = jobs + 1
	jobs_paid += 1
	if town.morality != null:
		town.morality.shift(uid, int(o["morality"]), "order_job")
	var before := rank_name(order, jobs)
	var after := rank_name(order, jobs + 1)
	town.chronicle_line(String(o["line"]) % [String(h["name"]), job_text, pay], "town", [String(h["name"])])
	if before != after:
		town.chronicle_line("%s is raised to %s in the %s." % [h["name"], after, o["name"]], "town", [String(h["name"])])
	b.stay = false
	town.roster.save_all()

## ---------------------------------------------------------------- the buildings
## Two small buildings on the ground west of the square, each with a front that faces the square. Each is a hut of
## boxes (no kit model fits), with a sign, a light and its own prop: the coven's cauldron, the guild's hanging lamp.
func build_places() -> void:
	var spots := _find_spots()
	var mk := ["witches", "assassins"]
	for i in 2:
		if i >= spots.size():
			push_warning("orders: no clear ground for the %s" % mk[i])
			continue
		_hut(mk[i], spots[i])

func _find_spots() -> Array:
	var out: Array = []
	var c: Vector3 = town._market_pos if town._market_pos != Vector3.ZERO else Vector3.ZERO
	for ring: float in [50.0, 56.0, 62.0, 68.0, 76.0, 84.0, 92.0, 100.0, 112.0, 124.0]:
		for k in 36:
			var a := TAU * float(k) / 36.0 + 0.3
			var p := c + Vector3(cos(a), 0, sin(a)) * ring
			p.y = town.height_at(p.x, p.z)
			if absf(p.x) < 48.0 and p.z > -44.0 and p.z < 36.0:
				continue                                  # never on the market square itself (x -40..40, z -36..28, plus a margin)
			if town.road_dist(p) < 4.5 or town._near_npc_spot(p, 12.0):
				continue
			var clear := true
			for ob in town._objs:
				if Vector2((ob[0] as Vector3).x - p.x, (ob[0] as Vector3).z - p.z).length() < float(ob[1]) + 5.5:
					clear = false
					break
			if not clear or not town.solid_at(p, 8.0).is_empty():
				continue
			# the door must be reachable on foot without a detour: the route from the square ends at it and is not much longer than the line
			var mkt := Vector3(town._market_pos.x, p.y, town._market_pos.z)
			var dpos: Vector3 = p + (mkt - p).normalized() * 3.2
			var rt: Array = town.route(mkt, dpos)
			if rt.is_empty() or (rt.back() as Vector3).distance_to(dpos) > 1.0:
				continue
			var rl := 0.0
			for ri in range(1, rt.size()):
				rl += (rt[ri] as Vector3).distance_to(rt[ri - 1] as Vector3)
			if rl > mkt.distance_to(dpos) * 1.5 + 6.0:
				continue
			var near_other := false
			for q in out:
				if (q as Vector3).distance_to(p) < 14.0:
					near_other = true
			if not near_other:
				out.append(p)
				if out.size() >= 2:
					return out
	return out

func _hut(order: String, p: Vector3) -> void:
	var o: Dictionary = ORDERS[order]
	var front := (Vector3(town._market_pos.x, p.y, town._market_pos.z) - p).normalized()     # the door faces the square
	var yaw := atan2(front.x, front.z)
	var rt := Vector3(front.z, 0, -front.x)
	var wall := StandardMaterial3D.new()
	var roof := StandardMaterial3D.new()
	if order == "witches":
		wall.albedo_color = Color(0.34, 0.27, 0.20)
		roof.albedo_color = Color(0.16, 0.30, 0.20)
	else:
		wall.albedo_color = Color(0.17, 0.16, 0.19)
		roof.albedo_color = Color(0.10, 0.09, 0.12)
	var root := Node3D.new()
	root.name = "Order_" + order
	root.position = p
	root.rotation.y = yaw
	town.add_child(root)
	var box := func(size: Vector3, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		m.mesh = bm
		m.material_override = mat
		m.position = pos
		m.rotation = rot
		root.add_child(m)
	# local frame: +Z is the front (toward the square), +X to the right
	box.call(Vector3(5.0, 2.6, 0.25), Vector3(0, 1.3, -2.0), wall)             # back
	box.call(Vector3(0.25, 2.6, 4.0), Vector3(-2.4, 1.3, 0), wall)             # left
	box.call(Vector3(0.25, 2.6, 4.0), Vector3(2.4, 1.3, 0), wall)              # right
	box.call(Vector3(1.6, 2.6, 0.25), Vector3(-1.6, 1.3, 2.0), wall)           # front, left of the door
	box.call(Vector3(1.6, 2.6, 0.25), Vector3(1.6, 1.3, 2.0), wall)            # front, right of the door
	box.call(Vector3(1.6, 0.7, 0.25), Vector3(0, 2.25, 2.0), wall)             # lintel
	box.call(Vector3(5.6, 0.15, 2.9), Vector3(0, 3.15, -1.0), roof, Vector3(deg_to_rad(-28), 0, 0))
	box.call(Vector3(5.6, 0.15, 2.9), Vector3(0, 3.15, 1.0), roof, Vector3(deg_to_rad(28), 0, 0))
	var floor_m := StandardMaterial3D.new()
	floor_m.albedo_color = wall.albedo_color.darkened(0.4)
	box.call(Vector3(4.8, 0.06, 3.8), Vector3(0, 0.03, 0), floor_m)
	var lb := Label3D.new()
	lb.text = String(o["name"]).to_upper()
	lb.font_size = 44
	lb.pixel_size = 0.0046
	lb.modulate = Color(0.85, 1.0, 0.75) if order == "witches" else Color(0.85, 0.80, 0.95)
	lb.outline_size = 8
	lb.position = Vector3(0, 3.0, 2.12)
	root.add_child(lb)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.45, 1.0, 0.45) if order == "witches" else Color(0.95, 0.70, 0.35)
	glow.light_energy = 1.4
	glow.omni_range = 8.0
	glow.position = Vector3(0, 1.4, 1.2)
	root.add_child(glow)
	if order == "witches":
		var cm := CylinderMesh.new()
		cm.top_radius = 0.55
		cm.bottom_radius = 0.4
		cm.height = 0.7
		var cauldron := MeshInstance3D.new()
		cauldron.mesh = cm
		var iron := StandardMaterial3D.new()
		iron.albedo_color = Color(0.07, 0.07, 0.08)
		cauldron.material_override = iron
		cauldron.position = Vector3(0, 0.4, 0.2)
		root.add_child(cauldron)
		var brew := MeshInstance3D.new()
		var disc := CylinderMesh.new()
		disc.top_radius = 0.5
		disc.bottom_radius = 0.5
		disc.height = 0.04
		brew.mesh = disc
		var bm2 := StandardMaterial3D.new()
		bm2.albedo_color = Color(0.3, 1.0, 0.35)
		bm2.emission_enabled = true
		bm2.emission = Color(0.2, 1.0, 0.3)
		bm2.emission_energy_multiplier = 2.2
		brew.material_override = bm2
		brew.position = Vector3(0, 0.74, 0.2)
		root.add_child(brew)
	town._objs.append([p, 3.4])
	door[order] = p + front * 3.2
	var d: Vector3 = door[order]
	d.y = town.height_at(d.x, d.z)
	door[order] = d
	print("[ORDERS] ", o["name"], " built at ", p, " door ", door[order])
