extends SceneTree
## Phase 5: 20 pets following 20 wandering heroes. P5_MIN = sim minutes (default 5).
## run: sh tools/test_run.sh --headless --fixed-fps 60 --script res://tools/_p5_pets.gd
var _t: Node3D
var _f := 0
var _frames := 18000
var _n := 0
var _in := 0
var _far := 0
var _off := 0.0
var _still := {}
var _stuck := {}
var _max := 0.0

func _initialize() -> void:
	var m := OS.get_environment("P5_MIN")
	if m != "":
		_frames = int(float(m) * 3600.0)
	seed(5)
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _physics_process(_d: float) -> bool:
	_f += 1
	if _f == 90:
		var classes := ["knight", "mage", "ranger", "barbarian", "cleric", "rogue"]
		for i in 20:
			_t.call("chat_line", "p5_%d" % i, "Keeper%d" % i, "!enlist " + classes[i % 6])
	if _f == 400:
		var kinds: Array = load("res://scripts/familiars.gd").KINDS.keys()
		for i in 20:
			var h: Dictionary = _t.get("roster").get_hero("p5_%d" % i)
			h["familiar"] = {"kind": kinds[i % kinds.size()], "name": "Pet%d" % i}
	if _f < 900 or _f % 30 != 0:
		return false
	var pets: Dictionary = _t.get("_pets")
	for uid in pets:
		var p: Node3D = pets[uid]
		var o: Node3D = p.get("pet_of")
		if not is_instance_valid(p) or o == null or not p.visible or bool(o.get("inside")):
			continue
		_n += 1
		var d := Vector2(p.global_position.x - o.global_position.x, p.global_position.z - o.global_position.z).length()
		_off += d
		_max = maxf(_max, d)
		if d > 25.0:
			_far += 1
		if not (_t.call("solid_at", p.global_position, 0.0) as Array).is_empty() and not bool(o.get("_sat")):
			_in += 1
		var s: Array = _still.get(uid, [p.global_position, _f])
		if d < 4.0 or p.global_position.distance_to(s[0]) > 1.0:
			s = [p.global_position, _f]
		elif _f - int(s[1]) > 600:
			_stuck[uid] = true
		_still[uid] = s
	if _f - 900 >= _frames:
		var jumps := 0
		for uid in pets:
			jumps += int(pets[uid].get("_heel").jumps)
		print("P5_RESULT pets=%d samples=%d inside=%d over25m=%d mean_dist=%.1f max_dist=%.1f stuck=%d catch_up_jumps=%d" % [
			pets.size(), _n, _in, _far, _off / maxf(1.0, _n), _max, _stuck.size(), jumps])
		return true
	return false
