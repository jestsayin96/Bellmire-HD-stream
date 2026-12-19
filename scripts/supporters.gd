extends Node
## Master prompt 2, Phase B (18 Dec): bit Power-ups, the community goal, subscriber events and the channel-point
## extras. Everything bought is SEEN on screen with the buyer's name. Nothing sells gold or experience, nothing is
## random for bits. All of it lives in user://supporters.json, which the world reset does not touch.
##
## Twitch gives no way to refund a Power-up, so a perk that cannot happen at once is HELD and happens later.

const FILE := "user://supporters.json"
const SEASON_DAYS := 30.0
const GOAL_BITS := 7500
const AURA_S := 600.0
const WEATHER_S := 600.0

## the Power-up's TITLE on Twitch (made by hand) -> [key, suggested bits, takes typed text]
const POWERUPS := {
	"bellmire: bless a hero": ["bless", 100, false],
	"bellmire: name a tavern drink": ["drink", 100, true],
	"bellmire: coloured nameplate": ["nameplate", 100, true],
	"bellmire: plaque in the hall": ["plaque", 200, false],
	"bellmire: town crier": ["crier", 200, true],
	"bellmire: hero crown": ["crown", 200, false],
	"bellmire: choose the weather": ["weather", 300, true],
	"bellmire: phoenix feather": ["phoenix", 300, false],
	"bellmire: name the arena beast": ["boss", 300, true],
	"bellmire: hero frame": ["frame", 300, false],
	"bellmire: choose the next lord": ["lord", 500, true],
	"bellmire: festival theme": ["theme", 500, true],
	"bellmire: lord of the manor": ["manor", 5000, false],
	"bellmire: statue in the square": ["statue", 2000, false],
	"bellmire: season keepsake": ["season", 750, false],
	"bellmire: adoption voucher (uncommon)": ["voucher_uncommon", 500, true],
	"bellmire: adoption voucher (rare)": ["voucher_rare", 1500, true],
	"bellmire: adoption voucher (legendary)": ["voucher_legendary", 5000, true],
}
const COLOURS := {"gold": Color(1.0, 0.82, 0.3), "red": Color(1.0, 0.35, 0.3), "blue": Color(0.45, 0.65, 1.0),
		"green": Color(0.5, 0.95, 0.45), "purple": Color(0.75, 0.5, 1.0), "white": Color(1, 1, 1), "pink": Color(1.0, 0.6, 0.8), "teal": Color(0.35, 0.9, 0.85)}
const THEMES := {"harvest": [Color(1.0, 0.65, 0.15), Color(0.75, 0.35, 0.1)], "winter": [Color(0.75, 0.88, 1.0), Color(1, 1, 1)],
		"masked": [Color(0.75, 0.45, 1.0), Color(1.0, 0.8, 0.35)]}
const BLOCKED := ["nigg", "fag", "retard", "rape", "cunt", "fuck", "shit", "bitch", "whore", "slut", "dick", "cock", "pussy",
		"penis", "vagina", "porn", "sex", "nazi", "hitler", "kike", "spic", "chink", "tranny", "kys", "killyourself", "suicide",
		"asshole", "bastard", "wank", "cum", "dildo", "molest", "pedo"]
const CHAPTERS := [
	["The bell at the ford has no clapper, and yet it rang last night.", "I went to look. There were wet footprints going UP the tower.", "Come back next month. I mean to follow them."],
	["The footprints end at a loose board. Under it, a key as long as my arm.", "The miller says it opens nothing. The miller would not meet my eye.", "Next month I try the old mill."],
	["The key turns in the mill's back wall. There is a stair behind the flour.", "Somebody has been eating down there, and keeping a ledger.", "Your name is in it. Next month I will tell you why."],
	["The ledger is a list of who kept Bellmire's lamps lit in the bad years.", "That is why you are in it.", "Keep the lamps, friend. The bell knows its own."],
]
const JOKES := ["Why did the knight take up gardening? He heard there were bulbs that needed no oil.", "A goblin walked into my tavern. Twice. Low beam, short memory.",
		"I asked the smith for a joke. He said my sword was one.", "The necromancer's party was lovely. Everybody came back.",
		"I'd tell you about the well, but it's too deep for you.", "My ranger friend never gets lost. He just explores on purpose."]
const TUNES := {"reel": "the Miller's Reel", "lament": "the Ford Lament", "march": "the Gate March", "lullaby": "the Lamp Lullaby", "jig": "the Jester's Jig"}

const Fit := preload("res://scripts/fit_flag.gd")
const Wardrobe := preload("res://scripts/wardrobe.gd")
var town: Node
var data := {"v": 1, "people": {}, "plaques": [], "drinks": [], "goal": 0, "boss_name": "", "lord": "", "crier": [], "candles": [],
		"held": [], "feast_month": ""}
var done: Array = []            # [key, uid] of every perk that happened (tests)
var _nodes := {}                # name -> the things built for it
var _auras := {}                # uid -> seconds left
var _tick := 0.0
var _crier_t := 0.0
var _hour := -1
var _rng := RandomNumberGenerator.new()

func setup(t: Node) -> void:
	town = t
	_rng.randomize()
	if FileAccess.file_exists(FILE):
		var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
		if d is Dictionary:
			for k in d:
				data[k] = d[k]
	_hour = int(Time.get_datetime_dict_from_system()["hour"])
	for uid in data["people"]:
		for k in (data["people"][uid].get("wardrobe", []) as Array):
			if String(k).begins_with("season_circlet_"):
				_define_season(int(String(k).trim_prefix("season_circlet_")))
	_plaque_wall()
	_statues()
	_stall()
	_tower()
	_shrine()
	_menu_board()

func save() -> void:
	if not bool(town.get("persist")):
		return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))

static func month() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d" % [d["year"], d["month"]]

static func _now() -> float:
	return Time.get_unix_time_from_system()

## typed words that will be shown on screen: stripped, capped, and refused outright if they are foul or a link
static func clean(text: String, cap := 60) -> String:
	var out := ""
	for ch in text.strip_edges():
		var c := ch.unicode_at(0)
		if c >= 32 and not ch in ["<", ">", "{", "}", "[", "]", "\\", "|"]:
			out += ch
	out = out.left(cap).strip_edges()
	var flat := out.to_lower()
	if flat.contains("http") or flat.contains("www.") or flat.contains(".com") or flat.contains(".gg"):
		return ""
	for pair in [["0", "o"], ["1", "i"], ["3", "e"], ["4", "a"], ["5", "s"], ["7", "t"], ["@", "a"], ["$", "s"], ["!", "i"]]:
		flat = flat.replace(pair[0], pair[1])
	var words := flat.split(" ", false)
	var joined := ""
	for w in words:
		var letters := ""
		for ch in w:
			if ch >= "a" and ch <= "z":
				letters += ch
		for b in BLOCKED:
			# short words must stand alone ("cum" is inside "circumstance"); long ones may hide anywhere
			if letters == b or (b.length() >= 5 and letters.contains(b)):
				return ""
		joined += letters if letters.length() == 1 else " "
	for b in BLOCKED:       # f u c k
		if b.length() >= 4 and joined.contains(b):
			return ""
	return out

