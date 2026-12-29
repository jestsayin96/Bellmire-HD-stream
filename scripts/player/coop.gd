extends Node
## Two players, a prototype (docs/playable/COOP.md). The host runs the world and the creatures. A guest runs their
## own copy of the game, sends where they are and what they hit, and is shown the host's creatures.
## It listens on this PC only (127.0.0.1) unless JESTS_COOP_LAN=1. Nothing here opens a way in from the internet.
##   JESTS_COOP=host            JESTS_COOP=join  JESTS_COOP_CODE=<code from the host>

const UI := preload("res://scripts/player/ui.gd")
const Store := preload("res://scripts/player/store.gd")
const PORT := 27515
const RATE := 0.05          # s between state messages
const ABC := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"

var player: Node3D
var arena: Node
var town: Node3D
var mode := ""              # "", "host", "join"
var code := ""
var status := "not connected"
var others := {}            # peer id -> {uid, body, anim, at, yaw, hp}
var mirrors := {}           # guest: host's creature id -> Monster
var hits_sent := 0          # tests read these
var hits_taken := 0
var states := 0
var _t := 0.0
var _quiet := false         # the host's word is being applied: not a hit of ours

static func wanted() -> String:
	return OS.get_environment("JESTS_COOP")

func setup(p: Node3D) -> void:
	player = p
	arena = p.arena
	town = p.town
	multiplayer.peer_connected.connect(_peer_in)
	multiplayer.peer_disconnected.connect(_peer_out)
	multiplayer.connected_to_server.connect(func() -> void:
		status = "connected"
		_hello.rpc_id(1, _my_hero()))
	multiplayer.connection_failed.connect(func() -> void: status = "could not reach the host")
	multiplayer.server_disconnected.connect(leave)
	match wanted():
		"host":
			host()
		"join":
			var c := OS.get_environment("JESTS_COOP_CODE")
			join(c if c != "" else make_code("127.0.0.1"))

# ---------------------------------------------------------------- codes

## a join code is the host's address, written short
static func make_code(ip: String) -> String:
	var n := 0
	for part in ip.split("."):
		n = n * 256 + int(part)
	var out := ""
	for i in 7:
		out = ABC[n % 32] + out
		n /= 32
	return out

static func read_code(c: String) -> String:
	c = c.strip_edges().to_upper()
	if c.length() != 7:
		return ""
	var n := 0
	for ch in c:
		var v := ABC.find(ch)
		if v < 0:
			return ""
		n = n * 32 + v
	return "%d.%d.%d.%d" % [(n >> 24) & 255, (n >> 16) & 255, (n >> 8) & 255, n & 255]

func _lan_ip() -> String:
	for ip in IP.get_local_addresses():
		if ip.begins_with("192.168.") or ip.begins_with("10."):
			return ip
	return "127.0.0.1"

# ---------------------------------------------------------------- starting and stopping

func host() -> bool:
	var lan := OS.get_environment("JESTS_COOP_LAN") == "1"
	var peer := ENetMultiplayerPeer.new()
	if not lan:
		peer.set_bind_ip("127.0.0.1")
	if peer.create_server(PORT, 3) != OK:
		status = "could not start (is another host running?)"
		return false
	multiplayer.multiplayer_peer = peer
	mode = "host"
	code = make_code(_lan_ip() if lan else "127.0.0.1")
	status = "hosting, code %s%s" % [code, "" if lan else " (this PC only)"]
	print("[COOP] ", status)
	return true

func join(c: String) -> bool:
	var ip := read_code(c)
	if ip == "" or not (ip.begins_with("127.") or ip.begins_with("192.168.") or ip.begins_with("10.")):
		status = "that is not a code from a PC on this network"
		return false
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, PORT) != OK:
		status = "could not connect"
		return false
	multiplayer.multiplayer_peer = peer
	mode = "join"
	status = "connecting..."
	# the creatures are the host's from here: put our own away
	for m in arena.foes:
		if is_instance_valid(m):
			m.queue_free()
	arena.foes.clear()
	arena.set_target(null)
	return true

