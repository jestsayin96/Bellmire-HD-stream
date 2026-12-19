extends SceneTree
## Phase D balance: five heroes on floors 1, 10, 25, 50 (BAL_FLOORS), BAL_RUNS delves each, one floor a delve.
## outcome = cleared / fled / wiped / timeout, seconds of game time, heroes standing and dead.
## run: sh tools/test_run.sh --headless --fixed-fps 60 --script res://tools/_balance2.gd
const BANDS := {1: [3, 0], 10: [10, 2], 25: [18, 3], 50: [30, 5]}      # floor: [hero level, gear tier]
const PARTY := ["knight", "cleric", "ranger", "mage", "barbarian"]
var t: Node
var f := 0
var bands: Array = []
var bi := 0
var run_i := 0
var runs := 4
var d = null
var uids: Array = []
var t0 := 0
var sum := {}
var n_hero := 0

func _initialize() -> void:
	t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(t)
	var fl := OS.get_environment("BAL_FLOORS")
	for x in (fl.split(",") if fl != "" else ["1", "10", "25", "50"]):
		bands.append(int(x))
	if OS.get_environment("BAL_RUNS") != "":
		runs = int(OS.get_environment("BAL_RUNS"))

func _begin() -> void:
	var floor_no: int = bands[bi]
	var spec: Array = BANDS[floor_no]
	if OS.get_environment("BAL_STRONG") != "":      # a party well past the floor, best gear
		spec = [int(OS.get_environment("BAL_STRONG")), 5]
	uids = []
	for c in PARTY:
		n_hero += 1
		var uid := "bal%d" % n_hero
		t.chat_line(uid, "Bal%d" % n_hero, "!enlist " + c)
		var h: Dictionary = t.roster.get_hero(uid)
		h["level"] = spec[0]
		h["armour"] = spec[1]
		h["weapon"] = spec[1]
		uids.append(uid)
	d = load("res://scripts/delve.gd").new()
	d.town = t
	d.roster = t.roster
	d.lane = -20 - bi * 8 - run_i
	d.start_floor = floor_no
	d.max_floors = floor_no
	t.add_child(d)
	d.start(uids.duplicate())
	t0 = f

func _physics_process(_dt: float) -> bool:
	f += 1
	if f < 200:
		return false
	if d == null:
		_begin()
		return false
	var secs := (f - t0) / float(Engine.physics_ticks_per_second)
	var standing := 0
	var dead := 0
	for m in d.party:
		if float(m["hp"]) > 0.0:
			standing += 1
		if not bool(m["h"]["alive"]):
			dead += 1
	var out := ""
	if standing == 0:
		out = "wiped"
	elif String(d.state) in ["flee", "climb"] :
		out = "fled" if not d.dun.monsters.all(func(mo): return not is_instance_valid(mo) or mo.state == mo.S.DEAD) else "cleared"
	elif String(d.state) == "home":
		out = "cleared" if d.dun == null or not is_instance_valid(d.dun) or d.dun.monsters.all(func(mo): return not is_instance_valid(mo) or mo.state == mo.S.DEAD) else "fled"
	elif String(d.state) in ["descend", "down"]:
		out = "cleared"
	elif secs > 300.0:
		out = "timeout"
	if out == "" :
		return false
	var floor_no: int = bands[bi]
	var abil := 0
	for k in d.combat.used:
		abil += int(d.combat.used[k])
	var hp := 0.0
	var mx := 0.0
	var lord := -1.0
	for mo in d.dun.monsters:
		if is_instance_valid(mo):
			mx += mo.max_hp
			hp += maxf(0.0, mo.hp) if mo.state != mo.S.DEAD else 0.0
	if d.dun.lord != null and is_instance_valid(d.dun.lord):
		lord = maxf(0.0, d.dun.lord.hp) / d.dun.lord.max_hp
	var hhp := ""
	for m in d.party:
		hhp += "%s %.0f/%.0f dmg~%.0f hit+%d ac%d; " % [m["h"]["class"], m["hp"], m["max"], d._hero_damage(m["h"], false), t.roster.attack_bonus(m["h"]), t.roster.armour_class(m["h"])]
	var sw := 0
	var foe_hp := 0.0
	for m in d.party:
		sw += int(m.get("swing_n", 0))
	var alive_f := 0
	for mo in d.dun.monsters:
		if is_instance_valid(mo) and mo.state != mo.S.DEAD:
			alive_f += 1
			foe_hp += mo.hp
	print("[BALHP] left=%.2f lord_left=%.2f foes=%d total_hp=%.0f standing_foes=%d hp_now=%.0f swings=%d casts=%d/%d decided=%s" % [hp / maxf(1.0, mx), lord, d.dun.monsters.size(), mx, alive_f, foe_hp, sw, int(d.get("mana_casts")), int(d.get("scar_misfires")), d.decided])
	print("[BAL] floor=%d run=%d %s secs=%.0f standing=%d dead=%d abilities=%d block=%d dodge=%d" % [floor_no, run_i, out, secs, standing, dead, abil, d.combat.blocks, d.combat.dodges])
	if not sum.has(floor_no):
		sum[floor_no] = {"cleared": 0, "fled": 0, "wiped": 0, "timeout": 0, "dead": 0, "secs": 0.0}
	sum[floor_no][out] += 1
	sum[floor_no]["dead"] += dead
	sum[floor_no]["secs"] += secs
	d.queue_free()
	d = null
	run_i += 1
	if run_i >= runs:
		run_i = 0
		print("[BALSUM] floor=%d runs=%d %s" % [floor_no, runs, sum[floor_no]])
		bi += 1
		if bi >= bands.size():
			return true
	return false
