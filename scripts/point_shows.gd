extends Node
## 18 Dec: the channel-point rewards, the bit shows and the follow / sub / raid / hype welcomes (docs/REWARDS_18DEC.md).
## Every one is something SEEN. None gives gold or experience. A redemption is settled only when its act has happened on
## screen; a hero who is below or busy is waited for; after HOLD_S, or when it cannot be done at all, the points go back.

const HOLD_S := 1200.0          # a redemption waits this long for its hero, then is refunded
const WALK_S := 420.0           # a walk to the act that takes longer than this is refunded
const SIGNS := "user://town_signs.json"
const SIGN_DAYS := 90.0         # a named street or a guild-hall banner stands for a season

## key -> the Twitch reward. "new" keys are only ever made by rewards_resync (never on their own).
const REWARDS := {
	"fetch": {"title": "Bellmire: Fetch my familiar", "cost": 200, "prompt": "Your familiar chases a stick and brings it back. Needs a familiar."},
	"tavern": {"title": "Bellmire: Tavern round", "cost": 300, "prompt": "Your hero walks to the inn and stands the room a round."},
	"rename": {"title": "Bellmire: Rename my familiar", "cost": 300, "prompt": "Type the new name. Needs a familiar.", "user_input": true},
	"cry": {"title": "Bellmire: Battle cry", "cost": 400, "prompt": "Your hero raises the war shout where they stand."},
	"serenade": {"title": "Bellmire: Serenade me", "cost": 500, "prompt": "A bard comes to play for your hero."},
	"dye": {"title": "Bellmire: Dye my cloak", "cost": 1000, "prompt": "Type a colour. Your hero's cloak and armour take it.", "user_input": true},
	"muster": {"title": "Bellmire: Muster the party", "cost": 1500, "prompt": "Your party gathers in the square around your hero."},
	"scout": {"title": "Bellmire: Scout ahead", "cost": 1500, "prompt": "Your hero goes to the scar mouth and reports what stirs below."},
	"spell": {"title": "Bellmire: Cast a grand spell", "cost": 2000, "prompt": "Your hero calls down a great working over the town. It harms no one."},
	"duel": {"title": "Bellmire: Duel in the arena", "cost": 2500, "prompt": "Your hero walks to the arena and fights a sparring match."},
	"coven": {"title": "Bellmire: Open the coven", "cost": 3000, "prompt": "Your hero is taken into the Hollow Coven. Once only."},
	"feast": {"title": "Bellmire: Hold a feast", "cost": 5000, "prompt": "A feast in the square in your name."},
	"street": {"title": "Bellmire: Name a street", "cost": 10000, "prompt": "A signpost with your name stands in the town for the season."},
	"candle": {"title": "Bellmire: Light a candle", "cost": 100, "prompt": "A candle at the town shrine. The more are lit, the brighter it glows."},
	"joke": {"title": "Bellmire: Jester's joke", "cost": 300, "prompt": "The Jester comes to the square and tells one."},
	"tune": {"title": "Bellmire: Request a tune", "cost": 1000, "prompt": "Type reel, lament, march, lullaby or jig.", "user_input": true},
	"reroll_bounty": {"title": "Bellmire: Reroll my bounty", "cost": 400, "prompt": "Your hero swaps to a different bounty from the board."},
	"skip_queue": {"title": "Bellmire: Skip the queue", "cost": 800, "prompt": "Your hero's waiting business happens next, and a mustering party goes now."},
	"hero_title": {"title": "Bellmire: Hero title", "cost": 1500, "prompt": "Type a short title. It shows over your hero for a week.", "user_input": true},
	"adopt_penguin": {"title": "Bellmire: Adopt a penguin", "cost": 2000, "prompt": "Type the penguin's name. It follows your hero.", "user_input": true},
	"adopt_lamb": {"title": "Bellmire: Adopt a lamb", "cost": 2000, "prompt": "Type the lamb's name. It follows your hero.", "user_input": true},
	"banner": {"title": "Bellmire: Design my banner", "cost": 2500, "prompt": "Type a colour and a sign, e.g. blue moon, red sword, gold crown.", "user_input": true},
	"chest": {"title": "Bellmire: Mystery chest", "cost": 1500, "prompt": "A random hat or banner you do not have yet."},
	"gift": {"title": "Bellmire: Gift a cosmetic", "cost": 2000, "prompt": "Type a name (and, if you like, what). A courier delivers it.", "user_input": true},
	"merchant": {"title": "Bellmire: Merchant's ware", "cost": 2500, "prompt": "Type 1, 2 or 3 to buy from the travelling merchant's stall (see the hub).", "user_input": true},
}
const EXTRAS := ["banner", "chest", "gift", "merchant", "adopt_penguin", "adopt_lamb", "candle", "joke", "tune", "reroll_bounty", "skip_queue", "hero_title"]     # done by supporters.gd
const NO_HERO := ["banner", "chest", "gift", "merchant", "adopt_penguin", "adopt_lamb", "feast", "street", "candle", "joke", "tune", "reroll_bounty", "skip_queue", "hero_title"]
const WALKS := ["tavern", "scout", "duel", "coven", "muster"]