func person(uid: String, who := "") -> Dictionary:
	var p: Dictionary = data["people"].get(uid, {})
	if p.is_empty():
		p = {"name": "", "bits": 0, "months": 0, "tier": 0, "gifts": 0, "cheered": false, "subbed": false, "perks": {}, "rewards": []}
		data["people"][uid] = p
	if who != "":
		p["name"] = clean(who, 25)
	return p

func _grant(p: Dictionary, what: String) -> void:
	if not (p["rewards"] as Array).has(what):
		(p["rewards"] as Array).append(what)

func _say(text: String, kind := "follow", secs := 6.0) -> void:
	town._set_twitch_banner(text, kind, secs)
	town.chronicle_line(text, "town", [])

func _body(uid: String) -> Node3D:
	if not town.heroes.has(uid) and not town.roster.get_hero(uid).is_empty():
		town._raise(uid)
	return town.heroes.get(uid)

func _spot(near: Vector3, r := 2.0) -> Vector3:
	for ring in range(0, 14):
		for k in range(1 if ring == 0 else 10):
			var a := TAU * float(k) / 10.0 + float(ring) * 0.3
			var q := near + Vector3(cos(a), 0, sin(a)) * float(ring) * 2.0
			if bool(town.is_clear(q, r)):
				q.y = town.height_at(q.x, q.z)
				return q
	near.y = town.height_at(near.x, near.z)
	return near

func _npc(role: String, at: Vector3, secs: float) -> Townsfolk:
	var v: Townsfolk = town._folk(role, "Rogue.glb" if role != "priest" else "Mage.glb", Color.from_hsv(_rng.randf(), 0.35, 0.9), _rng)
	v.position = _spot(at, 0.8)
	v.stay = true
	town.add_child(v)
	v.create_tween().tween_callback(v.queue_free).set_delay(secs)
	return v

func _speak(who: Node, line: String, after: float) -> void:
	var tw := who.create_tween()
	tw.tween_interval(maxf(0.1, after))
	tw.tween_callback(func() -> void: who.say_once(line, true))

func _label(parent: Node3D, text: String, y: float, col := Color(1.0, 0.92, 0.65), size := 40) -> Label3D:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = size
	lb.pixel_size = 0.007
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = col
	lb.outline_size = 10
	lb.position = Vector3(0, y, 0)
	parent.add_child(lb)
	return lb

