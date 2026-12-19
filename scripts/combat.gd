extends RefCounted
## The fight layer on top of delve.gd (19 Dec, docs/COMBAT_PLAN.md): the callings' abilities on
## cooldowns (data/abilities.json), states on creatures, threat, blocking and dodging, ranged
## kiting, knockback, telegraphed lord slams with an enrage timer, and the rings and tags that
## show every state over a head. One per delve; `d` is the Delve.

const DATA := "res://data/abilities.json"
const TANKS := ["knight", "warden", "paladin"]
const RANGED := ["ranger", "mage", "sage", "necromancer", "druid", "warlock"]
const ENRAGE_AFTER := 100.0
const SLAM_EVERY := 12.0
const SLAM_WARN := 1.5
const SLAM_R := 3.6
const STATE := {"stun": ["STUN", Color(1.0, 0.9, 0.25)], "slow": ["SLOW", Color(0.45, 0.75, 1.0)], "burn": ["BURN", Color(1.0, 0.45, 0.1)],
	"bleed": ["BLEED", Color(0.9, 0.1, 0.15)], "poison": ["POISON", Color(0.45, 0.95, 0.25)], "ward": ["WARD", Color(0.55, 0.85, 1.0)],
	"haste": ["HASTE", Color(1.0, 0.75, 0.2)], "burning": ["BURN", Color(1.0, 0.45, 0.1)], "regen": ["REGEN", Color(0.4, 1.0, 0.6)],
	"enraged": ["ENRAGED", Color(1.0, 0.15, 0.1)], "shield": ["SHIELD", Color(0.8, 0.9, 1.0)], "rage": ["RAGE", Color(1.0, 0.3, 0.2)]}

static var _data: Dictionary = {}

var d: Node
var used := {}             # ability id -> times it ran
var blocks := 0
var dodges := 0
var slams := 0
var knocks := 0
var _threat := {}          # monster id -> {uid: threat}
var _marks: Array = []     # nodes carrying state rings
var _slams: Array = []     # {node, at, t, mon, dmg}
var _boss_t := {}          # monster id -> seconds alive
var _ui_t := 0.0

static func data() -> Dictionary:
	if _data.is_empty():
		var j = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if j is Dictionary:
			_data = j
	return _data

func _init(delve: Node) -> void:
	d = delve

static func actives_of(h: Dictionary) -> Array:
	var row: Dictionary = (data().get("classes", {}) as Dictionary).get(String(h.get("class", "")), {})
	return (row.get("actives", []) as Array).filter(func(a): return int(h.get("level", 1)) >= int(a["level"]))

func _live(m) -> bool:
	return m != null and is_instance_valid(m) and m.state != Monster.S.DEAD

# ---------------------------------------------------------------- heroes' abilities

## one ability if one is ready and useful; true when it was used (it costs the swing)
func try_ability(m: Dictionary, tgt: Monster, foes: Array, alive: Array, delta: float) -> bool:
	if not m.has("cd"):
		m["cd"] = {}
		for a in actives_of(m["h"]):
			m["cd"][a["id"]] = randf_range(2.0, float(a["cooldown"]) * 0.5)
	m["gcd"] = float(m.get("gcd", 0.0)) - delta
	var pick: Dictionary = {}
	for a: Dictionary in actives_of(m["h"]):
		var left: float = float(m["cd"].get(a["id"], 0.0)) - delta
		m["cd"][a["id"]] = left
		if left <= 0.0 and pick.is_empty() and _useful(a, m, tgt, alive):
			pick = a
	if pick.is_empty() or float(m["gcd"]) > 0.0:
		return false
	m["cd"][pick["id"]] = float(pick["cooldown"])
	m["gcd"] = 2.0
	m["swing"] = 1.2
	_run(pick, m, tgt, foes, alive)
	return true

func _useful(a: Dictionary, m: Dictionary, tgt: Monster, alive: Array) -> bool:
	var kind := String(a["kind"])
	if kind in ["heal", "healall"]:
		for o in alive:
			if float(o["hp"]) < float(o["max"]) * (0.65 if kind == "heal" else 0.75):
				return true
		return false
	if not _live(tgt):
		return false
	var reach := 10.0 if String(m["h"]["class"]) in RANGED else 3.0
	return (m["body"] as Node3D).global_position.distance_to(tgt.global_position) <= reach + tgt._height() * 0.2