var town: Node
var pending: Array = []         # {key, uid, who, input, settle: Callable(ok, line), t, state: "wait"|"go", go_t}
var shown: Array = []           # [key, uid] of every act that happened (tests)
var signs: Dictionary = {"streets": [], "banners": []}
var _rng := RandomNumberGenerator.new()
var _tick := 0.0
var _sign_nodes: Array = []

func setup(t: Node) -> void:
	town = t
	_rng.randomize()
	_load_signs()
	for s in signs["streets"]:
		_put_street(s)
	for i in (signs["banners"] as Array).size():
		_put_banner(signs["banners"][i], i)

# ------------------------------------------------------------------ redemptions

## settle is called exactly once: settle.call(true, line) when the act has been seen, (false, why) to refund
func redeem(key: String, uid: String, who: String, input: String, settle: Callable) -> void:
	var e := {"key": key, "uid": uid, "who": who, "input": input.strip_edges(), "settle": settle, "t": 0.0, "state": "wait", "go_t": 0.0}
	var no := _cannot(e)
	if no != "":
		settle.call(false, no)
		return
	pending.append(e)
	_step(e)
	if pending.has(e) and e["state"] == "wait":
		var line := "your hero is busy - it happens as soon as they are free (or your points come back)."
		if town.has_method("chronicle_line"):
			print("[SHOW-HELD] ", key, " ", uid)
		e["held_told"] = line

func held(uid: String) -> Array:
	return pending.filter(func(e): return e["uid"] == uid and e["state"] == "wait").map(func(e): return e["key"])

## what can never work, said at once
func _cannot(e: Dictionary) -> String:
	var key := String(e["key"])
	if not REWARDS.has(key):
		return "that reward is not known here."
	if key == "street":
		for s in signs["streets"]:
			if String(s.get("uid", "")) == String(e["uid"]):
				return "a street already carries your name."
		return "" if _free_street_slot() >= 0 else "every signpost is taken this season."
	if key in NO_HERO:
		return ""
	var h: Dictionary = town.roster.get_hero(String(e["uid"]))
	if h.is_empty() or not bool(h.get("alive", true)):
		return "you need a living hero first - type !enlist."
	if key in ["fetch", "rename"] and (h.get("familiar", {}) as Dictionary).is_empty():
		return "you have no familiar yet - !pet picks one."
	if key == "rename" and _clean_name(String(e["input"])) == "":
		return "type the new name with the reward."
	if key == "dye" and not (town.roster.items().get("dyes", {}) as Dictionary).has(String(e["input"]).to_lower()):
		var names: Array = (town.roster.items().get("dyes", {}) as Dictionary).keys()
		names.shuffle()
		return "the dyer has no such colour - try %s." % ", ".join(names.slice(0, 5))
	if key == "coven" and String(h.get("order", "")) != "":
		return "your hero already belongs to an order."
	if key == "muster" and (town.roster.party_members(String(e["uid"])) as Array).size() < 2:
		return "your hero has no party to muster - form one on the hub first."
	return ""

func _ready_body(uid: String) -> HeroBody:
	if not town.heroes.has(uid):
		town._raise(uid)
	if not town.heroes.has(uid) or not town._hero_on_surface(uid):
		return null
	var b: HeroBody = town.heroes[uid]
	if not (b.errand in ["", "home", "festival", "exchange"]) and not b.errand.begins_with("show_"):
		return null
	return b

func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 2.0
	for e in pending.duplicate():
		e["t"] = float(e["t"]) + 2.0
		_step(e)

func _step(e: Dictionary) -> void:
	if e["state"] == "wait":
		if float(e["t"]) >= HOLD_S:
			_finish(e, false, "your hero was not free in time.")
			return
		var key := String(e["key"])
		if key in NO_HERO:
			_start(e, null)
			return
		var b := _ready_body(String(e["uid"]))
		if b != null and _start(e, b):
			return
	else:
		e["go_t"] = float(e["go_t"]) + 2.0
		if float(e["go_t"]) >= WALK_S:
			_finish(e, false, "your hero could not get there.")
			return
		if String(e["key"]) in WALKS and town.heroes.has(e["uid"]):
			var hb: HeroBody = town.heroes[e["uid"]]
			if hb.errand != "show_" + String(e["key"]) or hb._route.is_empty():
				e["state"] = "wait"          # something else took the body: start again when free