func _box(parent: Node3D, size: Vector3, at: Vector3, col: Color, glow := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.85
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = glow
	mi.material_override = m
	mi.position = at
	parent.add_child(mi)
	return mi

func _fresh(name: String, at: Vector3) -> Node3D:
	if _nodes.has(name) and is_instance_valid(_nodes[name]):
		(_nodes[name] as Node).queue_free()
	var n := Node3D.new()
	n.position = at
	town.add_child(n)
	_nodes[name] = n
	return n

func _anchor(name: String, key: String, off: Vector3) -> Vector3:
	if not data.has("at_" + name):
		# clear ground, and not on top of another of these
		var taken: Array = []
		for k in data:
			if String(k).begins_with("at_"):
				taken.append(Vector3(float(data[k][0]), float(data[k][1]), float(data[k][2])))
		var p := Vector3.ZERO
		for i in 12:
			p = _spot(town.director_pos(key) + off + Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * float(i) * 1.6, 2.2)
			if taken.all(func(q): return q.distance_to(p) > 5.0):
				break
		data["at_" + name] = [p.x, p.y, p.z]
	var a: Array = data["at_" + name]
	return Vector3(float(a[0]), float(a[1]), float(a[2]))

# ------------------------------------------------------------------ bits

## every bit spent counts toward the landmark (cheers and Power-ups alike); the first cheer earns a card frame
func add_bits(uid: String, who: String, bits: int) -> void:
	if bits <= 0:
		return
	var was := int(data["goal"])
	data["goal"] = was + bits
	if uid != "":
		var p := person(uid, who)
		p["bits"] = int(p["bits"]) + bits
		if not bool(p["cheered"]):
			p["cheered"] = true
			_grant(p, "frame:first-cheer")
	if int(data["goal"]) * 4 / GOAL_BITS != was * 4 / GOAL_BITS:
		_tower()
		if was < GOAL_BITS and int(data["goal"]) >= GOAL_BITS:
			_say("The Bellmire bell tower is finished. Thank you, all of you.", "cheer", 10.0)
			town._festival_fireworks(3)
		elif int(data["goal"]) < GOAL_BITS:
			_say("The bell tower rises: %d of %d." % [int(data["goal"]), GOAL_BITS], "cheer", 6.0)
	save()

## true when the title is one of ours; false leaves it to the old town-wide tier
func powerup(title: String, uid: String, who: String, input: String) -> bool:
	var row: Array = POWERUPS.get(title.strip_edges().to_lower(), [])
	if row.is_empty():
		return false
	if not perk(String(row[0]), uid, who, input):
		(data["held"] as Array).append({"key": row[0], "uid": uid, "who": who, "input": input, "t": _now()})
		_say("%s's %s is held until it can happen." % [who, title.trim_prefix("Bellmire: ")], "cheer")
		save()
	return true

## do the perk now; false = not possible yet (it is held and tried again)
func perk(key: String, uid: String, who: String, input: String) -> bool:
	var nm := clean(who, 25)
	if nm == "":
		nm = "A friend of Bellmire"
	var words := clean(input, 60)
	var p := person(uid, who) if uid != "" else {"perks": {}, "rewards": []}
	var until := _now() + SEASON_DAYS * 86400.0
	match key:
		"bless":
			var b := _body(uid)
			if b == null or not b.visible:
				return false
			_auras[uid] = AURA_S
			_aura(b)
			_say("%s is blessed: a golden light goes with them." % nm, "cheer")
		"drink":
			var drink := words if words != "" else "%s's Own" % nm
			(data["drinks"] as Array).push_front({"drink": drink.left(30), "by": nm, "until": until})
			(data["drinks"] as Array).resize(mini((data["drinks"] as Array).size(), 8))
			_menu_board()
			_say("New at the tavern: %s, named by %s." % [drink.left(30), nm], "cheer")
		"nameplate":
			var colour := input.strip_edges().to_lower()
			p["perks"]["nameplate"] = {"colour": colour if COLOURS.has(colour) else "gold", "until": until}
			_say("%s's name shines in %s for a season." % [nm, p["perks"]["nameplate"]["colour"]], "cheer")
		"crown", "frame":
			p["perks"][key] = {"until": until}
			_say("%s wears %s for a season." % [nm, "a crown" if key == "crown" else "a golden frame"], "cheer")
		"plaque":
			(data["plaques"] as Array).append({"name": nm, "until": until})
			_plaque_wall()
			_say("A plaque for %s goes up in the hall." % nm, "cheer")
		"crier":
			(data["crier"] as Array).append({"by": nm, "text": words if words != "" else "Long live Bellmire!"})
		"weather":
			var w := input.strip_edges().to_lower()
			w = {"sun": "clear", "sunny": "clear", "clear": "clear", "rain": "rain", "snow": "snow", "fog": "fog", "mist": "fog"}.get(w.split(" ")[0] if w != "" else "", "snow")
			if town.daylight == null:
				return false
			town.daylight.set_weather(w, true)
			town.daylight._wx_t = WEATHER_S
			_say("%s chooses the weather: %s." % [nm, "sun" if w == "clear" else w], "cheer")
		"phoenix":
			if not _phoenix(uid, nm):
				return false
		"boss":
			var boss := words.left(30)
			if boss == "":
				boss = "%s's Terror" % nm
			if town.rally != null and bool(town.rally.get("active")):
				town.rally.boss_name = boss
				town.rally._show_boss()
			else:
				data["boss_name"] = boss
			_say("%s names the next beast of the arena: %s." % [nm, boss], "cheer")
			Soundtrack.say("rally_boss_name_taunt", 0.5)
		"lord":
			var want := input.strip_edges().to_lower()
			var pick := ""
			for k in Bestiary.BOSS_DEFS:
				var title := String(Bestiary.BOSS_DEFS[k].get("title", k)).to_lower()
				if want != "" and (title.contains(want) or String(k).replace("_", " ").contains(want)):
					pick = k
					break
			if pick == "":
				pick = "hollow_king"
			data["lord"] = pick
			Bestiary.pending_pick = pick
			_say("%s chooses the next lord below: %s." % [nm, String(Bestiary.BOSS_DEFS[pick].get("title", pick))], "cheer")
		"theme":
			var t := input.strip_edges().to_lower()
			var theme := "harvest"
			if t.contains("winter") or t.contains("snow"):
				theme = "winter"
			elif t.contains("mask") or t.contains("ball"):
				theme = "masked"
			festival(theme, nm)
		"manor":
			p["perks"]["manor"] = {"until": until}
			_grant(p, "title:Lord of the Manor")
			town.point_shows.on_sub(who)            # their banner by the hall
			_manor(nm)
			_say("All hail %s, Lord of the Manor!" % nm, "cheer", 10.0)
			town._festival_fireworks(2)
		"statue":
			var h: Dictionary = town.roster.get_hero(uid)
			if h.is_empty():
				return false
			var list: Array = data.get("statues", [])
			list.append({"uid": uid, "name": nm, "class": String(h["class"]), "female": String(h.get("gender", "")) == "female"})
			data["statues"] = list
			_statues()
			_say("A statue of %s's hero is raised in the square. It will stand." % nm, "cheer", 10.0)
			Soundtrack.say("chief_statue_unveil", 0.5)
			Soundtrack.cue("statue_unveil")
		"season":
			if uid == "" or town.roster.get_hero(uid).is_empty():
				return false
			var keep := season_key()
			give(uid, who, keep)
			_say("%s takes this season's keepsake." % nm, "cheer")
		"voucher_uncommon", "voucher_rare", "voucher_legendary":
			var tier := key.trim_prefix("voucher_")
			p["vouchers"] = (p.get("vouchers", []) as Array) + [tier]
			# the animal typed with the Power-up is taken at once; if none (or not of this tier), the voucher waits
			var want := input.to_lower()
			for kind in town.menagerie.ADOPT:
				var row: Dictionary = town.menagerie.ADOPT[kind]
				if row["tier"] == tier and (want.contains(kind) or want.contains(String(row["title"]).to_lower().get_slice(" ", 0))):
					if choose(uid, "adopt", kind) != "":
						break
			if (p.get("vouchers", []) as Array).has(tier):
				_say("%s holds an adoption voucher (%s): choose your animal on the hub." % [nm, tier], "cheer")
		_:
			return false
	done.append([key, uid])
	print("[PERK] ", key, " ", uid, " ", nm)
	save()
	return true

func _phoenix(uid: String, nm: String) -> bool:
	var r: Roster = town.roster
	var h: Dictionary = r.get_hero(uid)
	if h.is_empty():
		return false
	var back := 0
	for bag: Dictionary in r.bags.duplicate():
		if String(bag.get("owner", "")) == uid and not r.reclaim_bag(uid, String(bag.get("id", ""))).is_empty():
			back += 1
	var rose := not bool(h.get("alive", true))
	if rose:
		h["alive"] = true
		r.changed.emit(uid)
	if back == 0 and not rose:
		return false            # nothing lost yet: the feather waits for the fall
	var b := _body(uid)
	if b != null:
		town.point_shows._fx("fire_aura", b.global_position, 1.6)
	_say("A phoenix feather burns for %s: what was lost comes back." % nm, "cheer")
	Soundtrack.say("healer_phoenix", 0.5)
	Soundtrack.cue("phoenix_revive")
	return true

func _aura(b: Node3D) -> void:
	if b.get_node_or_null("blessing") != null:
		return
	var n := Node3D.new()
	n.name = "blessing"
	b.add_child(n)
	var lt := OmniLight3D.new()
	lt.light_color = Color(1.0, 0.82, 0.3)
	lt.light_energy = 2.2
	lt.omni_range = 4.5
	lt.position = Vector3(0, 1.4, 0)
	n.add_child(lt)
	var p := CPUParticles3D.new()
	p.mesh = town._spark_mesh()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.85, 0.3)
	p.material_override = m
	p.amount = 40
	p.lifetime = 1.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_radius = 0.7
	p.emission_ring_inner_radius = 0.6
	p.emission_ring_height = 0.1
	p.gravity = Vector3(0, 0.8, 0)
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.1
	n.add_child(p)

