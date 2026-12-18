extends Node
const Swings := preload("res://scripts/swings.gd")
## training_ground.gd — System 17 foundation
## S283 — Training Ground (Floor 0): a safe practice yard below the town.
##         No permadeath, no gold loss on "fall". Godric Fordbright watches.
##         6 lessons: move, strike, guard, potion, gear, party.
##         Graduation unlocks after all 6, or hero may skip.
##         Per-hero stats: training_in, training_lessons (bitmask),
##         training_graduated, training_visits.

var town: Node

# ── constants ──────────────────────────────────────────────
const LESSON_GOLD := 2            # gold per completed lesson
const GRADUATE_GOLD := 25         # bonus gold for finishing all 6
const LESSON_COUNT := 6           # total lessons available

# lesson bit flags
const L_MOVE := 1
const L_STRIKE := 2
const L_GUARD := 4
const L_POTION := 8
const L_GEAR := 16
const L_PARTY := 32
const ALL_LESSONS := L_MOVE | L_STRIKE | L_GUARD | L_POTION | L_GEAR | L_PARTY  # 63

const LESSON_MAP := {
	"move": L_MOVE,
	"strike": L_STRIKE,
	"guard": L_GUARD,
	"potion": L_POTION,
	"gear": L_GEAR,
	"party": L_PARTY,
}

func setup(t: Node) -> void:
	town = t
	print("TRAINING_GROUND on: System 17 (practice yard, %d lessons)" % LESSON_COUNT)

# ── helpers ────────────────────────────────────────────────
func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

func _lessons_done(h: Dictionary) -> int:
	var bits := int(h.get("training_lessons", 0))
	var count := 0
	for i: int in range(LESSON_COUNT):
		if bits & (1 << i):
			count += 1
	return count

func _is_in(h: Dictionary) -> bool:
	return bool(h.get("training_in", false))

func _has_graduated(h: Dictionary) -> bool:
	return bool(h.get("training_graduated", false))

# ── enter ──────────────────────────────────────────────────

## Enter the training yard. Returns the town's answer.
func enter(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not _roster().is_alive(user_id):
		return "Dead heroes cannot train."
	if _has_graduated(h):
		return "You have already graduated. The scar awaits."
	if _is_in(h):
		return "You are already in the training yard."
	# check if hero is delving (in the scar)
	if String(h.get("floor", "")) != "" and String(h.get("floor", "")) != "0":
		return "You cannot train while in the scar."
	h["training_in"] = true
	h["training_visits"] = int(h.get("training_visits", 0)) + 1
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	return "You step down to the practice yard. Godric nods."

# ── leave ──────────────────────────────────────────────────

## Leave the training yard.
func leave(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not _is_in(h):
		return "You are not in the training yard."
	h["training_in"] = false
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	return "You climb out of the yard, sore and wiser."

# ── lesson ─────────────────────────────────────────────────

## Complete a lesson. Returns the answer string.
func lesson(user_id: String, lesson_name: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if not _is_in(h):
		return "Enter the training yard first."
	if _has_graduated(h):
		return "You have already graduated."
	var bit: int = LESSON_MAP.get(lesson_name, 0)
	if bit == 0:
		return "No such lesson. Try: move, strike, guard, potion, gear, party."
	var bits := int(h.get("training_lessons", 0))
	if bits & bit:
		return "You have already done that lesson."
	# Mr E 16 Dec: the lesson is SEEN - the hero's body drills for a few seconds and the pay comes when the drill is done
	var hs = town.get("heroes") if town else null
	var body = (hs as Dictionary).get(user_id) if hs is Dictionary else null
	if body == null or not is_instance_valid(body) or not (body as Node3D).is_visible_in_tree():
		return "Your hero has to be in the yard (on the surface) to take a lesson."
	if _drilling.has(user_id):
		return "Your hero is mid-lesson."
	_drilling[user_id] = true
	var cls := String(h.get("class", "knight"))
	for i in 3:
		town.get_tree().create_timer(0.2 + 1.2 * float(i)).timeout.connect(func() -> void:
			if is_instance_valid(body):
				Rig.play(body._anim, Swings.clip(cls, i + int(bit))))
	town.get_tree().create_timer(4.0).timeout.connect(func() -> void: _finish_lesson(user_id, bit))
	return "Your hero begins the %s lesson. Godric watches." % lesson_name

var _drilling := {}

func _finish_lesson(user_id: String, bit: int) -> void:
	_drilling.erase(user_id)
	var h := _hero(user_id)
	if h.is_empty():
		return
	h["training_lessons"] = int(h.get("training_lessons", 0)) | bit
	h["gold"] = int(h.get("gold", 0)) + LESSON_GOLD
	var r := _roster()
	if r:
		r.award(user_id, 0, 10)       # economy pass: a lesson is a little experience
		r.changed.emit(user_id)
	if town and town.has_method("feed_line") and _lessons_done(h) >= LESSON_COUNT:
		town.call("chronicle_line", "%s finishes the last lesson in the yard." % String(h.get("name", user_id)), "train", [String(h.get("name", user_id))])

# ── graduate ───────────────────────────────────────────────

## Graduate from training. Requires all lessons done.
func graduate(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if _has_graduated(h):
		return "You have already graduated."
	if not _is_in(h):
		return "Enter the training yard first."
	var done := _lessons_done(h)
	if done < LESSON_COUNT:
		return "Finish all %d lessons first. %d done." % [LESSON_COUNT, done]
	h["training_graduated"] = true
	h["training_in"] = false
	h["gold"] = int(h.get("gold", 0)) + GRADUATE_GOLD
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _line := LorePool.pick("train_lines", "graduate",
			{"name": _hname},
			"%s graduates from the training yard — the scar is open to them." % _hname)
		town.chronicle_line(_line, "train")
	return "Godric nods. Training done. +%dg. The scar is open to you." % GRADUATE_GOLD

# ── skip ───────────────────────────────────────────────────

## Skip training entirely. No bonus.
func skip(user_id: String) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	if _has_graduated(h):
		return "You have already graduated."
	h["training_graduated"] = true
	h["training_in"] = false
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _hname := String(h.get("name", user_id))
		var _line := LorePool.pick("train_lines", "skip",
			{"name": _hname},
			"%s skips training and heads straight for the scar." % _hname)
		town.chronicle_line(_line, "train")
	return "Training skipped. The scar is open whenever you are ready."

# ── snapshot output ────────────────────────────────────────

func hero_snapshot(user_id: String) -> Dictionary:
	var h := _hero(user_id)
	var bits := int(h.get("training_lessons", 0))
	return {
		"training_in": bool(h.get("training_in", false)),
		"training_graduated": bool(h.get("training_graduated", false)),
		"training_visits": int(h.get("training_visits", 0)),
		"training_lessons_done": _lessons_done(h),
		"training_lesson_move": bool(bits & L_MOVE),
		"training_lesson_strike": bool(bits & L_STRIKE),
		"training_lesson_guard": bool(bits & L_GUARD),
		"training_lesson_potion": bool(bits & L_POTION),
		"training_lesson_gear": bool(bits & L_GEAR),
		"training_lesson_party": bool(bits & L_PARTY),
	}