func _finish(e: Dictionary, ok: bool, line: String) -> void:
	if not pending.has(e):
		return
	pending.erase(e)
	if ok:
		shown.append([e["key"], e["uid"]])
		print("[SHOW] ", e["key"], " ", e["uid"], " - ", line)
	else:
		print("[SHOW-REFUND] ", e["key"], " ", e["uid"], " - ", line)
	(e["settle"] as Callable).call(ok, line)

func _done(e: Dictionary, line: String) -> void:
	if town.has_method("chronicle_line") and line != "":
		town.chronicle_line(line, "town", [String(e.get("name", ""))])
	_finish(e, true, line)

## walk the hero somewhere, then act. A walk that is lost is started again by _step.
func _walk(e: Dictionary, b: HeroBody, dest: Vector3, act: Callable) -> void:
	e["state"] = "go"
	dest = town.keep_walkable(dest)
	b.go(dest, "show_" + String(e["key"]), func() -> void:
		if pending.has(e):
			act.call())

func _start(e: Dictionary, b: HeroBody) -> bool:
	var key := String(e["key"])
	var uid := String(e["uid"])
	var name: String = String(e["who"])
	if key in EXTRAS:
		var line := String(town.supporters.points(key, uid, name, String(e["input"])))
		if line == "":
			_finish(e, false, "that cannot be done just now.")
		else:
			_done(e, line)
		return true
	if b != null:
		name = b.person_name
	e["name"] = name
	match key:
		"fetch":
			var pet = town._pets.get(uid)
			if pet == null or not is_instance_valid(pet) or not pet.visible:
				return false                  # the familiar is not at heel yet: wait for it
			e["state"] = "go"
			_fetch(e, b, pet)
		"tavern":
			_walk(e, b, town.director_pos("inn") + Vector3(_rng.randf_range(-3, 3), 0, 4.0), func() -> void:
				_emote(b, "Cheer", "A round for the house!")
				_cheer_near(b.global_position, 14.0, ["Cheers!", "Your health!", "Good on you!"])
				Sfx.play("coin", -6.0)
				_done(e, "%s stands the Weary Lantern a round." % name))
		"rename":
			var h: Dictionary = town.roster.get_hero(uid)
			var nm := _clean_name(String(e["input"]))
			(h["familiar"] as Dictionary)["name"] = nm
			_bought(h, "familiar", (h["familiar"] as Dictionary).duplicate())
			town.roster.changed.emit(uid)
			town._pet_t = 0.0
			_emote(b, "Cheer", "Here, %s!" % nm)
			_done(e, "%s's familiar answers to %s now." % [name, nm])
		"cry":
			_emote(b, "Cheer", ["FOR BELLMIRE!", "STAND FAST!", "TO ME!", "NO QUARTER TO THE DARK!"][_rng.randi() % 4])
			_fx("ground_slam", b.global_position, 1.0)
			Sfx.play("dragon_roar", -14.0)
			_cheer_near(b.global_position, 10.0, ["Aye!", "For Bellmire!"])
			_done(e, "%s raises the war shout." % name)
		"serenade":
			_bard(b.global_position + Vector3(1.6, 0, 1.2), b.global_position, 18.0)
			_emote(b, "Cheer", "A song for me?")
			_done(e, "A bard plays for %s." % name)
		"dye":
			var line: String = town.roster.dye(uid, String(e["input"]), true)
			_bought(town.roster.get_hero(uid), "dye", String(e["input"]).to_lower())
			b.refresh()
			_fx("energy_hit", b.global_position + Vector3(0, 1.0, 0), 1.0)
			_emote(b, "Cheer", "How do I look?")
			_done(e, line)
		"muster":
			var mates: Array = town.roster.party_members(uid)
			var ready: Array = []
			for m in mates:
				var mb := _ready_body(String(m))
				if mb != null:
					ready.append(mb)
			if ready.size() < 2:
				return false
			var centre: Vector3 = town._market_pos
			for i in ready.size():
				var m: HeroBody = ready[i]
				if m == b:
					continue
				var a := TAU * float(i) / float(ready.size())
				m.go(town.keep_walkable(centre + Vector3(cos(a), 0, sin(a)) * 4.0), "show_muster", func() -> void:
					_emote(m, "Cheer", "Here!"))
			_walk(e, b, centre, func() -> void:
				_emote(b, "Cheer", "To me, friends!")
				_done(e, "%s musters the party in the square: %d answer the call." % [name, ready.size()]))
		"scout":
			var sp: Dictionary = town._scar_info
			if not sp.has("post"):
				return false
			_walk(e, b, sp["post"], func() -> void:
				var say: String = ["cold air and old bones", "fresh tracks going down", "lamplight where none should be",
					"water running somewhere deep", "a smell of smoke and wet fur", "quiet - too quiet"][_rng.randi() % 6]
				_emote(b, "Interact", "Below: %s." % say)
				_done(e, "%s scouts the mouth of the scar and reports %s." % [name, say]))
		"spell":
			e["state"] = "go"
			_grand_spell(e, b, name)
		"duel":
			if town.get("rally") != null and bool(town.rally.get("active")):
				return false                  # the arena has its beast: the match waits
			var v = town.get("valley")
			if v == null or (v.get("arena") as Dictionary).is_empty():
				return false
			var ring: Vector3 = (v.get("arena") as Dictionary).get("pos", Vector3.ZERO)
			_walk(e, b, ring + Vector3(1.0, 0, 0), func() -> void:
				_duel(e, b, name))
		"coven":
			var door: Dictionary = town.orders.get("door")
			if not door.has("witches"):
				return false
			_walk(e, b, door["witches"], func() -> void:
				var line: String = town.orders.command(uid, "witches", "join")
				var h: Dictionary = town.roster.get_hero(uid)
				if String(h.get("order", "")) != "witches":
					_finish(e, false, line)
					return
				_bought(h, "order", "witches")
				_fx("implosion", b.global_position + Vector3(0, 0.6, 0), 1.0)
				_emote(b, "Spellcast_Raise", "I am sworn.")
				_done(e, ""))
		"feast":
			e["state"] = "go"
			if town.is_raid_on():
				e["state"] = "wait"
				return false
			if not town.start_festival("gift", [String(e["who"])], String(e["who"])):
				e["state"] = "wait"
				return false
			town._set_twitch_banner("%s holds a feast for Bellmire!" % name, "follow", 8.0)
			_done(e, "%s holds a feast in the square." % name)
		"street":
			var slot := _free_street_slot()
			if slot < 0:
				_finish(e, false, "every signpost is taken this season.")
				return true
			var s := {"uid": uid, "name": _clean_name(String(e["who"])), "slot": slot, "until": Time.get_unix_time_from_system() + SIGN_DAYS * 86400.0}
			(signs["streets"] as Array).append(s)
			_save_signs()
			var at := _put_street(s)
			_fx("energy_hit", at + Vector3(0, 2.2, 0), 1.2)
			town._set_twitch_banner("A new signpost: %s's Street" % s["name"], "follow", 8.0)
			_done(e, "The town names a way %s's Street." % s["name"])
		_:
			return false
	return true