## coloured name, crown: kept on the body while the season lasts
func _flair(uid: String, p: Dictionary) -> void:
	var b: Node3D = town.heroes.get(uid)
	if b == null:
		return
	var perks: Dictionary = p.get("perks", {})
	var now := _now()
	var title := ""
	for t in (p.get("rewards", []) as Array):
		if String(t).begins_with("title:"):
			title = String(t).trim_prefix("title:")
	var ht: Dictionary = perks.get("hero_title", {})
	if float(ht.get("until", 0.0)) > now:
		title = String(ht.get("text", title))
	var plate: Dictionary = perks.get("nameplate", {})
	var col: Color = COLOURS.get(String(plate.get("colour", "")), Color(1.0, 0.92, 0.65)) if float(plate.get("until", 0.0)) > now else Color(1.0, 0.92, 0.65)
	var show: bool = title != "" or float(plate.get("until", 0.0)) > now
	var want := (String(p.get("name", "")) + ("\n" + title if title != "" else "")) if show else ""
	var lb := b.get_node_or_null("supporter_tag") as Label3D
	if want == "":
		if lb != null:
			lb.queue_free()
	else:
		if lb == null:
			lb = _label(b, want, 2.75, col, 36)
			lb.name = "supporter_tag"
		lb.text = want
		lb.modulate = col
	var crowned: bool = float((perks.get("crown", {}) as Dictionary).get("until", 0.0)) > now
	var crown := b.get_node_or_null("supporter_crown")
	if crowned and crown == null:
		var c := Node3D.new()
		c.name = "supporter_crown"
		b.add_child(c)
		c.position = Vector3(0, 2.38, 0)
		for i in 7:
			var a := TAU * float(i) / 7.0
			_box(c, Vector3(0.07, 0.14 if i % 2 == 0 else 0.09, 0.07), Vector3(sin(a) * 0.17, 0.05, cos(a) * 0.17), Color(1.0, 0.8, 0.2), 1.2)
	elif not crowned and crown != null:
		crown.queue_free()

# ------------------------------------------------------------------ what stands in the town
func _plaque_wall() -> void:
	var now := _now()
	data["plaques"] = (data["plaques"] as Array).filter(func(s): return float(s.get("until", 0.0)) > now)
	if (data["plaques"] as Array).is_empty():
		return
	var n := _fresh("plaques", _anchor("plaques", "guild_hall", Vector3(-9, 0, 6)))
	_box(n, Vector3(4.2, 2.3, 0.2), Vector3(0, 1.35, 0), Color(0.34, 0.22, 0.12))
	_box(n, Vector3(4.5, 0.18, 0.35), Vector3(0, 2.6, 0), Color(0.22, 0.14, 0.08))
	_label(n, "THE HALL'S FRIENDS", 2.95, Color(1.0, 0.85, 0.4), 44)
	var i := 0
	for s in (data["plaques"] as Array).slice(-12):
		var at := Vector3(-1.35 + 1.35 * float(i % 3), 2.15 - 0.45 * float(i / 3), 0.13)
		_box(n, Vector3(1.2, 0.34, 0.06), at, Color(0.78, 0.62, 0.25))
		var lb := _label(n, String(s["name"]).left(14), 0.0, Color(0.15, 0.1, 0.05), 24)
		lb.outline_size = 0
		lb.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		lb.position = at + Vector3(0, 0, 0.05)
		i += 1

## the community goal: a bell tower that rises a storey at each quarter and chimes on the hour when whole
func _tower() -> void:
	var stage := clampi(int(data["goal"]) * 4 / GOAL_BITS, 0, 4)
	var n := _fresh("tower", _anchor("tower", "guild_hall", Vector3(12, 0, -8)))
	var stone := Color(0.55, 0.52, 0.47)
	_box(n, Vector3(3.6, 0.5, 3.6), Vector3(0, 0.25, 0), stone.darkened(0.2))
	for s in mini(stage, 3):
		var w := 2.8 - 0.35 * float(s)
		_box(n, Vector3(w, 2.4, w), Vector3(0, 1.7 + 2.4 * float(s), 0), stone.lightened(0.05 * s))
		_box(n, Vector3(w + 0.3, 0.2, w + 0.3), Vector3(0, 2.95 + 2.4 * float(s), 0), stone.darkened(0.25))
	if stage >= 4:
		for x in [-0.8, 0.8]:
			for z in [-0.8, 0.8]:
				_box(n, Vector3(0.2, 1.5, 0.2), Vector3(x, 8.45, z), stone)
		_box(n, Vector3(0.9, 0.9, 0.9), Vector3(0, 8.4, 0), Color(0.85, 0.62, 0.2), 0.5)
		var roof := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.0
		pm.bottom_radius = 1.7
		pm.height = 2.0
		pm.radial_segments = 4
		roof.mesh = pm
		var rm := StandardMaterial3D.new()
		rm.albedo_color = Color(0.45, 0.16, 0.12)
		roof.material_override = rm
		roof.position = Vector3(0, 10.2, 0)
		roof.rotation.y = PI * 0.25
		n.add_child(roof)
	var top: float = 1.6 + [0.0, 2.4, 4.8, 7.2, 10.2][stage]
	_label(n, "THE BELL TOWER\n%d / %d bits" % [mini(int(data["goal"]), GOAL_BITS), GOAL_BITS] if stage < 4
			else "THE BELL TOWER\nraised by the friends of Bellmire", top, Color(1.0, 0.88, 0.45), 48)

func _shrine() -> void:
	var now := _now()
	data["candles"] = (data["candles"] as Array).filter(func(s): return float(s.get("until", 0.0)) > now)
	var lit := (data["candles"] as Array).size()
	if lit == 0:
		return
	var n := _fresh("shrine", _anchor("shrine", "market", Vector3(-12, 0, -9)))
	_box(n, Vector3(2.4, 0.8, 1.2), Vector3(0, 0.4, 0), Color(0.6, 0.58, 0.54))
	_box(n, Vector3(0.3, 1.5, 0.2), Vector3(0, 1.55, -0.45), Color(0.45, 0.43, 0.40))
	for i in mini(lit, 24):
		var at := Vector3(-1.0 + 0.28 * float(i % 8), 0.95, 0.35 - 0.3 * float(i / 8))
		_box(n, Vector3(0.07, 0.22, 0.07), at, Color(0.92, 0.89, 0.78))
		_box(n, Vector3(0.04, 0.07, 0.04), at + Vector3(0, 0.15, 0), Color(1.0, 0.7, 0.2), 3.0)
	var lt := OmniLight3D.new()          # the more candles, the brighter the shrine
	lt.light_color = Color(1.0, 0.68, 0.3)
	lt.light_energy = 0.6 + 0.22 * float(mini(lit, 24))
	lt.omni_range = 5.0 + 0.3 * float(mini(lit, 24))
	lt.position = Vector3(0, 1.8, 0.3)
	n.add_child(lt)
	_label(n, "%d candle%s - the last lit by %s" % [lit, "" if lit == 1 else "s", String((data["candles"] as Array)[-1]["name"])], 2.7, Color(1.0, 0.85, 0.5), 34)

