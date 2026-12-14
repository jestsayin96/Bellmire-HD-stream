extends Node
## FX-22 - the Dark Guild is alive between real viewers. The town's own adventurers ("npc:N") drift toward
## the shadow (Morality auto-joins them once they reach the shady tier), members take Dark Guild contracts,
## claim them when the run is done, and work the lighter shadow jobs. Every beat is a Chronicle line.
## JESTS_SHADOW_SPEED=N (verification only) makes every timer here N times faster; default 1.

var town: Node
var _speed := 1.0
var _drift_t := 40.0
var _claim_t := 70.0
var _job_t := 100.0
var _scan_t := 1.0
var _next_kill_ok := 0.0      # unix time before which the Guild takes no new "assassinate" contract (the town is not a slaughterhouse)

const KILL_GAP := 600.0

const DRIFT_LINES := [
	"%s is seen in bad company again.",
	"%s was caught counting coins that were not their own.",
	"%s drinks late with folk the watch does not like.",
	"%s keeps one hand on a purse that is not theirs.",
	"%s lingers by the river after dark, and nobody asks why.",
	"%s is seen at the cellar door of the Hall again.",
	"The guard has been asked about %s twice this week.",
	"%s walks a little quieter than they used to.",
	"%s turned up with coin that had no honest story.",
	"%s was seen slipping a chit to someone who never pays for drinks.",
]

func setup(t: Node) -> void:
	town = t
	var sp := OS.get_environment("JESTS_SHADOW_SPEED")
	if sp != "":
		_speed = maxf(float(sp), 1.0)
	print("SHADOW LIFE on: town adventurers drift, join the Dark Guild, run contracts and jobs (speed x%.1f)" % _speed)

func _npcs() -> Roster:
	return town.adventurers.npcs if town and town.adventurers != null else null

func _members() -> Array:
	var out: Array = []
	var r := _npcs()
	if r == null:
		return out
	for uid in r.heroes:
		if bool((r.heroes[uid] as Dictionary).get("shadow_hall", false)) and r.is_alive(String(uid)):
			out.append(String(uid))
	return out

func _process(delta: float) -> void:
	if not Adventurers.NPC_ADVENTURERS:      # FX-56: viewers are the only adventurers; nobody here to drift, wager or stall
		return
	if town == null or town.morality == null or town.shadow_board == null:
		return
	var d := delta * _speed
	_drift_t -= d
	_claim_t -= d
	_job_t -= d
	_scan_t -= delta
	if _drift_t <= 0.0:
		_drift_t = randf_range(60.0, 90.0)
		_drift()
	if _claim_t <= 0.0:
		_claim_t = randf_range(240.0, 360.0)
		_take_contracts()
	if _job_t <= 0.0:
		_job_t = randf_range(90.0, 150.0)
		_run_jobs()
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_collect()

## P0: one town adventurer slides a little further into the dark
func _drift() -> void:
	var r := _npcs()
	if r == null or town.morality.npc_member_count() >= town.morality.NPC_SHADOW_MAX:
		return
	var cands: Array = []
	for uid in r.heroes:
		var u := String(uid)
		if u.begins_with("npc:") and r.is_alive(u) and not town.morality.is_shadow_member(u):
			cands.append(u)
	if cands.is_empty():
		return
	# once somebody has started to slide, keep sliding them: the Guild gets its recruit instead of a spread of nobodies
	var pick: String = String(cands[randi() % cands.size()])
	if randf() < 0.7:
		for u in cands:
			if town.morality.score(String(u)) < town.morality.score(pick):
				pick = String(u)
	var delta := -randi_range(5, 12)
	var nm := String(r.get_hero(pick).get("name", "Someone"))
	var sc: int = town.morality.shift(pick, delta, "drift")
	print("MORALITY-DRIFT npc=%s name=%s delta=%d score=%d" % [pick, nm, delta, sc])
	town.chronicle_line(String(DRIFT_LINES[randi() % DRIFT_LINES.size()]) % nm, "town", [nm])

## P1: members without a contract take one from tonight's board
func _take_contracts() -> void:
	var b: Array = []
	var now := Time.get_unix_time_from_system()
	for x in town.shadow_board.board():
		if String(x["kind"]) == "assassinate" and now < _next_kill_ok:
			continue
		b.append(x)
	if b.is_empty():
		return
	for uid in _members():
		var h: Dictionary = town.adventurers.npcs.get_hero(uid)
		if String(h.get("contract_active", "")) != "" or town.morality.is_jailed(uid):
			continue
		var pick: Dictionary = b[randi() % b.size()]
		town.shadow_board.accept(uid, String(pick["id"]))
		if String(pick["kind"]) == "assassinate":
			_next_kill_ok = now + KILL_GAP / _speed
		if _speed > 1.0:      # verification speed: the run takes DURATION / speed
			h["contract_at"] = float(h.get("contract_at", 0.0)) - town.shadow_board.DURATION * (1.0 - 1.0 / _speed)

## P1: finished runs are claimed (success pays out and may kill a mark; failure is the cells)
func _collect() -> void:
	for uid in _members():
		var h: Dictionary = town.adventurers.npcs.get_hero(uid)
		if String(h.get("contract_active", "")) == "":
			continue
		if Time.get_unix_time_from_system() - float(h.get("contract_at", 0.0)) >= town.shadow_board.DURATION:
			town.shadow_board.claim(uid)

## P2: the lighter shadow jobs
func _run_jobs() -> void:
	for uid in _members():
		if _speed > 1.0:
			town.shadow_hall._job_cd.erase(uid)
		town.shadow_hall.job(uid)
