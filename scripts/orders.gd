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
## Paid when JOB_WORK_S of seen work is done; given up, unpaid, after 420 s (the walk across town counts).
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
	elif float(st["t"]) > 420.0:          # was 150: less than the walk alone can take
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

const HOUSE := "res://assets/buildings/mk_house_b.glb"      # 6.4 x 7.6 m, 13 m tall, round front door at (1, 0, 3), front +Z
const HOUSE_K := 0.7
const HALF := 3.4                                            # half of the footprint and its props, with room to spare

## the ground every standing thing takes up (houses, trees, stalls, walls), as XZ rects
func _taken() -> Array:
	var out: Array = []
	for mi in town.find_children("*", "MeshInstance3D", true, false):
		var bx: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		if bx.size.y < 1.0 or bx.size.x > 40.0 or bx.size.z > 40.0 or bx.position.y > 8.0:
			continue
		out.append(Rect2(bx.position.x, bx.position.z, bx.size.x, bx.size.z))
	return out

func _find_spots() -> Array:
	var out: Array = []
	var taken := _taken()
	var c: Vector3 = town._market_pos if town._market_pos != Vector3.ZERO else Vector3.ZERO
	for ring: float in [44.0, 50.0, 56.0, 62.0, 68.0, 76.0, 84.0, 92.0, 100.0, 112.0, 124.0]:
		for k in 48:
			var a := TAU * float(k) / 48.0 + 0.3
			var p := c + Vector3(cos(a), 0, sin(a)) * ring
			p.y = town.height_at(p.x, p.z)
			if absf(p.x) < 48.0 and p.z > -44.0 and p.z < 36.0:
				continue                                  # never on the market square itself
			if town.road_dist(p) < 3.0 or town._near_npc_spot(p, 12.0):
				continue
			var mine := Rect2(p.x - HALF - 1.0, p.z - HALF - 1.0, (HALF + 1.0) * 2.0, (HALF + 1.0) * 2.0)
			var hit := false
			for r: Rect2 in taken:
				if r.intersects(mine):
					hit = true
					break
			if hit:
				continue
			# and the front is open: nothing standing within 11 m before the door, so the building can be seen
			var fr := (Vector3(c.x, p.y, c.z) - p).normalized()
			for step in range(4, 12):
				var q: Vector3 = p + fr * float(step)
				var strip := Rect2(q.x - 2.8, q.z - 2.8, 5.6, 5.6)
				for r: Rect2 in taken:
					if r.intersects(strip):
						hit = true
						break
				if hit:
					break
			if hit:
				continue
			# the front faces the square, and the door step must be reachable on foot without a long way round
			var mkt := Vector3(c.x, p.y, c.z)
			var dpos: Vector3 = p + (mkt - p).normalized() * 4.6
			var rt: Array = town.route(mkt, dpos)
			if rt.is_empty() or (rt.back() as Vector3).distance_to(dpos) > 1.2:
				continue
			var rl := 0.0
			for ri in range(1, rt.size()):
				rl += (rt[ri] as Vector3).distance_to(rt[ri - 1] as Vector3)
			if rl > mkt.distance_to(dpos) * 1.6 + 8.0:
				continue
			var near_other := false
			for q in out:
				if (q as Vector3).distance_to(p) < 18.0:
					near_other = true
			if not near_other:
				out.append(p)
				if out.size() >= 2:
					return out
	return out