func _menu_board() -> void:
	var now := _now()
	data["drinks"] = (data["drinks"] as Array).filter(func(s): return float(s.get("until", 0.0)) > now)
	if (data["drinks"] as Array).is_empty():
		return
	var n := _fresh("menu", _anchor("menu", "tavern", Vector3(3, 0, 4)))
	_box(n, Vector3(0.14, 2.0, 0.14), Vector3(0, 1.0, 0), Color(0.3, 0.2, 0.1))
	_box(n, Vector3(2.2, 1.3, 0.1), Vector3(0, 2.2, 0), Color(0.16, 0.14, 0.12))
	var text := "TODAY'S POURS"
	for d in (data["drinks"] as Array).slice(0, 4):
		text += "\n%s  (%s)" % [d["drink"], d["by"]]
	var lb := _label(n, text, 2.2, Color(0.95, 0.92, 0.8), 30)
	lb.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lb.position.z = 0.09      # on the board's face, not inside it

func _manor(nm: String) -> void:
	var n := _fresh("manor_" + nm, _anchor("manor", "guild_hall", Vector3(5, 0, 7)))
	_box(n, Vector3(1.1, 0.5, 1.0), Vector3(0, 0.25, 0), Color(0.32, 0.18, 0.1))
	_box(n, Vector3(1.1, 1.7, 0.18), Vector3(0, 1.35, -0.45), Color(0.32, 0.18, 0.1))
	_box(n, Vector3(0.8, 1.2, 0.06), Vector3(0, 1.4, -0.34), Color(0.55, 0.08, 0.1))
	for x in [-0.55, 0.55]:
		_box(n, Vector3(0.14, 0.4, 0.14), Vector3(x, 2.35, -0.45), Color(1.0, 0.8, 0.25), 0.8)
	_label(n, "Seat of %s\nLord of the Manor" % nm, 2.9, Color(1.0, 0.85, 0.4), 36)

## a themed festival: the usual revels plus lanterns in the theme's colours, and its own dressing
func festival(theme: String, nm: String) -> void:
	town.start_festival("gift", [nm], nm)
	var cols: Array = THEMES[theme]
	var n := _fresh("theme", town._market_pos)
	for i in 36:
		var a := TAU * float(i) / 36.0
		var r := 9.0 + 3.0 * float(i % 2)
		var at := Vector3(cos(a) * r, 0, sin(a) * r)
		at.y = town.height_at(town._market_pos.x + at.x, town._market_pos.z + at.z) - town._market_pos.y
		_box(n, Vector3(0.08, 2.6, 0.08), at + Vector3(0, 1.3, 0), Color(0.25, 0.18, 0.1))
		_box(n, Vector3(0.4, 0.5, 0.4), at + Vector3(0, 2.75, 0), cols[i % 2], 1.6)
		if theme == "harvest" and i % 3 == 0:
			_box(n, Vector3(1.1, 0.6, 0.7), at * 0.82 + Vector3(0, 0.3, 0), Color(0.85, 0.68, 0.25))
			_box(n, Vector3(0.5, 0.4, 0.5), at * 0.82 + Vector3(0.1, 0.8, 0), Color(0.95, 0.5, 0.08))
	if theme == "winter" and town.daylight != null:
		town.daylight.set_weather("snow", true)
		town.daylight._wx_t = 240.0
	if theme == "masked":
		for p in town.people:
			if is_instance_valid(p) and p is Townsfolk and p.visible and p.global_position.distance_to(town._market_pos) < 18.0 and p.get_node_or_null("mask") == null:
				var mask := _box(p, Vector3(0.3, 0.09, 0.06), Vector3(0, 1.82, 0.17), cols[_rng.randi() % 2], 0.8)
				mask.name = "mask"
				mask.create_tween().tween_callback(mask.queue_free).set_delay(240.0)
	n.create_tween().tween_callback(n.queue_free).set_delay(240.0)
	_say("%s calls a %s!" % [nm, {"harvest": "Harvest Festival", "winter": "Winter Feast", "masked": "Masked Ball"}[theme]], "cheer", 8.0)

# ------------------------------------------------------------------ subscribers
func on_sub(uid: String, who: String, tier: int) -> void:
	var p := person(uid, who)
	p["tier"] = tier
	p["months"] = maxi(int(p["months"]), 1)
	if not bool(p["subbed"]):
		p["subbed"] = true
		_grant(p, "frame:first-sub")
	_chapter(uid, p)
	save()

## the crier reads their months and message, and a little parade follows him round the square
func on_resub(uid: String, who: String, months: int, tier: int, message: String) -> void:
	Soundtrack.piece("resub")
	Soundtrack.say("crier_resub_intro", 1.0)
	var p := person(uid, who)
	p["tier"] = tier
	p["months"] = maxi(months, int(p["months"]))
	p["subbed"] = true
	var words := clean(message, 90)
	(data["crier"] as Array).append({"by": "", "text": "%s has kept the lamps %d months!" % [p["name"], int(p["months"])] + (" They say: %s" % words if words != "" else "")})
	for i in 8:
		var v := _npc("peasant" if i % 3 else "guard", town._market_pos + Vector3(-9.0 + 1.6 * float(i), 0, 7.0), 45.0)
		v.stay = false
		v._route = town.route(v.position, town.keep_walkable(town._market_pos + Vector3(9.0 + 1.6 * float(i), 0, -7.0)))
		if i == 0:
			_speak(v, "Make way for %s!" % p["name"], 2.0)
	town._festival_fireworks(1)
	_chapter(uid, p)
	save()

func on_gift(uid: String, who: String, count: int) -> void:
	if uid != "":
		var p := person(uid, who)
		p["gifts"] = int(p["gifts"]) + count
		_grant(p, "title:Patron")
		for row in [[5, "frame:patron"], [10, "plaque"], [25, "title:Great Patron"]]:
			if int(p["gifts"]) >= int(row[0]):
				_grant(p, String(row[1]))
		if int(p["gifts"]) >= 10 and not (data["plaques"] as Array).any(func(s): return s["name"] == p["name"]):
			(data["plaques"] as Array).append({"name": p["name"], "until": _now() + 365.0 * 86400.0})
			_plaque_wall()
		_say("%s the Patron: %d gift%s to the guild." % [p["name"], int(p["gifts"]), "" if int(p["gifts"]) == 1 else "s"], "subscribe", 8.0)
	if count >= 5:
		festival("harvest", clean(who, 25) if who != "" else "A secret friend")
	save()

## once a month each: the next piece of the story, told to them in the square
func _chapter(uid: String, p: Dictionary) -> void:
	if String(p.get("chapter_month", "")) == month():
		return
	var i := int(p.get("chapter", 0))
	p["chapter_month"] = month()
	p["chapter"] = i + 1
	var teller := _npc("priest", town._market_pos + Vector3(-4.0, 0, -5.0), 40.0)
	_label(teller, "a story for %s" % p["name"], 2.5, Color(0.85, 0.8, 1.0), 30)
	var lines: Array = CHAPTERS[i % CHAPTERS.size()]
	for k in lines.size():
		_speak(teller, String(lines[k]), 3.0 + 9.0 * float(k))
	_grant(p, "story:chapter %d" % (i % CHAPTERS.size() + 1))

