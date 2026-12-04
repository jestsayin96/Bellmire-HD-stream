extends SceneTree
## S183 - System 41's engine reader (Economy.s41 / roll_drops / haul_drops / craft_refusal),
## offline and headless. Checks the real files load with real counts (a vacuous pass over an
## empty dict is a FAIL), seeded rolls repeat, every refusal reason fires, and the gate can go
## RED: a craft with nothing in the stash must refuse. Prints S41_TEST OK n of n / FAIL.

var _fails := 0
var _n := 0

func _check(name: String, ok: bool) -> void:
    _n += 1
    print(("PASS " if ok else "FAIL ") + name)
    if not ok:
        _fails += 1

func _initialize() -> void:
    var mats := Economy.materials()
    var recs := Economy.recipes()
    var drops: Dictionary = Economy.s41()["drops"]
    _check("materials load (%d)" % mats.size(), mats.size() >= 11)
    _check("recipes load (%d)" % recs.size(), recs.size() >= 30)
    _check("miniboss drop rows (%d)" % drops.get("miniboss", {}).size(), drops.get("miniboss", {}).size() >= 20)
    var items := Economy.items_data()
    var bad_out := 0
    var bad_mat := 0
    var checked := 0
    var eq: Dictionary = items.get("equipment", {})
    for k: String in recs:
        checked += 1
        var o := String(recs[k].get("output", ""))
        var hit := false
        for cat: String in eq:      # equipment is nested by category: weapons / armour / ...
            if eq[cat] is Dictionary and (eq[cat] as Dictionary).has(o):
                hit = true
        if not hit:
            bad_out += 1
        for m: String in recs[k].get("materials", {}):
            if not mats.has(m):
                bad_mat += 1
    _check("every recipe checked (%d) and output is an items.json equipment key (bad %d)" % [checked, bad_out], checked == recs.size() and checked > 0 and bad_out == 0)
    _check("every recipe material is a material (bad %d)" % bad_mat, bad_mat == 0)
    var a := RandomNumberGenerator.new(); a.seed = 41
    var b := RandomNumberGenerator.new(); b.seed = 41
    var da := Economy.miniboss_drops("tanner", a)
    var db := Economy.miniboss_drops("tanner", b)
    _check("seeded miniboss roll repeats %s" % str(da), da == db)
    var total := 0
    var rng := RandomNumberGenerator.new(); rng.seed = 7
    for i in 200:
        total += int(Economy.miniboss_drops("tanner", rng).get("tanned_hide", 0))
    _check("tanner drops tanned_hide over 200 kills (%d)" % total, total > 200)
    _check("unknown miniboss drops nothing", Economy.miniboss_drops("no_such_mb", rng).is_empty())
    var ore := 0
    for i in 200:
        ore += int(Economy.haul_drops({"ore": 3.0, "stone": 2.0}, rng).get("iron_ore", 0))
    _check("an ore haul yields iron_ore (%d over 200)" % ore, ore > 0)
    _check("an empty haul yields nothing", Economy.haul_drops({"ore": 0.0}, rng).is_empty())
    var k0 := "w_blade_ironmonger"
    var r0: Dictionary = recs.get(k0, {})
    var full: Dictionary = (r0.get("materials", {}) as Dictionary).duplicate()
    var g0 := int(r0.get("gold", 0))
    var lv0 := int(r0.get("smithy_level", 1))
    _check("a full stash at the right level may craft", Economy.craft_refusal(k0, full, g0, lv0) == "")
    _check("RED ARM: an empty stash refuses", Economy.craft_refusal(k0, {}, 9999, 9).begins_with("Not enough"))
    _check("too little gold refuses", Economy.craft_refusal(k0, full, g0 - 1, lv0).begins_with("The smith wants"))
    _check("unknown pattern refuses", Economy.craft_refusal("nope", full, 9999, 9) != "")
    var hi := ""
    for k: String in recs:
        if int(recs[k].get("smithy_level", 1)) > 1:
            hi = k
            break
    _check("a low smithy refuses a higher pattern (%s)" % hi, hi != "" and Economy.craft_refusal(hi, recs[hi]["materials"], 9999, 1).begins_with("That wants"))
    print("S41_TEST %s %d of %d" % ["OK" if _fails == 0 else "FAIL", _n - _fails, _n])
    quit(0 if _fails == 0 else 1)
