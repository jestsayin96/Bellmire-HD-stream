extends SceneTree
## D-TL150: QA harness — gold-gated tier upgrades per docs/TOWN_ECONOMY.md.
##
## Test A: treasury 500g + score enough for tier 2 → tier rises 1→2, treasury drops to 0.
## Test B: treasury 1000g + score enough for tier 3 → tier stays 2 (needs 1500g), treasury unchanged.
##
## Run: Godot --headless --path . --script res://scripts/qa/town_economy_tier_rise.gd --quit-after 30

## ---- minimal FakeTown stub: just enough for Economy.check_town_level() ----
class StubTown extends Node3D:
	var people: Array = []
	var feed: Array = []
	func tag_feed(_kind: String, _who: Array = []) -> void:
		pass

var passed := 0
var failed := 0
var total  := 0

func _initialize() -> void:
	_run.call_deferred()

func _assert(label: String, condition: bool, detail: String = "") -> void:
	total += 1
	if condition:
		passed += 1
		print("  PASS  %s" % label)
	else:
		failed += 1
		var msg := "  FAIL  %s" % label
		if detail != "":
			msg += "  (%s)" % detail
		print(msg)

func _run() -> void:
	print("TOWN_ECONOMY TIER-RISE QA  (TL-150)")
	print("=" .repeat(55))

	# --- set up ---
	var town := StubTown.new()
	root.add_child(town)
	var eco := Economy.new()
	eco.town = town
	root.add_child(eco)

	# ---- TEST A: tier 1→2 with exactly 500g ----
	print("\nTest A: tier 1→2 with treasury=500, score≥120")
	eco.town_level = 1
	eco.treasury = 500
	eco.renown = 60          # town_score = 0*3 + 60*2 = 120  → level_for = 2
	var ret_a := eco.check_town_level()
	_assert("A1  town_level == 2",        eco.town_level == 2,
		"got %d" % eco.town_level)
	_assert("A2  treasury == 0",          eco.treasury == 0,
		"got %d" % eco.treasury)
	_assert("A3  return value > 0",       ret_a > 0,
		"got %d" % ret_a)
	_assert("A4  town_name == a hamlet",  eco.town_name == "a hamlet",
		"got '%s'" % eco.town_name)

	# ---- TEST B: tier 2→3 blocked (treasury < 1500) ----
	print("\nTest B: tier 2→3 blocked when treasury=1000 (need 1500)")
	town.feed.clear()
	eco.town_level = 2
	eco.treasury = 1000
	eco.renown = 88          # town_score = 0*3 + 88*2 = 176  → level_for = 3
	var ret_b := eco.check_town_level()
	_assert("B1  town_level stays 2",     eco.town_level == 2,
		"got %d" % eco.town_level)
	_assert("B2  treasury unchanged",     eco.treasury == 1000,
		"got %d" % eco.treasury)
	_assert("B3  return value == 0",      ret_b == 0,
		"got %d" % ret_b)

	# ---- TEST C: founding bypasses gold gate ----
	print("\nTest C: founding=true bypasses gold gate")
	town.feed.clear()
	eco.town_level = 1
	eco.treasury = 0
	eco.renown = 60          # score 120 → level_for = 2
	var ret_c := eco.check_town_level(true)
	_assert("C1  town_level == 2",        eco.town_level == 2,
		"got %d" % eco.town_level)
	_assert("C2  treasury still 0",       eco.treasury == 0,
		"got %d" % eco.treasury)
	_assert("C3  return value > 0",       ret_c > 0,
		"got %d" % ret_c)

	# ---- TEST D: multi-tier jump, partial upgrade ----
	print("\nTest D: score for tier 4, treasury 2000 (affords 1→2 @500 + 2→3 @1500, not 3→4)")
	town.feed.clear()
	eco.town_level = 1
	eco.treasury = 2000
	eco.renown = 116         # score 232 → level_for = 4
	var ret_d := eco.check_town_level()
	_assert("D1  town_level == 3",        eco.town_level == 3,
		"got %d" % eco.town_level)
	_assert("D2  treasury == 0",          eco.treasury == 0,
		"got %d (expected 2000-500-1500=0)" % eco.treasury)
	_assert("D3  return value == 2",      ret_d == 2,
		"got %d" % ret_d)

	# ---- summary ----
	print("\n" + "=" .repeat(55))
	print("RESULT: %d / %d passed" % [passed, total])
	if failed > 0:
		print("*** %d FAILED ***" % failed)
	else:
		print("ALL PASSED")
	print("")
	quit(failed)