func _bought(h: Dictionary, what: String, value: Variant) -> void:
	var d: Dictionary = h.get("points_bought", {})
	d[what] = value
	h["points_bought"] = d

func _clean_name(s: String) -> String:
	var out := ""
	for ch in s:
		var c := ch.unicode_at(0)
		if ch in [" ", "'", "-"] or (c >= 48 and c <= 57) or ch.to_lower() != ch.to_upper():
			out += ch
	return out.strip_edges().left(20)

# ------------------------------------------------------------------ acts
func _emote(b: Node3D, clip: String, say := "") -> void:
	if not is_instance_valid(b):
		return
	if b.get("_anim") != null:
		Rig.play(b.get("_anim"), clip)
	if say != "":
		b.say_once(say, b is HeroBody)

func _fx(nm: String, at: Vector3, sc := 1.0) -> void:
	Spells.fx(town, nm, at, sc, 2.5)

func _cheer_near(at: Vector3, r: float, lines: Array) -> void:
	var n := 0
	for p in town.people:
		if is_instance_valid(p) and p is Townsfolk and not (p is HeroBody) and p.visible and p.global_position.distance_to(at) < r:
			p.face_yaw = atan2(at.x - p.global_position.x, at.z - p.global_position.z)
			p.rotation.y = p.face_yaw
			_emote(p, "Cheer", String(lines[n % lines.size()]) if n < 3 else "")
			n += 1
			if n >= 8:
				return

