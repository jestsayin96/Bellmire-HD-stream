class_name Errand
extends Node
## System 15 (WORK_PLAN GAME BUILD DIRECTIVE item 3, 2 Dec 2026):
## Town errands (jobs board). Three kinds: carry, message, help.
## One job at a time per viewer. Auto-completes after DURATION seconds.
## Pool loaded from lore_lines.json onramp.town_jobs (pre-staged C-342).
## pay_band 1 -> PAY_LOW gold, pay_band 2 -> PAY_HIGH gold.

const BOARD_SIZE := 5           # jobs posted per rotation
const DURATION := 300.0         # 5 real-time minutes to complete a job
const PAY_LOW := 6              # pay_band 1 (economy pass 18 Dec: was 10)
const PAY_HIGH := 12            # pay_band 2 (was 20)
const REPEAT_PAY := [1.0, 0.75, 0.5, 0.35, 0.25]   # the same job again the same day pays less each time
const ERRAND_XP := 15           # a job seen done teaches a little

## how often this hero has done this job today
func _done_today(h: Dictionary, title: String) -> int:
	var d: Dictionary = h.get("errand_days", {})
	if String(d.get("day", "")) != Time.get_date_string_from_system():
		return 0
	return int((d.get("jobs", {}) as Dictionary).get(title, 0))

func _note_done(h: Dictionary, title: String) -> void:
	var today := Time.get_date_string_from_system()
	var d: Dictionary = h.get("errand_days", {})
	if String(d.get("day", "")) != today:
		d = {"day": today, "jobs": {}}
	(d["jobs"] as Dictionary)[title] = int((d["jobs"] as Dictionary).get(title, 0)) + 1
	h["errand_days"] = d

var town: Node
var _pool: Array = []           # all jobs from lore_lines.json
var _posted: Array = []         # current board (BOARD_SIZE jobs)
var _day := -1                  # economy.day when board was built
var _loaded := false

## FX-21: the board is alive between real viewers. Town folk ("npc:N") take 2-3 jobs a rotation and finish
## them 60-90 s later so the Chronicle has a steady trickle. A real viewer who takes a job an NPC holds wins.
const NPC_FIRST_CLAIMS := 3
const NPC_MAX_PER_ROTATION := 6
const NPC_DUR_MIN := 60.0
const NPC_DUR_MAX := 90.0
var _npc: Dictionary = {}       # job id -> {npc, name, title, giver, pay, end_at}
var _npc_due: Array = []        # [{at: unix, }] claims still to happen this rotation
var _npc_done := 0              # NPC jobs finished this rotation
var _npc_seq := 0
var _tick_t := 0.0

func setup(t: Node) -> void:
	town = t
	print("ERRAND on: System 15 (town jobs board, %d-slot rotation)" % BOARD_SIZE)

# ---------------------------------------------------------------- data

func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f == null:
		return
	var d: Variant = JSON.parse_string(f.get_as_text())
	if not (d is Dictionary):
		return
	var onramp: Variant = (d as Dictionary).get("onramp", {})
	if not (onramp is Dictionary):
		return
	var tj: Variant = (onramp as Dictionary).get("town_jobs", {})
	if not (tj is Dictionary):
		return
	var jobs: Variant = (tj as Dictionary).get("jobs", [])
	if jobs is Array:
		for j in (jobs as Array):
			if j is Dictionary:
				_pool.append(j)

# ---------------------------------------------------------------- board