func _flat_mat(col: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	return m

func _part(root: Node3D, mesh: Mesh, pos: Vector3, mat: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	root.add_child(mi)
	return mi

func _bx(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

func _cyl(top: float, bottom: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = top
	m.bottom_radius = bottom
	m.height = h
	return m

## the house kit's own surfaces, retinted by material name (a copy per order: the town's houses are untouched)
func _retint(house: Node3D, tints: Dictionary) -> void:
	for mi: MeshInstance3D in house.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var src := mi.get_active_material(i)
			if src is StandardMaterial3D and tints.has(src.resource_name):
				var d := (src as StandardMaterial3D).duplicate()
				d.albedo_color = tints[src.resource_name]
				mi.set_surface_override_material(i, d)

func _hut(order: String, p: Vector3) -> void:
	var o: Dictionary = ORDERS[order]
	var front := (Vector3(town._market_pos.x, p.y, town._market_pos.z) - p).normalized()     # the door faces the square
	var root := Node3D.new()
	root.name = "Order_" + order
	root.position = p
	root.rotation.y = atan2(front.x, front.z)
	town.add_child(root)
	var house: Node3D = load(HOUSE).instantiate()
	house.scale = Vector3.ONE * HOUSE_K
	root.add_child(house)
	var witch := order == "witches"
	if witch:
		_retint(house, {"MI_RoundTiles": Color(0.22, 0.55, 0.28), "MI_Plaster": Color(0.62, 0.52, 0.78), "MI_WoodTrim": Color(0.55, 0.40, 0.30)})
	else:
		_retint(house, {"MI_RoundTiles": Color(0.22, 0.18, 0.28), "MI_Plaster": Color(0.30, 0.28, 0.33), "MI_WoodTrim": Color(0.28, 0.22, 0.22),
			"MI_Brick": Color(0.45, 0.42, 0.45), "MI_UnevenBrick": Color(0.42, 0.40, 0.44), "MI_RockTrim": Color(0.40, 0.38, 0.42)})
	var front_z := 3.0 * HOUSE_K + 0.35
	var door_x := 1.0 * HOUSE_K
	var wood := _flat_mat(Color(0.30, 0.20, 0.12))
	var iron := _flat_mat(Color(0.08, 0.08, 0.09))
	# the sign: a post at the front corner with a board and the order's device
	var sx := -2.6
	_part(root, _bx(0.16, 3.2, 0.16), Vector3(sx, 1.6, front_z + 0.9), wood)
	_part(root, _bx(1.1, 0.1, 0.1), Vector3(sx + 0.5, 3.1, front_z + 0.9), wood)
	var board := _part(root, _bx(1.15, 1.3, 0.08), Vector3(sx + 0.6, 2.25, front_z + 0.9), _flat_mat(Color(0.14, 0.09, 0.20) if witch else Color(0.12, 0.10, 0.10)))
	var bz := front_z + 0.97
	if witch:
		var hat := _flat_mat(Color(0.55, 0.30, 0.85), 0.5)
		_part(root, _cyl(0.0, 0.26, 0.72), Vector3(sx + 0.6, 2.38, bz), hat, Vector3(0, 0, -8))
		_part(root, _cyl(0.46, 0.46, 0.05), Vector3(sx + 0.6, 2.02, bz), hat, Vector3(14, 0, 0))
		_part(root, _bx(0.50, 0.08, 0.06), Vector3(sx + 0.6, 2.09, bz + 0.2), _flat_mat(Color(0.95, 0.75, 0.2), 0.8))
	else:
		var steel := _flat_mat(Color(0.85, 0.87, 0.92), 0.35)
		_part(root, _bx(0.13, 0.72, 0.04), Vector3(sx + 0.6, 2.10, bz), steel)
		var tip := PrismMesh.new()
		tip.size = Vector3(0.13, 0.2, 0.04)
		_part(root, tip, Vector3(sx + 0.6, 1.64, bz), steel, Vector3(0, 0, 180))
		_part(root, _bx(0.46, 0.09, 0.07), Vector3(sx + 0.6, 2.50, bz), _flat_mat(Color(0.75, 0.55, 0.2), 0.4))
		_part(root, _bx(0.10, 0.28, 0.06), Vector3(sx + 0.6, 2.68, bz), _flat_mat(Color(0.45, 0.08, 0.08)))
	var lb := Label3D.new()
	lb.text = String(o["name"]).to_upper()
	lb.font_size = 46
	lb.pixel_size = 0.0048
	lb.modulate = Color(0.85, 1.0, 0.75) if witch else Color(0.9, 0.82, 0.95)
	lb.outline_size = 12
	lb.position = Vector3(0, 3.9, front_z + 0.6)
	root.add_child(lb)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.4, 1.0, 0.45) if witch else Color(1.0, 0.62, 0.25)
	glow.light_energy = 1.8
	glow.omni_range = 7.0
	root.add_child(glow)
	if witch:
		glow.position = Vector3(2.0, 1.2, front_z + 1.1)
		# the cauldron on three stones, brew glowing, steam balls rising
		_part(root, _cyl(0.62, 0.42, 0.75), Vector3(2.0, 0.55, front_z + 0.9), iron)
		_part(root, _cyl(0.56, 0.56, 0.04), Vector3(2.0, 0.93, front_z + 0.9), _flat_mat(Color(0.25, 1.0, 0.3), 2.4))
		for i in 3:
			var an := TAU * float(i) / 3.0
			_part(root, _bx(0.28, 0.2, 0.28), Vector3(2.0 + cos(an) * 0.4, 0.1, front_z + 0.9 + sin(an) * 0.4), _flat_mat(Color(0.35, 0.33, 0.3)))
		for i in 4:
			var puff := SphereMesh.new()
			puff.radius = 0.09 + 0.025 * i
			puff.height = puff.radius * 2.0
			_part(root, puff, Vector3(2.0 + 0.13 * (i % 2), 1.15 + 0.28 * i, front_z + 0.9), _flat_mat(Color(0.6, 1.0, 0.65), 1.2))
		# herbs drying on a rail by the door
		_part(root, _bx(2.6, 0.08, 0.08), Vector3(-0.7, 2.55, front_z + 0.28), wood)
		for i in 7:
			var hx := -1.9 + 0.4 * i
			_part(root, _bx(0.03, 0.22, 0.03), Vector3(hx, 2.42, front_z + 0.28), wood)
			_part(root, _cyl(0.03, 0.17, 0.42), Vector3(hx, 2.12, front_z + 0.28), _flat_mat([Color(0.35, 0.55, 0.2), Color(0.55, 0.45, 0.2), Color(0.45, 0.3, 0.55)][i % 3]))
	else:
		# a black door with iron bands over the house's own, and a hooded lantern on a post
		_part(root, _bx(1.25, 2.2, 0.12), Vector3(door_x, 1.1, front_z - 0.12), _flat_mat(Color(0.06, 0.045, 0.05)))
		for y in [0.5, 1.6]:
			_part(root, _bx(1.27, 0.09, 0.02), Vector3(door_x, y, front_z - 0.05), _flat_mat(Color(0.35, 0.06, 0.06)))
		_part(root, _bx(0.1, 0.1, 0.05), Vector3(door_x + 0.42, 1.05, front_z - 0.04), _flat_mat(Color(0.75, 0.55, 0.2), 0.5))
		var lx := 2.5
		_part(root, _bx(0.12, 2.5, 0.12), Vector3(lx, 1.25, front_z + 0.8), iron)
		_part(root, _bx(0.30, 0.36, 0.30), Vector3(lx, 2.66, front_z + 0.8), _flat_mat(Color(1.0, 0.65, 0.2), 2.6))
		_part(root, _cyl(0.04, 0.36, 0.34), Vector3(lx, 3.0, front_z + 0.8), iron)
		for c in [Vector2(-0.16, -0.16), Vector2(0.16, -0.16), Vector2(-0.16, 0.16), Vector2(0.16, 0.16)]:
			_part(root, _bx(0.03, 0.4, 0.03), Vector3(lx + c.x, 2.66, front_z + 0.8 + c.y), iron)
		glow.position = Vector3(lx, 2.5, front_z + 1.0)
	town._objs.append([p, HALF])
	if town.has_method("_keep_grass_out"):                       # trodden ground round the door, not meadow to the knee
		var g1: Vector3 = p + front * 3.5
		town._keep_grass_out([Vector3(p.x, p.z, 5.0), Vector3(g1.x, g1.z, 4.0)])
		if town.has_method("_refresh_grass_mask"):
			town._refresh_grass_mask()
	var d: Vector3 = p + front * 4.6
	d.y = town.height_at(d.x, d.z)
	door[order] = d
	print("[ORDERS] ", o["name"], " built at ", p, " door ", d)