func _fetch(e: Dictionary, b: HeroBody, pet: Node3D) -> void:
	var away: Vector3 = b.global_position - town._market_pos          # thrown outward, into open ground, not at the stalls
	away = Vector3(0, 0, 1) if away.length() < 0.5 else Vector3(away.x, 0, away.z).normalized()
	var out: Vector3 = town.keep_walkable(b.global_position + away * 6.0)
	b.rotation.y = atan2(away.x, away.z)
	out.y = town.height_at(out.x, out.z)
	var stick := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.13, 0.13)
	stick.mesh = bm
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.85, 0.6, 0.2)
	wood.emission_enabled = true          # a small gold shine, so the throw reads from the camera
	wood.emission = Color(0.6, 0.4, 0.1)
	stick.material_override = wood
	town.add_child(stick)
	stick.global_position = b.global_position + Vector3(0, 1.2, 0)
	_emote(b, "Throw", "Go on!")
	pet.set_physics_process(false)
	pet.set_process(false)
	if pet.global_position.distance_to(b.global_position) > 3.0:          # caught up first, so the run is seen
		pet.global_position = b.global_position + Vector3(0.9, 0, 0.6)
	var home := pet.global_position
	var tw := stick.create_tween()
	tw.tween_property(stick, "global_position", out + Vector3(0, 0.1, 0), 0.8)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pet):
			pet.look_at(Vector3(out.x, pet.global_position.y, out.z), Vector3.UP, true))
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(pet):
			pet.global_position = home.lerp(out, f) + Vector3(0, absf(sin(f * 14.0)) * 0.18, 0), 0.0, 1.0, 1.6)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pet):
			pet.look_at(Vector3(home.x, pet.global_position.y, home.z), Vector3.UP, true))
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(pet):
			pet.global_position = out.lerp(home, f) + Vector3(0, absf(sin(f * 14.0)) * 0.18, 0)
			stick.global_position = pet.global_position + Vector3(0, 0.45, 0), 0.0, 1.0, 1.8)
	tw.tween_callback(func() -> void:
		if is_instance_valid(pet):
			pet.set_physics_process(true)
			pet.set_process(true)
		_emote(b, "Interact", "Good!")
		_done(e, "%s's familiar fetches the stick." % String(e["name"]))
		stick.queue_free())

func _grand_spell(e: Dictionary, b: HeroBody, name: String) -> void:
	_emote(b, "Spellcast_Raise", "Hear me, old lights!")
	var at := b.global_position
	_fx("moonbeam", at, 3.0)
	var pillar := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.1
	cm.bottom_radius = 1.1
	cm.height = 30.0
	pillar.mesh = cm
	var glow := StandardMaterial3D.new()
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.55, 0.75, 1.0, 0.35)
	pillar.material_override = glow
	town.add_child(pillar)
	pillar.global_position = at + Vector3(0, 15.0, 0)
	var fade := pillar.create_tween()
	fade.tween_interval(3.0)
	fade.tween_property(glow, "albedo_color:a", 0.0, 1.5)
	fade.tween_callback(pillar.queue_free)
	var tw := b.create_tween()
	for i in 6:
		var a := TAU * float(i) / 6.0
		var p := at + Vector3(cos(a), 0, sin(a)) * 6.0
		tw.tween_interval(0.35)
		tw.tween_callback(func() -> void: _fx("lightning_strike", p, 2.6))
	tw.tween_interval(0.5)
	tw.tween_callback(func() -> void:
		_fx("orbital_strike", at + Vector3(0, 0.1, 0), 1.4)
		town._festival_fireworks(1)
		_done(e, "%s calls a great working down over Bellmire." % name))

func _duel(e: Dictionary, b: HeroBody, name: String) -> void:
	var foe: Townsfolk = town._folk("sparrer", "Knight.glb", Color(0.7, 0.5, 0.4), _rng)
	var at := b.global_position + Vector3(1.7, 0, 0)
	at.y = town.height_at(at.x, at.z)
	foe.position = at
	foe.stay = true
	town.add_child(foe)
	b.stay = true
	b.rotation.y = PI * 0.5
	foe.rotation.y = -PI * 0.5
	var won := _rng.randf() < 0.6
	var tw := foe.create_tween()
	for i in 8:
		var who: Node3D = b if i % 2 == 0 else foe
		var other: Node3D = foe if i % 2 == 0 else b
		tw.tween_callback(func() -> void:
			_emote(who, "1H_Melee_Attack_Slice_Diagonal")
			_fx("parry_flash", other.global_position + Vector3(0, 1.1, 0), 0.6))
		tw.tween_interval(0.9)
	tw.tween_callback(func() -> void:
		_emote(b if won else foe, "Cheer", "Yield!")
		_emote(foe if won else b, "Sit_Floor_Down", "I yield.")
		town._festival_fireworks(1) if won else null
		_done(e, "%s %s the sparring match in the arena." % [name, "wins" if won else "yields"]))
	tw.tween_interval(4.0)
	tw.tween_callback(foe.queue_free)

## a passing minstrel: walks up, plays with notes rising, and is gone
func _bard(at: Vector3, look: Vector3, secs: float) -> void:
	var v: Townsfolk = town._folk("minstrel", "Rogue.glb", Color(0.9, 0.6, 0.8), _rng)
	at = town.keep_walkable(at)
	at.y = town.height_at(at.x, at.z)
	v.position = at
	v.stay = true
	town.add_child(v)
	v.rotation.y = atan2(look.x - at.x, look.z - at.z)
	var lute := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.2
	sm.height = 0.4
	lute.mesh = sm
	lute.scale = Vector3(1.0, 1.15, 0.45)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.72, 0.45, 0.18)
	lute.material_override = wood
	lute.position = Vector3(0, 1.05, 0.28)
	v.add_child(lute)
	var tw := v.create_tween()
	for i in int(secs / 0.8):
		tw.tween_callback(func() -> void:
			_note(v.global_position + Vector3(0, 1.8, 0))
			if randf() < 0.3:
				_emote(v, "Interact"))
		tw.tween_interval(0.8)
	tw.tween_callback(v.queue_free)
	Sfx.play("twitch_redeem", -6.0)

