extends Node3D
const Familiars := preload("res://scripts/familiars.gd")
## Master prompt 2, Phase C (18 Dec): the Menagerie. Six animals that are not among the free familiars walk in pens
## anyone can visit. An adoption is numbered, puts an "adopted by" sign on the pen and sends the animal to the
## hero's heel. One goes with the hero at a time; the rest stay here. Ownership is kept in the supporters file, so it
## survives the world reset. Never random for bits: the viewer names the animal they want.

const ADOPT := {
	"penguin": {"tier": "common", "title": "Penguin"},
	"lamb": {"tier": "common", "title": "Lamb"},
	"husky": {"tier": "uncommon", "title": "Husky pup"},
	"fawn": {"tier": "uncommon", "title": "Fawn"},
	"polarcub": {"tier": "rare", "title": "Polar bear cub"},
	"drake": {"tier": "legendary", "title": "Baby dragon"},
}
const PEN := 3.2            # half a pen
const ORDER := ["penguin", "lamb", "husky", "fawn", "polarcub", "drake"]

var town: Node
var sup: Node               # supporters.gd: the ledger these pets live in
var _signs := {}            # kind -> Label3D under the pen's name
var _t := 0.0

func setup(t: Node, supporters: Node) -> void:
	town = t
	sup = supporters
	if not sup.data.has("adoptions"):
		sup.data["adoptions"] = 0
	_build()

func _find_ground() -> Vector3:
	# a level, empty patch big enough for three pens by two, as near the square as there is one
	var m: Vector3 = town._market_pos
	for r in range(26, 130, 4):
		for k in 20:
			var a := TAU * float(k) / 20.0
			var c := m + Vector3(cos(a), 0, sin(a)) * float(r)
			var ok := true
			for x in [-7.0, 0.0, 7.0]:
				for z in [-4.0, 4.0]:
					var q: Vector3 = c + Vector3(x, 0, z)
					if not bool(town.is_clear(q, 3.6)) or absf(town.height_at(q.x, q.z) - town.height_at(c.x, c.z)) > 0.5:
						ok = false
			if ok:
				c.y = town.height_at(c.x, c.z)
				return c
	return m + Vector3(30, 0, 30)

func _wood(size: Vector3, at: Vector3, col := Color(0.38, 0.26, 0.14)) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = at
	add_child(mi)

func _text(text: String, at: Vector3, col: Color, size: int) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.position = at
	lb.font_size = size
	lb.pixel_size = 0.007
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = col
	lb.outline_size = 9
	add_child(lb)
	return lb

func pen_centre(i: int) -> Vector3:
	return Vector3(-2.0 * PEN + 2.0 * PEN * float(i % 3), 0, -PEN + 2.0 * PEN * float(i / 3))

func _build() -> void:
	global_position = _find_ground()
	for i in ORDER.size():
		var kind: String = ORDER[i]
		var c := pen_centre(i)
		for x in [-PEN, PEN]:
			for z in [-PEN, PEN]:
				_wood(Vector3(0.2, 1.1, 0.2), c + Vector3(x, 0.55, z))
		for y in [0.45, 0.9]:
			for z in [-PEN, PEN]:
				_wood(Vector3(2.0 * PEN, 0.09, 0.07), c + Vector3(0, y, z))
			for x in [-PEN, PEN]:
				_wood(Vector3(0.07, 0.09, 2.0 * PEN), c + Vector3(x, y, 0))
		# the pen fences are solid: nobody strolls through the Menagerie
		for s in [-PEN, PEN]:
			town.add_solid(global_position + c + Vector3(0, 0, s), 0.0, Vector2(PEN + 0.1, 0.15))
			town.add_solid(global_position + c + Vector3(s, 0, 0), 0.0, Vector2(0.15, PEN + 0.1))
		var d: Array = town.ANIMALS[Familiars.KINDS[kind]]
		var a := Animal.new()
		a.model = d[0]
		a.scale_f = float(d[1])
		a.speed = float(d[2]) * 0.6
		a.town = town
		a.kind = Familiars.KINDS[kind]
		a.centre = global_position + c
		a.fwd = Vector3(0, 0, 1)
		a.side = Vector3(1, 0, 0)
		a.hw = PEN - 0.9
		a.hd = PEN - 0.9
		var at := global_position + c
		a.position = Vector3(at.x, town.height_at(at.x, at.z) + (0.5 if kind == "drake" else 0.0), at.z)
		a.float_y = a.position.y if kind == "drake" else INF
		town.add_child(a)
		var row: Dictionary = ADOPT[kind]
		var front := c + Vector3(0, 0, PEN)
		_text("%s (%s)" % [row["title"], row["tier"]], front + Vector3(0, 2.15, 0), Color(1.0, 0.92, 0.7), 34)
		_signs[kind] = _text("", front + Vector3(0, 1.35, 0), Color(0.7, 1.0, 0.75), 26)
	_text("THE MENAGERIE", Vector3(0, 4.2, -2.0 * PEN), Color(1.0, 0.85, 0.4), 80)
	_redraw()
	town._keep_grass_out([Vector3(global_position.x, global_position.z, 6.0)])
	print("[MENAGERIE] at ", global_position)