## Deterministic daily rotation: pick BOARD_SIZE jobs from the pool, seeded
## by economy.day (matches the quest board pattern). Called lazily.
func rotate() -> void:
	_load()
	var day := int(town.economy.day) if town and town.economy else 1
	if day == _day and not _posted.is_empty():
		return
	_day = day
	if _pool.is_empty():
		_posted = []
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("errand:%d" % day)
	var shuffled: Array = _pool.duplicate()
	for i in range(shuffled.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = shuffled[i]
		shuffled[i] = shuffled[j]
		shuffled[j] = tmp
	_posted = shuffled.slice(0, mini(BOARD_SIZE, shuffled.size()))
	print("[ERRAND-ROTATE] day=%d count=%d" % [day, _posted.size()])
	_npc.clear()
	_npc_due.clear()
	_npc_done = 0
	var now := Time.get_unix_time_from_system()
	for i in mini(NPC_FIRST_CLAIMS, _posted.size()):
		_npc_due.append(now + 8.0 + float(i) * rng.randf_range(12.0, 28.0))

func _process(delta: float) -> void:
	_tick_t += delta
	if _tick_t < 1.0:
		return
	_tick_t = 0.0
	if town == null or town.get("economy") == null:
		return
	if int(town.economy.day) != _day or _posted.is_empty():
		rotate()
	_tick_npc()
	_tick_heroes()

## Real heroes' errands finish on the clock, not only when somebody next opens the board or a snapshot builds.
func _tick_heroes() -> void:
	var r := _roster()
	if r == null:
		return
	for uid in r.heroes.keys():
		var h: Dictionary = r.heroes[uid]
		if String(h.get("errand", "")) != "":
			_ensure_working(String(uid), h)
			_check_complete(h, String(uid))

func _npc_name() -> String:
	var folk: Array = []
	for p in town.get("people"):
		if p != null and is_instance_valid(p) and String(p.get("person_name")) != "":
			folk.append(String(p.get("person_name")))
	if folk.is_empty():
		return "A townsperson"
	return String(folk[randi() % folk.size()])

func _job_taken(job_id: String, title: String) -> bool:
	if _npc.has(job_id):
		return true
	var r := _roster()
	if r != null:
		for uid in r.heroes.keys():
			if String((r.heroes[uid] as Dictionary).get("errand", "")) == title:
				return true
	return false

## Who holds this job right now ("" = open). The hub reads it from the board block.
func taken_by(j: Dictionary) -> String:
	var id := String(j.get("id", ""))
	if _npc.has(id):
		return String((_npc[id] as Dictionary).get("name", ""))
	var r := _roster()
	if r != null:
		var t := String(j.get("title", id))
		for uid in r.heroes.keys():
			var h: Dictionary = r.heroes[uid]
			if String(h.get("errand", "")) == t:
				return String(h.get("name", ""))
	return ""

func _tick_npc() -> void:
	# Mr E 16 Dec: no unseen town folk "finishing" jobs for pay in the Chronicle - nobody was doing them.
	# A job is held by a viewer's hero, who is seen doing it.
	if not _npc.is_empty():
		_npc.clear()
	return
	var now := Time.get_unix_time_from_system()
	# finish
	for jid in _npc.keys():
		var c: Dictionary = _npc[jid]
		if now >= float(c["end_at"]):
			print("[ERRAND-COMPLETE] viewer=%s pay=%dg" % [c["npc"], int(c["pay"])])
			if town:
				town.chronicle_line(_errand_line("done", {"name": String(c["name"]), "title": String(c["title"]), "pay": str(int(c["pay"]))}, "%s finishes the \"%s\" errand and pockets %dg." % [c["name"], c["title"], int(c["pay"])]), "town", [String(c["name"])])
			_npc.erase(jid)
			_npc_done += 1
			if _npc_done + _npc.size() + _npc_due.size() < NPC_MAX_PER_ROTATION:
				_npc_due.append(now + randf_range(15.0, 45.0))
	# FX-56: viewers are the only adventurers - no phantom "npc:N" claimers take jobs off the board
	if not Adventurers.NPC_ADVENTURERS:
		_npc_due.clear()
	# claim
	for i in range(_npc_due.size() - 1, -1, -1):
		if now < float(_npc_due[i]):
			continue
		_npc_due.remove_at(i)
		var open: Array = []
		for j: Dictionary in _posted:
			if not _job_taken(String(j.get("id", "")), String(j.get("title", j.get("id", "")))):
				open.append(j)
		if open.is_empty():
			continue
		var job: Dictionary = open[randi() % open.size()]
		_npc_seq += 1
		var nid := "npc:%d" % (1 + (_npc_seq - 1) % 6)
		var nm := _npc_name()
		var pay := _pay(int(job.get("pay_band", 1)))
		_npc[String(job.get("id", ""))] = {"npc": nid, "name": nm, "title": String(job.get("title", "")),
			"giver": String(job.get("giver", "")), "pay": pay, "end_at": now + randf_range(NPC_DUR_MIN, NPC_DUR_MAX)}
		print("[ERRAND-CLAIM] viewer=%s name=%s job=%s pay=%dg" % [nid, nm, String(job.get("id", "")), pay])
		if town:
			town.chronicle_line(_errand_line("take", {"name": nm, "title": String(job.get("title", "")), "giver": String(job.get("giver", "")), "pay": str(pay)}, "%s takes the \"%s\" errand from %s (pays %dg)." % [nm, String(job.get("title", "")), String(job.get("giver", "")), pay]), "town", [nm])

## The jobs on today's board. Snapshot_pub reads this.
func posted() -> Array:
	rotate()
	return _posted

# ---------------------------------------------------------------- helpers

func _roster() -> Roster:
	return town.roster if town else null

func _pay(band: int) -> int:
	return PAY_HIGH if band >= 2 else PAY_LOW

# ---------------------------------------------------------------- accept

## Accept a job from the board. Returns the town's answer.
## Empty string means hero not found (caller should refuse).
func accept(user_id: String, errand_id: String) -> String:
	rotate()
	var r := _roster()
	if r == null:
		return ""
	var h := r.get_hero(user_id)
	if h.is_empty():
		return ""
	if not r.is_alive(user_id):
		return "Dead heroes cannot take jobs."
	# Auto-complete any elapsed errand before checking busy
	_check_complete(h, user_id)
	# Already on a job?
	if String(h.get("errand", "")) != "":
		return "%s is already on a job. Finish it first!" % String(h["name"])
	# Find the job on today's board (match by id or title, case-insensitive)
	var key := errand_id.to_lower().strip_edges()
	if key == "":
		return "Name the job to take."
	var job: Dictionary = {}
	for e: Dictionary in _posted:
		if String(e.get("id", "")).to_lower() == key \
				or String(e.get("title", "")).to_lower() == key:
			job = e
			break
	if job.is_empty():
		return "That job is not on the board."
	var jid := String(job.get("id", ""))
	var again := _done_today(h, String(job.get("title", jid)))
	var pay := maxi(1, int(round(float(_pay(int(job.get("pay_band", 1)))) * float(REPEAT_PAY[mini(again, REPEAT_PAY.size() - 1)]))))
	if _npc.has(jid):
		print("[ERRAND-REAL-WINS] npc=%s job=%s viewer=%s" % [String((_npc[jid] as Dictionary).get("npc", "")), jid, user_id])
		_npc.erase(jid)
	h["errand"] = String(job.get("title", job.get("id", "")))
	h["errand_kind"] = String(job.get("kind", ""))
	h["errand_giver"] = String(job.get("giver", ""))
	h["errand_pay"] = pay
	h["errand_at"] = Time.get_unix_time_from_system()
	h["errand_worked"] = 0.0
	r.changed.emit(user_id)
	print("[ERRAND-CLAIM] viewer=%s name=%s job=%s pay=%dg" % [user_id, String(h.get("name", "")), jid, pay])
	_walk_to_work(user_id, String(job.get("kind", "")))
	if town:
		town.chronicle_line(_errand_line("take", {"name": String(h.get("name", "")), "title": String(h["errand"]), "giver": String(h["errand_giver"]), "pay": str(pay)}, "%s takes the \"%s\" errand from %s (pays %dg)." % [String(h.get("name", "")), String(h["errand"]), String(h["errand_giver"]), pay]), "town", [String(h.get("name", ""))])
	return "Job taken: %s for %s. Pay: %d gold." \
		% [String(h["errand"]), String(h["errand_giver"]), pay]

# ---------------------------------------------------------------- the work itself
## Mr E 15 Dec: a mine / wood / camp / hunt job is no longer a timer alone - the hero's body walks to the place
## (an ore rock, a grove, the nearest bandit camp, the Ashwood edge), works there with the trade's swing, and
## the usual pay arrives when the timer is up. Display jobs of other kinds are untouched.
## every job is something the hero's body is SEEN doing: the trades at their place, the rest at the market
const WORK_NEEDED := 150.0      # seconds of seen work (of the 300) before the pay is due
var _loops := {}                # uid -> unix time of the last seen work beat

func _ensure_working(uid: String, h: Dictionary) -> void:
	var now := Time.get_unix_time_from_system()
	if now - float(_loops.get(uid, 0.0)) < 8.0:
		return
	var hs = town.get("heroes") if town else null
	if not (hs is Dictionary) or not (hs as Dictionary).has(uid):
		return
	var b = (hs as Dictionary)[uid]
	if not is_instance_valid(b) or not (b as Node3D).is_visible_in_tree() or String(b.errand) != "":
		return                      # below, inside, or busy: the work waits for them
	if town.get("chat") != null and ((town.get("chat") as Object).get("away") as Dictionary).has(uid):
		return
	_loops[uid] = now
	_walk_to_work(uid, String(h.get("errand_kind", "")))

func _work_spot(kind: String, from: Vector3) -> Vector3:
	var v = town.get("valley") if town else null
	if kind not in ["mine", "wood", "camp", "hunt"]:
		# carrying, messages, helping: out and about on the square, by the stalls
		var mp: Vector3 = town.get("_market_pos")
		var sl: Array = town.get("_stalls")
		if kind == "carry" and not sl.is_empty():
			# a crate run: to the front of a stall (the same stall for the same hero)
			var st: Array = sl[hash(from.snapped(Vector3.ONE * 8.0)) % sl.size()]
			var sy: float = float(st[1])
			return (st[0] as Vector3) + Vector3(sin(sy), 0, cos(sy)) * 2.2
		return mp + Vector3(float(hash(from.snapped(Vector3.ONE * 8.0)) % 17) - 8.0, 0.0, 4.0)
	if v == null:
		return Vector3.ZERO
	var best := Vector3.ZERO
	var bd := 1e9
	var cands: Array = []
	match kind:
		"mine":
			for o in (v.get("ore") as Array):
				cands.append(((o as Dictionary)["pos"] as Vector3))
		"wood":
			cands = (v.get("groves") as Array).duplicate()
		"camp":
			cands = (v.get("camps") as Array).duplicate()
		"hunt":
			var sd: Dictionary = v.get("sites")
			if sd.has("the Ashwood"):
				cands.append((sd["the Ashwood"] as Dictionary)["pos"])
		_:
			return Vector3.ZERO
	for c in cands:
		var d := Vector2((c as Vector3).x - from.x, (c as Vector3).z - from.z).length()
		if d < bd:
			bd = d
			best = c
	return best

func _walk_to_work(user_id: String, kind: String) -> void:
	if town == null:
		return
	var hs = town.get("heroes")
	if not (hs is Dictionary) or not (hs as Dictionary).has(user_id):
		return
	var b = (hs as Dictionary)[user_id]
	if not is_instance_valid(b) or String(b.errand) != "":
		return
	var spot := _work_spot(kind, (b as Node3D).global_position)
	if spot == Vector3.ZERO:
		return
	# stand a few metres off the rock / camp edge, on the town side
	var away := Vector3(-spot.x, 0.0, -spot.z).normalized()
	var dest := spot + away * (3.0 if kind != "camp" else 15.0)
	if kind not in ["mine", "wood", "camp", "hunt"]:
		dest = spot
	dest.y = float(town.call("height_at", dest.x, dest.z))
	b.go(dest, "errand_" + kind, func() -> void:
		_work_loop(user_id, kind, spot))

func _work_loop(user_id: String, kind: String, spot: Vector3) -> void:
	var hs = town.get("heroes") if town else null
	if not (hs is Dictionary) or not (hs as Dictionary).has(user_id):
		return
	var b = (hs as Dictionary)[user_id]
	var h := _roster().get_hero(user_id) if _roster() else {}
	if not is_instance_valid(b) or h.is_empty() or String(h.get("errand", "")) == "" or String(h.get("errand_kind", "")) != kind:
		return                       # the job is done or dropped: the hero is free again
	var to: Vector3 = spot - (b as Node3D).global_position
	if Vector2(to.x, to.z).length() > 24.0 or not (b as Node3D).is_visible_in_tree():
		return                       # taken off the job (below, indoors, sent elsewhere): _ensure_working sends them back
	(b as Node3D).rotation.y = atan2(to.x, to.z)
	_loops[user_id] = Time.get_unix_time_from_system()
	h["errand_worked"] = float(h.get("errand_worked", 0.0)) + 3.2
	if kind == "carry":
		town.call("carry_crate", b, true)                 # the crate is seen in their arms while they carry
		Rig.play(b._anim, "Interact")
	elif kind not in ["mine", "wood", "camp", "hunt"]:
		Rig.play(b._anim, "Interact" if kind != "help" else "Working_B")
	elif kind == "hunt":
		Rig.play(b._anim, "1H_Melee_Attack_Chop")
	elif kind == "camp":
		Rig.play(b._anim, "1H_Melee_Attack_Chop")
	else:
		Rig.play(b._anim, "2H_Melee_Attack_Chop")
	town.get_tree().create_timer(3.2).timeout.connect(func() -> void:
		_work_loop(user_id, kind, spot))

# ---------------------------------------------------------------- completion

## Auto-complete: if the errand timer has elapsed, pay the gold, increment
## the total and clear the errand fields. Checked lazily on accept and on
## snapshot build (like Bank._tick_interest).
func _check_complete(h: Dictionary, user_id: String) -> void:
	if String(h.get("errand", "")) == "":
		return
	var at := float(h.get("errand_at", 0.0))
	if at <= 0.0:
		# Corrupt state: clear it
		_clear(h, user_id)
		return
	var elapsed := Time.get_unix_time_from_system() - at
	if elapsed < DURATION:
		return
	if float(h.get("errand_worked", 0.0)) < WORK_NEEDED:
		return                       # the clock has run, but the work has not been seen: no pay yet
	# Complete! Pay gold and increment total.
	var pay := int(h.get("errand_pay", PAY_LOW))
	h["gold"] = int(h.get("gold", 0)) + pay
	h["errand_total"] = int(h.get("errand_total", 0)) + 1
	_note_done(h, String(h.get("errand", "")))
	var rr := _roster()
	if rr:
		rr.award(user_id, 0, ERRAND_XP)
		var paid := rr.upkeep(user_id)
		if paid != "" and town:
			town.chronicle_line(paid, "town", [String(h.get("name", ""))])
	# S300: notification_lines wiring (capture errand name before _clear resets it)
	var _ename := String(h.get("errand", ""))
	print("[ERRAND-COMPLETE] viewer=%s pay=%dg" % [user_id, pay])
	if town:
		town.chronicle_line(_errand_line("done", {"name": String(h.get("name", "")), "title": _ename, "pay": str(pay)}, "%s finishes the \"%s\" errand and pockets %dg." % [String(h.get("name", "")), _ename, pay]), "town", [String(h.get("name", ""))])
	if town and town.has_node("Notifications"):
		town.notifications.push_line(h, "errand_done", {"name": h.get("name", ""), "item": _ename, "gold": str(pay)})
	if town and town.morality != null:
		town.morality.shift(user_id, 1, "errand_done")   # FX-6 G: honest work nudges the score up
	if town and town.reputation != null:
		town.reputation.shift(user_id, "bellmire", 1)   # FX-37
	_clear(h, user_id)

func _clear(h: Dictionary, user_id: String) -> void:
	h["errand"] = ""
	h["errand_kind"] = ""
	h["errand_giver"] = ""
	h["errand_pay"] = 0
	h["errand_at"] = 0.0
	h["errand_worked"] = 0.0
	_loops.erase(user_id)
	var hs2 = town.get("heroes") if town else null
	if hs2 is Dictionary and (hs2 as Dictionary).has(user_id) and is_instance_valid((hs2 as Dictionary)[user_id]):
		town.call("carry_crate", (hs2 as Dictionary)[user_id], false)
	var r := _roster()
	if r:
		r.changed.emit(user_id)

## Check and complete an errand for snapshot building (read-only context:
## the snapshot should reflect the latest state, so we tick before reading).
func tick_for_snapshot(h: Dictionary, user_id: String) -> void:
	_check_complete(h, user_id)


# FX-25 followup: variant picker for errand_lines pool in lore_lines.json.
# Loaded once per session; falls back to the caller's hardcoded wording.
var _errand_lore_cache: Dictionary = {}
var _errand_lore_loaded := false
func _errand_line(key: String, tokens: Dictionary, fallback: String) -> String:
	if not _errand_lore_loaded:
		_errand_lore_loaded = true
		var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
		if f:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				var el: Variant = (parsed as Dictionary).get("errand_lines", {})
				if el is Dictionary:
					for k in ["take", "done"]:
						var v: Variant = (el as Dictionary).get(k, [])
						if v is Array and not (v as Array).is_empty():
							_errand_lore_cache[k] = v as Array
	var pool: Array = _errand_lore_cache.get(key, [])
	if pool.is_empty():
		return fallback
	var tmpl: String = String(pool[randi() % pool.size()])
	for tk in tokens:
		tmpl = tmpl.replace("{" + String(tk) + "}", String(tokens[tk]))
	return tmpl