## the monthly Sub Feast: a high table in the square, seated by tier
func feast() -> void:
	var subs: Array = []
	for uid in data["people"]:
		var p: Dictionary = data["people"][uid]
		if bool(p.get("subbed", false)) and String(p.get("name", "")) != "":
			subs.append(p)
	if subs.is_empty():
		return
	subs.sort_custom(func(a, b): return [int(a["tier"]), int(a["months"])] > [int(b["tier"]), int(b["months"])])
	data["feast_month"] = month()
	var n := _fresh("feast", _spot(town._market_pos + Vector3(0, 0, -8.0), 3.0))
	var seats := mini(subs.size(), 10)
	_box(n, Vector3(1.3 * seats + 0.8, 0.12, 1.1), Vector3(0, 0.85, 0), Color(0.42, 0.28, 0.15))
	_box(n, Vector3(1.3 * seats + 0.9, 0.05, 0.5), Vector3(0, 0.93, 0), Color(0.6, 0.08, 0.1))
	for i in seats:
		var x := -0.65 * float(seats - 1) + 1.3 * float(i)
		_box(n, Vector3(0.5, 0.18, 0.35), Vector3(x, 1.02, 0.15), Color(0.8, 0.55, 0.25))
		_box(n, Vector3(0.6, 0.45, 0.45), Vector3(x, 0.23, -0.85), Color(0.3, 0.2, 0.1))
		_label(n, "%s\n%s" % [subs[i]["name"], ["guest", "Tier 1", "Tier 2", "Tier 3"][clampi(int(subs[i]["tier"]), 0, 3)]], 1.75 + 0.3 * float(i % 2), Color(1.0, 0.9, 0.6), 28).position.x = x
	_label(n, "THE SUB FEAST", 3.0, Color(1.0, 0.85, 0.4), 52)
	n.create_tween().tween_callback(n.queue_free).set_delay(600.0)
	_say("The monthly Sub Feast is laid in the square.", "subscribe", 8.0)
	save()

## the hub's choice on a perk already owned; "" = not theirs, or words that cannot be shown
func choose(uid: String, what: String, value: String) -> String:
	var p: Dictionary = data["people"].get(uid, {})
	if what == "active":
		return town.menagerie.set_active(uid, value.to_lower())
	if what == "adopt":
		var kind := value.to_lower().get_slice(" ", 0)
		var row: Dictionary = town.menagerie.ADOPT.get(kind, {})
		var held: Array = p.get("vouchers", [])
		if row.is_empty() or not held.has(row["tier"]):
			return ""
		var line: String = town.menagerie.adopt(uid, String(p.get("name", "")), kind, value.substr(kind.length()))
		if line != "":
			held.erase(row["tier"])
			save()
		return line
	var own: Dictionary = (p.get("perks", {}) as Dictionary).get(what, {})
	if float(own.get("until", 0.0)) <= _now():
		return ""
	if what == "nameplate" and COLOURS.has(value.to_lower()):
		own["colour"] = value.to_lower()
	elif what == "hero_title" and clean(value, 24) != "":
		own["text"] = clean(value, 24)
	else:
		return ""
	save()
	return "Changed."

# ------------------------------------------------------------------ Phase D: things that are worn
## what may be handed out: cosmetics that are worn, pass the fit test and are not this season's exclusive
func sellable() -> Array:
	var out: Array = []
	var all: Dictionary = Roster.items().get("cosmetics", {})
	for key in all:
		var it = all[key]
		if it is Dictionary and String(it.get("kind", "")) in ["hat", "banner"] and Fit.ok(key, it):
			out.append(key)
	out.sort()
	return out

func unowned(uid: String) -> Array:
	var have: Array = town.roster.get_hero(uid).get("owned", [])
	return sellable().filter(func(k): return not have.has(k))

## given for points or bits: owned and worn, and remembered here so a world reset gives it back
func give(uid: String, who: String, key: String) -> void:
	var p := person(uid, who)
	var w: Array = p.get("wardrobe", [])
	if not w.has(key):
		w.append(key)
	p["wardrobe"] = w
	p["wearing"] = key
	_restore(uid, p)
	var h: Dictionary = town.roster.get_hero(uid)
	var it := Roster.item(key)
	if not h.is_empty() and not it.is_empty():
		var cos: Dictionary = h.get("cos", {})
		cos[String(it.get("kind", "hat"))] = key
		h["cos"] = cos
		town.roster.changed.emit(uid)
		if town.heroes.has(uid):
			town.heroes[uid].refresh()
	save()

func _restore(uid: String, p: Dictionary) -> void:
	var h: Dictionary = town.roster.get_hero(uid)
	var w: Array = p.get("wardrobe", [])
	if h.is_empty() or w.is_empty():
		return
	var owned: Array = h.get("owned", [])
	var missing := w.filter(func(k): return not owned.has(k))
	if missing.is_empty():
		return
	h["owned"] = owned + missing
	var key := String(p.get("wearing", ""))
	var it := Roster.item(key)
	if not it.is_empty():
		var cos: Dictionary = h.get("cos", {})
		cos[String(it.get("kind", "hat"))] = key
		h["cos"] = cos
	town.roster.changed.emit(uid)
	if town.heroes.has(uid):
		town.heroes[uid].refresh()      # a body already standing puts it on now

## this thirty-day season's one exclusive: the same verified circlet shape in a colour of its own
func season_key() -> String:
	return _define_season(int(_now() / (SEASON_DAYS * 86400.0)))

## the circlet is made in code, so every past season's one somebody owns has to be made again at start-up
func _define_season(s: int) -> String:
	var key := "season_circlet_%d" % s       # "circlet" in the key picks the circlet shape
	var cos: Dictionary = Roster.items().get("cosmetics", {})
	if not cos.has(key):
		cos[key] = {"name": "Season %d Circlet" % (s % 100), "kind": "hat", "cost": 100000,
				"colour": Color.from_hsv(fmod(float(s) * 0.137, 1.0), 0.6, 0.95).to_html(false), "rarity": "legendary", "flavour": "Only that season's friends have one."}
		(Fit.items() as Dictionary)[key] = "hat/ford_circlet"
	return key

## three wares, changing every two days
func merchant_wares() -> Array:
	var pool := sellable()
	if pool.size() < 3:
		return pool
	var r := RandomNumberGenerator.new()
	r.seed = int(_now() / (2.0 * 86400.0))
	var out: Array = []
	while out.size() < 3:
		var k = pool[r.randi() % pool.size()]
		if not out.has(k):
			out.append(k)
	return out