func leave() -> void:
	var was := mode
	mode = ""
	status = "not connected"
	for id in others.keys():
		_peer_out(id)
	for m in mirrors.values():
		if is_instance_valid(m):
			arena.foes.erase(m)
			m.queue_free()
	mirrors.clear()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	if was == "join":
		arena.spawn_all()

func _exit_tree() -> void:
	if mode != "":
		multiplayer.multiplayer_peer.close()

# ---------------------------------------------------------------- who is here

func _my_hero() -> Dictionary:
	var h: Dictionary = (town.roster.get_hero(player.uid) as Dictionary).duplicate(true)
	for k in ["errand", "errand_kind", "gold", "bank"]:
		h.erase(k)          # nobody else needs your purse
	return h

func _peer_in(_id: int) -> void:
	pass                    # we wait to be told who they are

func _peer_out(id: int) -> void:
	if not others.has(id):
		return
	var o: Dictionary = others[id]
	if is_instance_valid(o["body"]):
		(o["body"] as Node).queue_free()
	town.roster.heroes.erase(o["uid"])
	others.erase(id)
	arena.say("Your companion has gone.")

## stand up a figure for the other player
func _welcome(id: int, hero: Dictionary) -> void:
	if others.has(id):
		return
	var uid := "coop%d" % id
	var h: Dictionary = (town.roster.get_hero(player.uid) as Dictionary).duplicate(true)
	h.merge(hero, true)
	h["name"] = String(hero.get("name", "Guest")).left(25)
	h["class"] = String(hero.get("class", "knight")) if Roster.CLASSES.has(String(hero.get("class", ""))) else "knight"
	town.roster.heroes[uid] = h
	var b := HeroBody.new()
	b.setup(town.roster, uid)
	b.town = town
	b.driven = true
	b.stay = true
	town.add_child(b)
	b.global_position = player.body.global_position
	var tag: Label3D = b._name_label()
	if tag != null:
		tag.font = UI.title_font()
		tag.modulate = UI.class_col(String(h.get("class", "")))
	b.compact.call_deferred(false)
	others[id] = {"uid": uid, "body": b, "anim": "", "at": b.global_position, "yaw": 0.0, "hp": float(town.roster.max_hp(h)), "max": float(town.roster.max_hp(h))}
	arena.say("%s joins you." % h["name"])

@rpc("any_peer", "reliable")
func _hello(hero: Dictionary) -> void:
	var id := multiplayer.get_remote_sender_id()
	_welcome(id, hero)
	if mode == "host":
		_hello.rpc_id(id, _my_hero())

# ---------------------------------------------------------------- every tick

func _anim_of(b) -> String:
	return "" if b == null or not is_instance_valid(b) or b._anim == null else String(b._anim.current_animation)

func _physics_process(delta: float) -> void:
	if mode == "" or player.body == null or not is_instance_valid(player.body):
		return
	for o: Dictionary in others.values():
		var b: HeroBody = o["body"]
		if not is_instance_valid(b):
			continue
		b.global_position = b.global_position.lerp(o["at"], minf(delta * 15.0, 1.0))
		b.rotation.y = lerp_angle(b.rotation.y, o["yaw"], minf(delta * 15.0, 1.0))
		var a := String(o["anim"])
		if a != "" and b._anim != null and b._anim.current_animation != a and b._anim.has_animation(a):
			b._anim.play(a, 0.15)
	for m in mirrors.values():
		if is_instance_valid(m) and m.has_meta("at"):
			m.global_position = m.global_position.lerp(m.get_meta("at"), minf(delta * 15.0, 1.0))
	_t -= delta
	if _t > 0.0 or others.is_empty():
		return
	_t = RATE
	var me := [player.body.global_position, player.body.rotation.y, _anim_of(player.body)]
	if mode == "join":
		_guest_state.rpc_id(1, me, float(arena.me["hp"]))
		return
	var list: Array = []
	for m in arena.foes:
		if is_instance_valid(m):
			list.append([m.get_instance_id(), String((m.get_meta("spot") as Array)[0]), m.global_position, m.rotation.y,
				"" if m._ap == null else String(m._ap.current_animation), m.hp, m.max_hp])
	for id in others:
		_world.rpc_id(id, me, list)