func _run(a: Dictionary, m: Dictionary, tgt: Monster, foes: Array, alive: Array) -> void:
	var b: HeroBody = m["body"]
	var h: Dictionary = m["h"]
	var kind := String(a["kind"])
	var id := String(a["id"])
	used[id] = int(used.get(id, 0)) + 1
	var caster := String(h["class"]) in RANGED and String(h["class"]) != "ranger"
	Rig.play(b._anim, "Spellcast_Shoot" if caster or kind in ["heal", "healall", "ward", "haste"] else ("2H_Ranged_Shoot" if String(h["class"]) == "ranger" else "1H_Melee_Attack_Slice_Horizontal"))
	d._float_text(m, String(a["name"]), Color(1.0, 0.86, 0.4), 62, 3.1)
	Sfx.at(String(a["sound"]), b.global_position, 0.0)
	var root: Node = d.town
	var fx := String(a["effect"])
	var power := float(a["power"])
	var secs := float(a["seconds"])
	var status := String(a["status"])
	match kind:
		"ward":
			for o in alive:
				o["ward_t"] = maxf(float(o.get("ward_t", 0.0)), secs)
				d._give(o, "shield", secs)
				Spells.fx(root, fx, (o["body"] as Node3D).global_position + Vector3(0, 1.0, 0), 0.6)
		"haste":
			for o in alive:
				d._give(o, "haste", secs)
				Spells.fx(root, fx, (o["body"] as Node3D).global_position + Vector3(0, 1.0, 0), 0.5)
		"heal", "healall":
			var targets: Array = alive
			if kind == "heal":
				var low: Dictionary = alive[0]
				for o in alive:
					if float(o["hp"]) / float(o["max"]) < float(low["hp"]) / float(low["max"]):
						low = o
				targets = [low]
			for o in targets:
				var got: float = d._mend(o, float(o["max"]) * power)
				if got > 0.0:
					d._float_text(o, "+%d" % int(got), Color(0.45, 1.0, 0.55), 60, 2.6)
				Spells.fx(root, fx, (o["body"] as Node3D).global_position, 0.8)
		_:
			var victims: Array = [tgt]
			if kind == "area":
				victims = foes.filter(func(f): return _live(f) and f.global_position.distance_to(tgt.global_position) <= float(a["radius"]) + f._height() * 0.2)
				_decal(tgt.global_position, float(a["radius"]), STATE.get(status, ["", Color(1.0, 0.85, 0.5)])[1], 0.6)
			var hits := 3 if kind == "volley" else 1
			for v: Monster in victims:
				for i in hits:
					if not _live(v):
						break
					var dmg: float = d._hero_damage(h, false) * power
					Spells.fx(root, fx, v.global_position + Vector3(randf_range(-0.3, 0.3), v._height() * 0.55, 0), 0.8)
					add_threat(v, m, dmg)
					if status != "" and i == 0:
						state_on(v, status, secs, d._hero_damage(h, false) * 0.14)
					d._strike(m, v, dmg, false)
				if _live(v) and status == "stun":
					knock(v, b.global_position, 0.6)

# ---------------------------------------------------------------- states on creatures

func state_on(mon: Monster, name: String, secs: float, dps := 0.0) -> void:
	if not _live(mon):
		return
	var st: Dictionary = mon.get_meta("cst", {})
	if name == "stun" and mon.def.get("boss", false):
		secs *= 0.35                                    # a lord shakes it off
	st[name] = {"t": secs, "dps": dps if name in ["burn", "bleed", "poison"] else 0.0, "acc": 0.0}
	mon.set_meta("cst", st)

func stunned(mon: Monster) -> bool:
	return (mon.get_meta("cst", {}) as Dictionary).has("stun")

func pace(mon: Monster) -> float:
	var st: Dictionary = mon.get_meta("cst", {})
	if st.has("stun"):
		return 0.0
	return 0.55 if st.has("slow") else 1.0

# ---------------------------------------------------------------- threat and defence

func add_threat(mon: Monster, m: Dictionary, amount: float) -> void:
	var k := mon.get_instance_id()
	if not _threat.has(k):
		_threat[k] = {}
	var uid := String(m.get("uid", ""))
	_threat[k][uid] = float(_threat[k].get(uid, 0.0)) + amount * (3.5 if String(m["h"]["class"]) in TANKS else 1.0)

## the creature goes for whoever it hates most among those close enough; else who it had
func victim(mon: Monster, alive: Array, near: Dictionary) -> Dictionary:
	var row: Dictionary = _threat.get(mon.get_instance_id(), {})
	if row.is_empty():
		return near
	var best := near
	var score := float(row.get(String(near.get("uid", "")), 0.0)) * 1.2
	var reach := (near["body"] as Node3D).global_position.distance_to(mon.global_position) + 5.0
	for m in alive:
		var s := float(row.get(String(m.get("uid", "")), 0.0))
		if s > score and (m["body"] as Node3D).global_position.distance_to(mon.global_position) <= reach:
			best = m
			score = s
	return best