func _gift(uid: String, nm: String, input: String) -> String:
	Soundtrack.cue("gift_courier_fanfare")
	var parts := input.strip_edges().split(" ", false, 1)
	if parts.size() == 0:
		return ""
	var want := String(parts[0]).trim_prefix("@").to_lower()
	var to := ""
	for other in town.roster.heroes:
		if String(town.roster.heroes[other].get("name", "")).to_lower() == want and other != uid:
			to = other
	if to == "":
		return ""
	var pool := unowned(to)
	if parts.size() > 1:
		var words := String(parts[1]).to_lower()
		var named := pool.filter(func(k): return String(Roster.item(k)["name"]).to_lower().contains(words))
		if named.is_empty():
			return ""
		pool = named
	if pool.is_empty():
		return ""
	var key: String = pool[_rng.randi() % pool.size()]
	var theirs := String(town.roster.heroes[to].get("name", "a friend"))
	var target := _body(to)
	var at: Vector3 = target.global_position if target != null else town._market_pos
	var courier := _npc("trader", at + Vector3(9.0, 0, 0), 25.0)
	_label(courier, "a gift from %s" % nm, 2.5, Color(1.0, 0.8, 0.9), 32)
	courier.stay = false
	courier._route = town.route(courier.position, town.keep_walkable(at + Vector3(1.2, 0, 0)))
	_speak(courier, "A parcel for %s, with %s's compliments!" % [theirs, nm], 5.0)
	town._festival_fireworks(1)
	give(to, theirs, key)
	return "%s sends %s a gift: %s." % [nm, theirs, Roster.item(key)["name"]]

## the travelling merchant's stall: an awning and a board with today's three wares and their numbers
func _stall() -> void:
	var wares := merchant_wares()
	var sig := str(wares)
	if wares.is_empty() or (_nodes.has("stall") and is_instance_valid(_nodes["stall"]) and String(_nodes["stall"].get_meta("wares", "")) == sig):
		return
	var n := _fresh("stall", _anchor("stall", "market", Vector3(-11.0, 0, 10.0)))
	n.set_meta("wares", sig)
	_box(n, Vector3(2.4, 0.9, 1.0), Vector3(0, 0.45, 0), Color(0.34, 0.22, 0.12))
	for x in [-1.15, 1.15]:
		_box(n, Vector3(0.1, 2.3, 0.1), Vector3(x, 1.15, -0.45), Color(0.28, 0.18, 0.1))
	for i in 6:
		_box(n, Vector3(0.42, 0.06, 1.35), Vector3(-1.05 + 0.42 * float(i), 2.35, -0.1), Color(0.16, 0.36, 0.44) if i % 2 == 0 else Color(0.88, 0.84, 0.72))
	var text := "TRAVELLING MERCHANT"
	for i in wares.size():
		var k := String(wares[i])
		_box(n, Vector3(0.35, 0.25, 0.35), Vector3(-0.7 + 0.7 * float(i), 1.03, 0.1), Color.html(String(Roster.item(k).get("colour", "8a6a2f"))))
		text += "\n%d. %s" % [i + 1, Roster.item(k)["name"]]
	_label(n, text, 3.0, Color(1.0, 0.92, 0.7), 30)

func _statues() -> void:
	var list: Array = data.get("statues", [])
	for i in mini(list.size(), 8):
		var key := "statue%d" % i
		if _nodes.has(key) and is_instance_valid(_nodes[key]):
			continue
		var s: Dictionary = list[list.size() - 1 - i] if list.size() > 8 else list[i]
		var st: Node3D = Wardrobe.statue(String(s["class"]), bool(s["female"]), String(s["name"]))
		st.position = _anchor(key, "market", Vector3(11.0, 0, -11.0 + 3.0 * float(i)))
		town.add_child(st)
		_nodes[key] = st

## worn things that come from this ledger, kept on the body as it is rebuilt
func _dress_supporter(uid: String, p: Dictionary) -> void:
	_restore(uid, p)
	var b: Node3D = town.heroes.get(uid)
	if b == null or b.get("_mdl") == null:
		return
	var model: Node3D = b.get("_mdl")
	var sk := Gear.skeleton(model)
	if sk == null:
		return
	if bool(p.get("subbed", false)) and int(p.get("months", 0)) > 0 and Fit.shape_ok("tabard/std"):
		var t := sk.get_node_or_null("eq_tabard")
		if t == null or int(t.get_meta("months", 0)) != int(p["months"]):
			Wardrobe.tabard(model, int(p["months"]))
			t = sk.get_node_or_null("eq_tabard")
			if t != null:
				t.set_meta("months", int(p["months"]))
	var arms: Array = p.get("arms", [])
	if arms.size() == 2 and Fit.shape_ok("heraldry/std"):
		var f := sk.get_node_or_null("eq_heraldry")
		if f == null or String(f.get_meta("arms", "")) != str(arms):
			Wardrobe.heraldry(model, String(arms[0]), String(arms[1]))
			f = sk.get_node_or_null("eq_heraldry")
			if f != null:
				f.set_meta("arms", str(arms))