## everyone's pets as [{no, kind, name, by, uid}]
func all() -> Array:
	var out: Array = []
	for uid in sup.data["people"]:
		var p: Dictionary = sup.data["people"][uid]
		for pet in (p.get("pets", []) as Array):
			out.append({"no": int(pet["no"]), "kind": pet["kind"], "name": pet["name"], "by": p.get("name", ""), "uid": uid})
	out.sort_custom(func(a, b): return int(a["no"]) < int(b["no"]))
	return out

func _redraw() -> void:
	var by_kind := {}
	for row in all():
		if not by_kind.has(row["kind"]):
			by_kind[row["kind"]] = []
		(by_kind[row["kind"]] as Array).append("%s - adopted by %s (#%d)" % [row["name"], row["by"], row["no"]])
	for kind in _signs:
		var lines: Array = by_kind.get(kind, [])
		_signs[kind].text = "\n".join(lines.slice(-2)) + ("\n+%d more" % (lines.size() - 2) if lines.size() > 2 else "")

## "" = that animal cannot be adopted (unknown, or already theirs)
func adopt(uid: String, who: String, kind: String, pet_name: String) -> String:
	if not ADOPT.has(kind) or uid == "":
		return ""
	var p: Dictionary = sup.person(uid, who)
	var mine: Array = p.get("pets", [])
	if mine.any(func(x): return x["kind"] == kind):
		return ""
	var nm: String = sup.clean(pet_name, 14)
	if nm == "":
		nm = Familiars.pick_name(uid + kind)
	sup.data["adoptions"] = int(sup.data["adoptions"]) + 1
	mine.append({"kind": kind, "name": nm, "no": int(sup.data["adoptions"])})
	p["pets"] = mine
	p["active_pet"] = kind
	_redraw()
	sup.save()
	_follow(uid)
	var line := "%s adopts %s the %s - #%d of the Menagerie." % [p["name"], nm, String(ADOPT[kind]["title"]).to_lower(), int(sup.data["adoptions"])]
	town._set_twitch_banner(line, "cheer", 8.0)
	Soundtrack.piece("adopt")
	Soundtrack.say("zookeeper_adopt", 1.5)
	town.chronicle_line(line, "town", [String(p["name"])])
	print("[ADOPT] ", uid, " ", kind, " ", nm)
	return line

## which owned pet walks with them ("" or an animal they do not own = no change)
func set_active(uid: String, kind: String) -> String:
	var p: Dictionary = sup.data["people"].get(uid, {})
	for pet in (p.get("pets", []) as Array):
		if pet["kind"] == kind:
			p["active_pet"] = kind
			sup.save()
			_follow(uid)
			return "%s walks with you now; the others stay at the Menagerie." % pet["name"]
	return ""

func _follow(uid: String) -> void:
	var p: Dictionary = sup.data["people"].get(uid, {})
	var h: Dictionary = town.roster.get_hero(uid)
	var kind := String(p.get("active_pet", ""))
	if h.is_empty() or kind == "":
		return
	for pet in (p.get("pets", []) as Array):
		if pet["kind"] == kind:
			var cur: Dictionary = h.get("familiar", {})
			if String(cur.get("kind", "")) != kind or String(cur.get("name", "")) != String(pet["name"]):
				h["familiar"] = {"kind": kind, "name": pet["name"]}
				town.roster.changed.emit(uid)

## a hero raised (or reset) after adopting still gets their chosen animal
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or sup == null:
		return
	_t = 5.0
	for uid in sup.data["people"]:
		var p: Dictionary = sup.data["people"][uid]
		var kind := String(p.get("active_pet", ""))
		if kind == "":
			continue
		var h: Dictionary = town.roster.get_hero(uid)
		# a free familiar picked since (the hub or !pet) stands: only an empty or adopted one is restored
		if not h.is_empty() and (h.get("familiar", {}) as Dictionary).is_empty():
			_follow(uid)

func snapshot() -> Dictionary:
	return {"kinds": ORDER.map(func(k): return {"kind": k, "title": ADOPT[k]["title"], "tier": ADOPT[k]["tier"]}),
			"pets": all().map(func(r): return {"no": r["no"], "kind": r["kind"], "name": r["name"], "by": r["by"]}).slice(-60)}