@rpc("any_peer", "unreliable_ordered")
func _guest_state(them: Array, hp: float) -> void:
	var id := multiplayer.get_remote_sender_id()
	if mode != "host" or not others.has(id):
		return
	states += 1
	var o: Dictionary = others[id]
	o["at"] = them[0]
	o["yaw"] = them[1]
	o["anim"] = them[2]
	o["hp"] = hp

@rpc("authority", "unreliable_ordered")
func _world(host_me: Array, list: Array) -> void:
	if mode != "join":
		return
	states += 1
	for o: Dictionary in others.values():
		o["at"] = host_me[0]
		o["yaw"] = host_me[1]
		o["anim"] = host_me[2]
	var seen := {}
	for row: Array in list:
		var id: int = row[0]
		seen[id] = true
		var m: Monster = mirrors.get(id)
		if m == null or not is_instance_valid(m):
			m = arena.mirror(String(row[1]), row[2], float(row[6]))
			mirrors[id] = m
		m.set_meta("at", row[2])
		m.rotation.y = row[3]
		m.max_hp = row[6]
		m.hp = row[5]
		var a := String(row[4])
		if a != "" and m._ap != null and m._ap.current_animation != a and m._ap.has_animation(a):
			m._ap.play(a, 0.15)
	for id in mirrors.keys():
		if not seen.has(id):
			var m = mirrors[id]
			mirrors.erase(id)
			if is_instance_valid(m):
				_quiet = true
				m.hurt(m.hp + 1.0)      # the host says it is down
				_quiet = false

# ---------------------------------------------------------------- blows

## called for every blow that lands on a creature here
func on_hurt(m: Monster, amount: float, crit: bool) -> void:
	if mode != "join" or _quiet or not m.has_meta("mirror"):
		return
	m.hp += amount             # the host decides what it took
	for id in mirrors:
		if mirrors[id] == m:
			hits_sent += 1
			_hit.rpc_id(1, id, amount, crit)
			return

@rpc("any_peer", "reliable")
func _hit(foe_id: int, amount: float, crit: bool) -> void:
	var who := multiplayer.get_remote_sender_id()
	if mode != "host" or not others.has(who):
		return
	for m in arena.foes:
		if is_instance_valid(m) and m.get_instance_id() == foe_id:
			# a guest cannot claim more than a great blow, nor one from across the map
			if m.global_position.distance_to((others[who]["body"] as Node3D).global_position) > 30.0:
				return
			hits_taken += 1
			m.set_meta("mood", "fight")
			m.hurt(clampf(amount, 0.0, m.max_hp * 0.6), crit)
			return

## host: the guest a creature is nearest to, or {} when you are nearer
func nearer_guest(m: Node3D, to_me: float) -> Dictionary:
	if mode != "host":
		return {}
	var best := {}
	var bd := to_me
	for o: Dictionary in others.values():
		if is_instance_valid(o["body"]) and float(o["hp"]) > 0.0:
			var d := m.global_position.distance_to((o["body"] as Node3D).global_position)
			if d < bd:
				bd = d
				best = o
	return best

## host: a creature's blow lands on the guest
func strike_guest(o: Dictionary, dmg: float) -> void:
	for id in others:
		if is_same(others[id], o):
			_struck.rpc_id(id, dmg)

@rpc("authority", "reliable")
func _struck(dmg: float) -> void:
	if mode == "join":
		arena._hurt_me(dmg)