## a blow that missed is seen to miss: caught on the shield, or stepped away from
func defend(m: Dictionary, mon: Monster, shielded: bool) -> void:
	var b: HeroBody = m["body"]
	if shielded:
		blocks += 1
		Rig.play(b._anim, "Block_Hit")
		Spells.fx(d.town, "shield_block", b.global_position + Vector3(0, 1.2, 0), 0.5)
		d._float_text(m, "BLOCK", Color(0.8, 0.9, 1.0), 56, 2.4)
	else:
		dodges += 1
		var away := b.global_position - mon.global_position
		away.y = 0.0
		var side := away.normalized().rotated(Vector3.UP, 0.9 if randf() < 0.5 else -0.9) * 0.7
		var to := b.global_position + side
		if d._standable(to):
			var tw := b.create_tween()
			tw.tween_property(b, "global_position", to, 0.16).set_ease(Tween.EASE_OUT)
		d._float_text(m, "DODGE", Color(0.9, 0.9, 0.9), 56, 2.4)

func knock(mon: Monster, from: Vector3, dist: float) -> void:
	if not _live(mon) or mon.def.get("boss", false):
		return
	var away := mon.global_position - from
	away.y = 0.0
	var to := mon.global_position + away.normalized() * dist
	if not d._standable(to):
		return
	knocks += 1
	var tw := mon.create_tween()
	tw.tween_property(mon, "global_position", to, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	mon._swing = maxf(mon._swing, 0.45)        # staggered

## a landed blow: threat, and weight behind the big ones
func on_hit(m: Dictionary, tgt: Monster, dmg: float, crit: bool) -> void:
	if not _live(tgt):
		return
	add_threat(tgt, m, dmg)
	var b: HeroBody = m["body"]
	if crit or dmg > tgt.max_hp * 0.25:
		knock(tgt, b.global_position, 0.55)
		if crit and String(m["h"]["class"]) not in RANGED:
			state_on(tgt, "bleed", 3.0, dmg * 0.08)
	# the hit is felt: the swing holds for a blink on contact
	var ap: AnimationPlayer = b._anim
	if ap != null and ap.speed_scale == 1.0:
		ap.speed_scale = 0.08
		b.get_tree().create_timer(0.08).timeout.connect(func() -> void:
			if is_instance_valid(ap):
				ap.speed_scale = 1.0)

## ranged and casters give ground when something reaches them
func kite(m: Dictionary, foes: Array, delta: float) -> void:
	if String(m["h"]["class"]) not in RANGED:
		return
	var b: HeroBody = m["body"]
	for f in foes:
		if _live(f) and f.global_position.distance_to(b.global_position) < 3.0:
			var away: Vector3 = b.global_position - f.global_position
			away.y = 0.0
			var to := b.global_position + away.normalized() * 2.4 * delta
			if d._standable(to):
				b.global_position = to
			return

# ---------------------------------------------------------------- lords: telegraphs and enrage

func _decal(at: Vector3, r: float, col: Color, life: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.04
	cm.radial_segments = 32
	mi.mesh = cm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(col.r, col.g, col.b, 0.38)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.dun.add_child(mi)
	mi.global_position = Vector3(at.x, d.dun.global_position.y + 0.12, at.z)
	if life > 0.0:
		var tw := mi.create_tween()
		tw.tween_property(m, "albedo_color:a", 0.0, life)
		tw.tween_callback(mi.queue_free)
	return mi

## a hero standing in a marked circle gets out of it; true while doing so
func flee_slam(m: Dictionary, delta: float) -> bool:
	var b: HeroBody = m["body"]
	for s in _slams:
		var at: Vector3 = s["at"]
		var off := b.global_position - at
		off.y = 0.0
		if off.length() < SLAM_R + 0.3:
			var out := at + (off.normalized() if off.length() > 0.1 else Vector3.RIGHT) * (SLAM_R + 1.2)
			d._go(b, out, d.roster.speed(m["h"]) * 1.2, delta)
			Rig.play(b._anim, "Running_A")
			return true
	return false

func _bosses(delta: float, alive: Array, foes: Array) -> void:
	for f in foes:
		if not _live(f) or not (f.def.get("boss", false) or f.has_meta("mb_key")) or alive.is_empty():
			continue
		var k: int = f.get_instance_id()
		var was: float = _boss_t.get(k, 0.0)
		_boss_t[k] = was + delta
		if was < ENRAGE_AFTER and was + delta >= ENRAGE_AFTER and not f.enraged:
			f.enraged = true
			d._say("%s has had enough - it is ENRAGED." % String(f.def.get("name", "It")))
		if int(was / SLAM_EVERY) != int((was + delta) / SLAM_EVERY):
			var mark: Dictionary = alive[randi() % alive.size()]
			var at: Vector3 = (mark["body"] as Node3D).global_position
			var node := _decal(at, SLAM_R, Color(1.0, 0.12, 0.05), 0.0)
			node.scale = Vector3(0.25, 1, 0.25)
			node.create_tween().tween_property(node, "scale", Vector3.ONE, SLAM_WARN)
			d._say("%s rears up - get out of the red!" % String(f.def.get("name", "It")))
			_slams.append({"node": node, "at": at, "t": SLAM_WARN, "mon": f,
				"dmg": float(f.def.get("boss_atk", (6.0 + float(d.floor_no) * 2.2) * float(f.def.get("atk", 1.0)))) * 1.2})
	for s in _slams.duplicate():
		s["t"] -= delta
		if s["t"] > 0.0:
			continue
		_slams.erase(s)
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
		if not _live(s["mon"]):
			continue
		slams += 1
		Spells.fx(d.town, "ground_slam", s["at"], 1.4)
		Sfx.at("hit", s["at"], 4.0)
		for m in alive:
			var off: Vector3 = (m["body"] as Node3D).global_position - s["at"]
			off.y = 0.0
			if off.length() < SLAM_R and float(m["hp"]) > 0.0:
				var took: float = maxf(1.0, d._soak(m, s["dmg"]))
				m["hp"] = float(m["hp"]) - took
				d._float_text(m, "-%d" % int(took), Color(1.0, 0.3, 0.2))
				d._hero_hit(m)

# ---------------------------------------------------------------- states seen over the head

## a ring at the feet in the first state's colour and every state named above the head
func _show(body: Node3D, names: Array, high: float, ring_r: float) -> void:
	var mark: Node3D = body.get_node_or_null("state_mark")
	var tags: Array = names.filter(func(n): return STATE.has(n))
	if tags.is_empty():
		if mark != null:
			mark.visible = false
		return
	if mark == null:
		mark = Node3D.new()
		mark.name = "state_mark"
		body.add_child(mark)
		var ring := MeshInstance3D.new()
		ring.name = "ring"
		var t := TorusMesh.new()
		t.inner_radius = 0.82
		t.outer_radius = 1.0
		t.rings = 24
		t.ring_segments = 4
		ring.mesh = t
		var rm := StandardMaterial3D.new()
		rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring.material_override = rm
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.add_child(ring)
		var lb := Label3D.new()
		lb.name = "tags"
		lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lb.no_depth_test = true
		lb.font_size = 44
		lb.pixel_size = 0.007
		lb.outline_size = 14
		lb.outline_modulate = Color(0, 0, 0, 0.95)
		mark.add_child(lb)
		_marks.append(mark)
	mark.visible = true
	var s := maxf(0.05, body.global_transform.basis.get_scale().x)
	mark.scale = Vector3.ONE / s
	var col: Color = STATE[tags[0]][1]
	var ring: MeshInstance3D = mark.get_node("ring")
	ring.scale = Vector3(ring_r, 0.25, ring_r)
	ring.position.y = 0.1
	(ring.material_override as StandardMaterial3D).albedo_color = col
	var lb: Label3D = mark.get_node("tags")
	lb.text = " ".join(tags.map(func(n): return STATE[n][0]))
	lb.modulate = col
	lb.position.y = high

# ---------------------------------------------------------------- the tick

func tick(delta: float, alive: Array, foes: Array) -> void:
	for f in foes:
		if not _live(f):
			continue
		var st: Dictionary = f.get_meta("cst", {})
		for k in st.keys():
			var s: Dictionary = st[k]
			s["t"] -= delta
			if float(s["dps"]) > 0.0:
				s["acc"] += delta
				if s["acc"] >= 1.0 and _live(f):
					s["acc"] -= 1.0
					var by: Dictionary = alive[0] if not alive.is_empty() else {}
					if not by.is_empty():
						d._strike(by, f, float(s["dps"]), false, "burn")
			if s["t"] <= 0.0:
				st.erase(k)
	_bosses(delta, alive, foes)
	_ui_t -= delta
	if _ui_t > 0.0:
		return
	_ui_t = 0.2
	for f in foes:
		if _live(f):
			var names: Array = (f.get_meta("cst", {}) as Dictionary).keys()
			if f.enraged:
				names.append("enraged")
			_show(f, names, f._height() + 0.9, clampf(f._height() * 0.45, 0.6, 2.4))
	for m in alive:
		var names: Array = (m.get("st", {}) as Dictionary).keys()
		if float(m.get("venom", 0.0)) > 0.0:
			names.append("poison")
		if float(m.get("slow", 0.0)) > 0.0:
			names.append("slow")
		if float(m.get("hot_t", 0.0)) > 0.0:
			names.append("regen")
		_show(m["body"], names, 3.1, 0.75)

## after the fight or the floor: take every ring down
func clear() -> void:
	for mk in _marks:
		if is_instance_valid(mk):
			mk.queue_free()
	_marks.clear()
	for s in _slams:
		if is_instance_valid(s["node"]):
			s["node"].queue_free()
	_slams.clear()
	_threat.clear()
	_boss_t.clear()