func _note(at: Vector3) -> void:
	var lb := Label3D.new()
	lb.text = "♪" if randf() < 0.5 else "♫"
	lb.font_size = 130
	lb.pixel_size = 0.004
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(1.0, 0.9, 0.35)
	lb.outline_size = 16
	town.add_child(lb)
	lb.global_position = at
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", at + Vector3(randf_range(-0.8, 0.8), 1.7, randf_range(-0.2, 0.5)), 1.6)
	tw.tween_property(lb, "modulate:a", 0.0, 1.6).set_delay(0.5)
	tw.chain().tween_callback(lb.queue_free)

func lanterns(n := 30) -> void:
	var centre: Vector3 = town._market_pos
	for i in n:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.18
		cm.bottom_radius = 0.26
		cm.height = 0.5
		m.mesh = cm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.62, 0.25)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.55, 0.18)
		mat.emission_energy_multiplier = 2.5
		m.material_override = mat
		town.add_child(m)
		var a := _rng.randf() * TAU
		var from := centre + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(2.0, 16.0) + Vector3(0, _rng.randf_range(0.6, 1.6), 0)
		m.global_position = from
		var tw := m.create_tween()
		tw.tween_interval(_rng.randf() * 3.0)
		tw.tween_property(m, "global_position", from + Vector3(_rng.randf_range(-3, 3), _rng.randf_range(14, 24), _rng.randf_range(-3, 3)), _rng.randf_range(14.0, 22.0))
		tw.tween_callback(m.queue_free)

## a wyrm passes over the town and settles to look, then leaves. It attacks nothing.
func dragon_shadow() -> void:
	var kinds: Array = ["ashwing", "mossback", "skerrik"]
	var defs: Dictionary = Bestiary.BOSS_DEFS
	var k := ""
	for n in kinds:
		if defs.has(n):
			k = n
	if town.get("dragon_event") != null:
		var ks: Array = town.dragon_event.KINDS
		k = String(ks[_rng.randi() % ks.size()])
	if not defs.has(k):
		return
	var b: Dictionary = (defs[k] as Dictionary).duplicate()
	b["id"] = k
	var def := Bestiary.boss_def(b)
	def["h"] = 7.0
	var d := Monster.new()
	d.def = def
	d.state = Monster.S.IDLE
	var spot: Vector3 = town.dragon_event._spot() if town.get("dragon_event") != null else town._market_pos
	d.position = spot + Vector3(-90, 30, -40)
	town.add_child(d)
	d.look_at(spot + Vector3(0, 30, 0), Vector3.UP, true)
	Sfx.play("dragon_roar", -4.0)
	var tw := d.create_tween()
	tw.tween_property(d, "position", spot + Vector3(0, 16, 0), 6.0)
	tw.tween_property(d, "position", spot, 3.0)
	tw.tween_callback(func() -> void:
		_fx("ground_slam", spot + Vector3(0, 0.1, 0), 2.4)
		Sfx.play("dragon_roar", -3.0))
	tw.tween_interval(10.0)
	tw.tween_property(d, "position", spot + Vector3(0, 18, 0), 3.0)
	tw.tween_property(d, "position", spot + Vector3(100, 34, 50), 6.0)
	tw.tween_callback(d.queue_free)

# ------------------------------------------------------------------ bits
## cheers under the Summon the Host mark. Nothing here gives anything: it is all show.
const BIT_SHOWS := [[1, "Fireworks Pop"], [50, "Lanterns"], [150, "Bard's Song"], [500, "Grand Festival"], [1000, "Dragon's Shadow"]]
const SUMMON_BITS := 5000

static func bit_show(bits: int) -> String:
	var out := ""
	for row in BIT_SHOWS:
		if bits >= int(row[0]):
			out = String(row[1])
	return out

## true when handled here; false = the caller runs Summon the Host
func cheer(bits: int, buyer: String) -> bool:
	if bits >= SUMMON_BITS:
		return false
	var nm := bit_show(bits)
	if nm == "" or town._market_pos == Vector3.ZERO:
		return true
	print("[BIT-SHOW] ", nm, " bits=", bits)
	match nm:
		"Fireworks Pop":
			town._festival_fireworks(1)
		"Lanterns":
			lanterns()
		"Bard's Song":
			_bard(town._market_pos + Vector3(2.0, 0, 3.0), town._market_pos, 30.0)
			_cheer_near(town._market_pos, 14.0, ["A song!", "Play on!"])
		"Grand Festival":
			town.start_festival("gift", [buyer] if buyer != "" else [], buyer)
			lanterns(20)
		"Dragon's Shadow":
			dragon_shadow()
	town._set_twitch_banner("%s%s for Bellmire!" % [(buyer + ": ") if buyer != "" else "", nm], "follow", 6.0)
	return true

