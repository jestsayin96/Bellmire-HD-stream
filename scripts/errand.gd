class_name Errand
extends Node
## System 15 (WORK_PLAN GAME BUILD DIRECTIVE item 3, 2 Dec 2026):
## Town errands (jobs board). Three kinds: carry, message, help.
## One job at a time per viewer. Auto-completes after DURATION seconds.
## Pool loaded from lore_lines.json onramp.town_jobs (pre-staged C-342).
## pay_band 1 -> PAY_LOW gold, pay_band 2 -> PAY_HIGH gold.

const BOARD_SIZE := 5           # jobs posted per rotation
const DURATION := 300.0         # 5 real-time minutes to complete a job
const PAY_LOW := 10             # pay_band 1
const PAY_HIGH := 20            # pay_band 2

var town: Node
var _pool: Array = []           # all jobs from lore_lines.json
var _posted: Array = []         # current board (BOARD_SIZE jobs)
var _day := -1                  # economy.day when board was built
var _loaded := false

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
	var pay := _pay(int(job.get("pay_band", 1)))
	h["errand"] = String(job.get("title", job.get("id", "")))
	h["errand_kind"] = String(job.get("kind", ""))
	h["errand_giver"] = String(job.get("giver", ""))
	h["errand_pay"] = pay
	h["errand_at"] = Time.get_unix_time_from_system()
	r.changed.emit(user_id)
	return "Job taken: %s for %s. Pay: %d gold." \
		% [String(h["errand"]), String(h["errand_giver"]), pay]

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
	# Complete! Pay gold and increment total.
	var pay := int(h.get("errand_pay", PAY_LOW))
	h["gold"] = int(h.get("gold", 0)) + pay
	h["errand_total"] = int(h.get("errand_total", 0)) + 1
	# S300: notification_lines wiring (capture errand name before _clear resets it)
	var _ename := String(h.get("errand", ""))
	if town and town.has_node("Notifications"):
		town.notifications.push_line(h, "errand_done", {"name": h.get("name", ""), "item": _ename, "gold": str(pay)})
	if town and town.morality != null:
		town.morality.shift(user_id, 1, "errand_done")   # FX-6 G: honest work nudges the score up
	_clear(h, user_id)

func _clear(h: Dictionary, user_id: String) -> void:
	h["errand"] = ""
	h["errand_kind"] = ""
	h["errand_giver"] = ""
	h["errand_pay"] = 0
	h["errand_at"] = 0.0
	var r := _roster()
	if r:
		r.changed.emit(user_id)

## Check and complete an errand for snapshot building (read-only context:
## the snapshot should reflect the latest state, so we tick before reading).
func tick_for_snapshot(h: Dictionary, user_id: String) -> void:
	_check_complete(h, user_id)