# ------------------------------------------------------------------ channel points (PointShows calls these)
## "" = could not (refund); else the Chronicle line
func points(key: String, uid: String, who: String, input: String) -> String:
	var nm := clean(who, 25)
	match key:
		"banner":
			if not Fit.shape_ok("heraldry/std") or town.roster.get_hero(uid).is_empty():
				return ""
			var arms: Array = Wardrobe.read_arms(input)
			person(uid, who)["arms"] = arms
			save()
			return "%s's banner now flies a %s %s." % [nm, arms[0], arms[1]]
		"chest":
			if town.roster.get_hero(uid).is_empty():
				return ""
			var pool := unowned(uid)
			if pool.is_empty():
				return ""
			var won: String = pool[_rng.randi() % pool.size()]
			give(uid, who, won)
			return "%s opens a chest: %s!" % [nm, Roster.item(won)["name"]]
		"gift":
			return _gift(uid, nm, input)
		"merchant":
			var pick := int(input.strip_edges()) - 1
			var wares := merchant_wares()
			if pick < 0 or pick >= wares.size() or town.roster.get_hero(uid).is_empty() or (town.roster.get_hero(uid).get("owned", []) as Array).has(wares[pick]):
				return ""
			give(uid, who, wares[pick])
			return "%s buys %s from the travelling merchant." % [nm, Roster.item(wares[pick])["name"]]
		"pet_outfit":
			if not Fit.shape_ok("pet/hat"):
				return ""
			var p2: Node3D = town._pets.get(uid)
			if p2 == null:
				return ""
			Wardrobe.pet_outfit(p2, Color(0.6, 0.1, 0.12))
			return "%s's familiar is dressed up." % nm
		"adopt_penguin", "adopt_lamb":
			return town.menagerie.adopt(uid, who, key.trim_prefix("adopt_"), input)
		"candle":
			(data["candles"] as Array).append({"name": nm, "until": _now() + 7.0 * 86400.0})
			_shrine()
			save()
			return "%s lights a candle at the shrine." % nm
		"joke":
			var j := _npc("bard", town._market_pos + Vector3(3.5, 0, 4.0), 20.0)
			_label(j, "the Jester, for %s" % nm, 2.5, Color(1.0, 0.7, 0.9), 30)
			_speak(j, JOKES[_rng.randi() % JOKES.size()], 1.5)
			Soundtrack.say("jester_joke_%d" % (1 + randi() % 2), 1.5)
			Soundtrack.cue("jester_joke_sting")
			return "%s asks the Jester for a joke." % nm
		"tune":
			var w := input.strip_edges().to_lower()
			var tune: String = TUNES["reel"]
			for k in TUNES:
				if w.contains(k):
					tune = TUNES[k]
			var at: Vector3 = town._market_pos + Vector3(2.5, 0, 3.0)
			town.point_shows._bard(town.keep_walkable(at), town._market_pos, 40.0)
			town.point_shows._cheer_near(town._market_pos, 14.0, ["%s!" % tune.capitalize(), "Again!"])
			Soundtrack.piece("tune")
			return "The bard plays %s for %s." % [tune, nm]
		"reroll_bounty":
			var bk: Node = town.get_node_or_null("Bounty")
			var h: Dictionary = town.roster.get_hero(uid)
			if bk == null or h.is_empty():
				return ""
			var had := String(h.get("bounty_active", ""))
			var ids: Array = bk.board_ids().filter(func(i): return i != had)
			if ids.is_empty():
				return ""
			h["bounty_active"] = ""
			var line := String(bk.accept(uid, String(ids[_rng.randi() % ids.size()])))
			if String(h.get("bounty_active", "")) == "":
				h["bounty_active"] = had
				return ""
			return "%s takes a different bounty. %s" % [nm, line]
		"skip_queue":
			var b := _body(uid)
			var waiting: Array = town.point_shows.pending.filter(func(e): return e["uid"] == uid and e["key"] != "skip_queue")
			var mustering: bool = town._at_mouth.has(uid)
			if b == null or (waiting.is_empty() and not mustering):
				return ""
			for e in waiting:
				town.point_shows.pending.erase(e)
				town.point_shows.pending.push_front(e)
			if mustering:
				town._muster_t = 999.0          # the muster goes now
			town.point_shows._fx("lightning_cast", b.global_position, 1.0)
			return "%s goes to the front of the queue." % nm
		"hero_title":
			var t := clean(input, 24)
			if t == "" or town.roster.get_hero(uid).is_empty():
				return ""
			var p := person(uid, who)
			p["perks"]["hero_title"] = {"text": t, "until": _now() + 7.0 * 86400.0}
			save()
			return "%s is %s for a week." % [nm, t]
	return ""

# ------------------------------------------------------------------ running
func _process(delta: float) -> void:
	_tick -= delta
	_crier_t -= delta
	if _tick > 0.0:
		return
	_tick = 2.0
	if _crier_t <= 0.0 and not (data["crier"] as Array).is_empty():
		var m: Dictionary = (data["crier"] as Array).pop_front()
		var line := String(m["text"]) if String(m["by"]) == "" else "%s says: %s" % [m["by"], m["text"]]
		if String(m["by"]) != "":
			Soundtrack.announce()
		var c := _npc("trader", town._market_pos + Vector3(0.5, 0, 6.0), 18.0)
		_label(c, "TOWN CRIER", 2.5, Color(1.0, 0.85, 0.4), 34)
		_speak(c, "Hear ye! " + line, 0.6)
		_say("Town Crier - " + line, "cheer", 9.0)
		_crier_t = 20.0         # one message at a time
		save()
	for uid in _auras.keys():
		_auras[uid] = float(_auras[uid]) - 2.0
		var b: Node3D = town.heroes.get(uid)
		if float(_auras[uid]) <= 0.0:
			_auras.erase(uid)
			if b != null and b.get_node_or_null("blessing") != null:
				b.get_node("blessing").queue_free()
		elif b != null:
			_aura(b)
	_stall()
	for uid in data["people"]:
		_flair(uid, data["people"][uid])
		_dress_supporter(uid, data["people"][uid])
	for e in (data["held"] as Array).duplicate():
		if perk(String(e["key"]), String(e["uid"]), String(e["who"]), String(e["input"])):
			(data["held"] as Array).erase(e)
			save()
	if String(data["boss_name"]) != "" and town.rally != null and bool(town.rally.get("active")):
		town.rally.boss_name = String(data["boss_name"])
		town.rally._show_boss()
		data["boss_name"] = ""
		save()
	if String(data["lord"]) != "" and Bestiary.pending_pick == "":
		data["lord"] = ""       # the chosen lord has risen
	var hour := int(Time.get_datetime_dict_from_system()["hour"])
	if hour != _hour:
		_hour = hour
		if int(data["goal"]) >= GOAL_BITS:
			Sfx.play("twitch_sub")
			town.chronicle_line("The bell tower chimes %d." % (((hour + 11) % 12) + 1), "town", [])
	if String(data["feast_month"]) != month() and Time.get_ticks_msec() > 300000:
		feast()

# ------------------------------------------------------------------ hub
func snapshot() -> Dictionary:
	var rows: Array = []
	for uid in data["people"]:
		var p: Dictionary = data["people"][uid]
		if String(p.get("name", "")) == "":
			continue
		var score := int(p["bits"]) + 500 * int(p["months"]) + 500 * int(p["gifts"])
		rows.append({"name": p["name"], "bits": int(p["bits"]), "months": int(p["months"]), "gifts": int(p["gifts"]), "score": score,
				"frame": "gold" if score >= 5000 else ("silver" if score >= 1500 else ("bronze" if score > 0 else "")),
				"rewards": p["rewards"], "perks": (p["perks"] as Dictionary).keys(), "vouchers": p.get("vouchers", [])})
	rows.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))
	return {"goal": {"have": int(data["goal"]), "want": GOAL_BITS, "name": "The bell tower"},
			"people": rows.slice(0, 40),
			"plaques": (data["plaques"] as Array).map(func(s): return s["name"]),
			"drinks": (data["drinks"] as Array).map(func(d): return {"drink": d["drink"], "by": d["by"]}),
			"candles": (data["candles"] as Array).size(),
			"merchant": merchant_wares().map(func(k): return Roster.item(k)["name"]),
			"menagerie": town.menagerie.snapshot() if town.get("menagerie") != null else {}}