# ------------------------------------------------------------------ follows, subs, raids, hype
func _gate_spot() -> Vector3:
	var g: Vector3 = town.director_pos("gate")
	return town.keep_walkable(g + Vector3(-g.x, 0, -g.z).normalized() * 6.0)

func _visitor(role: String, model: String, at: Vector3, to: Vector3, say: String, secs: float) -> Townsfolk:
	var v: Townsfolk = town._folk(role, model, Color.from_hsv(_rng.randf(), 0.4, 0.85), _rng)
	at = town.keep_walkable(at)
	at.y = town.height_at(at.x, at.z)
	v.position = at
	v.stay = false
	v.speed = 3.0
	town.add_child(v)
	if to != Vector3.ZERO:
		v._route = town.route(at, town.keep_walkable(to))
	var tw := v.create_tween()
	tw.tween_interval(1.0)
	tw.tween_callback(func() -> void:
		if say != "":
			v.say_once(say))
	tw.tween_interval(secs)
	tw.tween_callback(v.queue_free)
	return v

func _name_tag(on: Node3D, text: String, y: float) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = 40
	lb.pixel_size = 0.007
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.modulate = Color(1.0, 0.9, 0.6)
	lb.outline_size = 10
	lb.position = Vector3(0, y, 0)
	on.add_child(lb)

## a welcome at the gate; a follower with a hero and no familiar is given one, and a follower without a hero is met by a pup
func on_follow(uid: String, who: String) -> void:
	var at := _gate_spot()
	var v := _visitor("gatekeeper", "Knight.glb", at, Vector3.ZERO, "Welcome to Bellmire, %s!" % who, 25.0)
	_name_tag(v, "Welcome, %s" % who, 2.6)
	_emote(v, "Cheer")
	var h: Dictionary = town.roster.get_hero(uid)
	if not h.is_empty() and (h.get("familiar", {}) as Dictionary).is_empty():
		var kinds: Array = ["corgi", "pug", "fox", "cat", "shiba", "duck"]
		var fam := {"kind": kinds[_rng.randi() % kinds.size()], "name": load("res://scripts/familiars.gd").pick_name(uid)}
		h["familiar"] = fam
		_bought(h, "familiar", fam.duplicate())
		town._pet_t = 0.0
		town.chronicle_line("%s is met at the gate by %s, a %s." % [String(h.get("name", who)), fam["name"], fam["kind"]], "town", [String(h.get("name", who))])
	else:
		var d: Array = town.ANIMALS["Corgi"]
		var a := Animal.new()
		a.model = d[0]
		a.scale_f = float(d[1])
		a.speed = float(d[2])
		a.town = town
		a.kind = "Corgi"
		a.centre = at
		a.hw = 2.0
		a.hd = 2.0
		a.position = Vector3(at.x + 1.0, town.height_at(at.x + 1.0, at.z), at.z)
		town.add_child(a)
		_name_tag(a, "%s's pup" % who, 1.2)
		var tw := a.create_tween()
		tw.tween_interval(90.0)
		tw.tween_callback(a.queue_free)

## a banner with the subscriber's name by the guild hall (the north side of the square)
func on_sub(who: String) -> void:
	var list: Array = signs["banners"]
	for s in list:
		if String(s.get("name", "")) == _clean_name(who):
			return
	var s := {"name": _clean_name(who), "until": Time.get_unix_time_from_system() + SIGN_DAYS * 86400.0}
	if list.size() >= 12:
		list.pop_front()
	list.append(s)
	_save_signs()
	_redraw()
	town._festival_fireworks(1)

## a small hat on the renewer's familiar; a lantern or two when they have none
func on_resub(uid: String) -> void:
	var h: Dictionary = town.roster.get_hero(uid)
	# the pet hat has not passed a fit test yet (no pet test until the pet outfits are built), so it is not given out
	if preload("res://scripts/fit_flag.gd").shape_ok("pet/hat") and not h.is_empty() and not (h.get("familiar", {}) as Dictionary).is_empty():
		(h["familiar"] as Dictionary)["hat"] = true
		_bought(h, "familiar", (h["familiar"] as Dictionary).duplicate())
		var p = town._pets.get(uid)
		if p != null and is_instance_valid(p):
			hat(p)
	else:
		lanterns(8)

## a small brimmed hat over the familiar's head
func hat(pet: Node3D) -> void:
	if pet.get_node_or_null("Hat") != null:
		return
	var root := Node3D.new()
	root.name = "Hat"
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.85, 0.1, 0.12)
	for part in [[0.28, 0.28, 0.04, 0.0], [0.09, 0.16, 0.26, 0.13]]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = part[0]
		cm.bottom_radius = part[1]
		cm.height = part[2]
		m.mesh = cm
		m.material_override = mat
		m.position = Vector3(0, part[3], 0)
		root.add_child(m)
	root.position = Vector3(0, 0.82, 0.1)
	pet.add_child(root)

## the raiders of a Twitch raid arrive as travellers, not foes, and the square makes a little of it
func on_raid(from: String, viewers: int) -> void:
	var at := _gate_spot()
	var models := ["Rogue.glb", "Barbarian.glb", "Mage.glb", "Knight.glb"]
	for i in clampi(viewers, 3, 10):
		var off := Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
		var v := _visitor("visitor", models[i % models.size()], at + off, town._market_pos + off * 2.0,
			("%s sent us!" % from) if i == 0 else "", 100.0)
		if i == 0:
			_name_tag(v, "%s's company" % from, 2.6)
	lanterns(16)
	town._festival_fireworks(2)
	_bard(town._market_pos + Vector3(2.0, 0, 3.0), town._market_pos, 30.0)

func on_hype() -> void:
	_bard(town._market_pos + Vector3(-2.0, 0, 3.0), town._market_pos, 40.0)
	town._festival_fireworks(4)
	lanterns()

# ------------------------------------------------------------------ signposts and banners
const STREET_R := 24.0
func _street_spot(slot: int) -> Vector3:
	var a := PI / 8.0 + TAU * float(slot % 8) / 8.0
	var r := STREET_R + 4.0 * float(slot / 8)
	var p: Vector3 = town._market_pos + Vector3(cos(a), 0, sin(a)) * r
	p = town.keep_walkable(p)
	p.y = town.height_at(p.x, p.z)
	return p

func _free_street_slot() -> int:
	var used := {}
	for s in signs["streets"]:
		used[int(s.get("slot", -1))] = true
	for i in 16:
		if not used.has(i) and (town._market_pos == Vector3.ZERO or not town._near_npc_spot(_street_spot(i))):
			return i
	return -1

func _post(at: Vector3, height: float) -> Node3D:
	var root := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.24, 0.13)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, height, 0.14)
	m.mesh = bm
	m.material_override = mat
	m.position = Vector3(0, height * 0.5, 0)
	root.add_child(m)
	town.add_child(root)
	root.global_position = at
	_sign_nodes.append(root)
	return root

func _plank(root: Node3D, size: Vector3, y: float, col: Color, text: String, font: int) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	m.mesh = bm
	m.material_override = mat
	m.position = Vector3(0, y, 0)
	root.add_child(m)
	for side in [1.0, -1.0]:
		var lb := Label3D.new()
		lb.text = text
		lb.font_size = font
		lb.pixel_size = 0.005
		lb.outline_size = 8
		lb.double_sided = false
		lb.modulate = Color(1.0, 0.93, 0.75)
		lb.position = Vector3(0, y, side * (size.z * 0.5 + 0.01))
		lb.rotation.y = 0.0 if side > 0.0 else PI
		root.add_child(lb)

func _put_street(s: Dictionary) -> Vector3:
	var at := _street_spot(int(s.get("slot", 0)))
	var root := _post(at, 2.1)
	var text := "%s's Street" % String(s.get("name", ""))
	_plank(root, Vector3(maxf(1.2, 0.13 * float(text.length())), 0.38, 0.07), 2.3, Color(0.42, 0.29, 0.16), text, 46)
	var away: Vector3 = at - town._market_pos
	root.rotation.y = atan2(-away.x, -away.z)
	return at

func _put_banner(s: Dictionary, i: int) -> void:
	var at: Vector3 = town._market_pos + Vector3(-13.0 + 2.4 * float(i), 0, -21.0)
	at = town.keep_walkable(at)
	at.y = town.height_at(at.x, at.z)
	var root := _post(at, 2.15)
	_plank(root, Vector3(1.6, 0.7, 0.05), 2.5, Color(0.45, 0.1, 0.14), String(s.get("name", "")), 40)

func _redraw() -> void:
	for n in _sign_nodes:
		if is_instance_valid(n):
			n.queue_free()
	_sign_nodes.clear()
	for s in signs["streets"]:
		_put_street(s)
	for i in (signs["banners"] as Array).size():
		_put_banner(signs["banners"][i], i)

func _load_signs() -> void:
	if not FileAccess.file_exists(SIGNS):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SIGNS))
	if not (d is Dictionary):
		return
	var now := Time.get_unix_time_from_system()
	for k in ["streets", "banners"]:
		signs[k] = (d.get(k, []) as Array).filter(func(s): return float(s.get("until", 0.0)) > now)

func _save_signs() -> void:
	if not bool(town.get("persist")):
		return
	var f := FileAccess.open(SIGNS, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(signs))
