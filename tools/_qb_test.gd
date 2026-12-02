extends SceneTree
## S221: Quest board rotation verifier — deterministic daily rotation test.
## Loads Town.tscn, forces economy.day to several values, calls _qb_rotate,
## verifies: (a) different days produce different boards, (b) rank cap filters,
## (c) determinism (same day = same board), (d) ≤ QB_BOARD_SIZE quests posted.

var _t: Node3D
var _f := 0
var _fail := false

func _initialize() -> void:
	_t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(_t)

func _process(_dt: float) -> bool:
	_f += 1
	if _f < 5:
		return false
	if _f == 5:
		_run_tests()
		if _fail:
			print("QB_TEST FAIL")
		else:
			print("QB_TEST OK")
		quit()
		return true
	return false

func _run_tests() -> void:
	if not _t or not _t.economy:
		print("FAIL: town or economy not ready")
		_fail = true
		return
	_t._qb_load()
	var quests = _t._qb_data.get("quests", [])
	var exists_count := 0
	for q in quests:
		if q is Dictionary and String(q.get("mechanic_state", "")) == "exists":
			exists_count += 1
	print("  quest_board.quests total: %d, exists: %d" % [quests.size(), exists_count])
	if exists_count == 0:
		print("FAIL: no quests with mechanic_state=exists")
		_fail = true
		return

	# Test 1: different days produce different boards
	var boards: Dictionary = {}
	var test_days := [1, 2, 3, 10, 50, 100, 365, 730]
	_t.economy.town_level = 13
	for d in test_days:
		_t.economy.day = d
		_t._qb_day = -1
		_t._qb_posted = []
		_t._qb_rotate()
		var ids: Array = []
		for q in _t._qb_posted:
			ids.append(String(q.get("id", "")))
		ids.sort()
		boards[d] = ids
		print("  day %d: posted %d quests, ids=%s" % [d, _t._qb_posted.size(), str(ids)])

	var all_same := true
	var first_ids = boards[test_days[0]]
	for d in test_days:
		if boards[d] != first_ids:
			all_same = false
			break
	if all_same:
		print("FAIL: all days produced identical boards")
		_fail = true
	else:
		print("  PASS: different days produce different boards")

	var unique: Array = []
	for d in test_days:
		if not unique.has(boards[d]):
			unique.append(boards[d])
	print("  unique boards from %d days: %d" % [test_days.size(), unique.size()])

	# Test 2: determinism
	_t.economy.day = 42
	_t._qb_day = -1
	_t._qb_posted = []
	_t._qb_rotate()
	var run1: Array = []
	for q in _t._qb_posted:
		run1.append(String(q.get("id", "")))
	run1.sort()
	_t._qb_day = -1
	_t._qb_posted = []
	_t._qb_rotate()
	var run2: Array = []
	for q in _t._qb_posted:
		run2.append(String(q.get("id", "")))
	run2.sort()
	if run1 == run2:
		print("  PASS: deterministic — same day = same board")
	else:
		print("FAIL: not deterministic")
		_fail = true

	# Test 3: board size
	var max_posted := 0
	for d in test_days:
		_t.economy.day = d
		_t._qb_day = -1
		_t._qb_posted = []
		_t._qb_rotate()
		max_posted = maxi(max_posted, _t._qb_posted.size())
	if max_posted > _t.QB_BOARD_SIZE:
		print("FAIL: posted %d > QB_BOARD_SIZE %d" % [max_posted, _t.QB_BOARD_SIZE])
		_fail = true
	else:
		print("  PASS: board size <= %d (max: %d)" % [_t.QB_BOARD_SIZE, max_posted])

	# Test 4: rank cap at level 1 (F only)
	_t.economy.town_level = 1
	_t.economy.day = 1
	_t._qb_day = -1
	_t._qb_posted = []
	_t._qb_rotate()
	var bad_rank := false
	for q in _t._qb_posted:
		var rank := String(q.get("rank", "F"))
		if rank != "F":
			print("FAIL: level 1 posted rank %s (expected F only)" % rank)
			bad_rank = true
			_fail = true
	if not bad_rank and _t._qb_posted.size() > 0:
		print("  PASS: level 1 filters to F-rank only (%d posted)" % _t._qb_posted.size())
	elif _t._qb_posted.size() == 0:
		print("  NOTE: 0 F-rank quests at level 1")

	# Test 5: rank cap at level 5 (D cap)
	_t.economy.town_level = 5
	_t.economy.day = 10
	_t._qb_day = -1
	_t._qb_posted = []
	_t._qb_rotate()
	var rank_order := ["F", "E", "D", "C", "B", "A", "S"]
	var cap_d := rank_order.find("D")
	for q in _t._qb_posted:
		var rank := String(q.get("rank", "F"))
		var ri := rank_order.find(rank)
		if ri > cap_d:
			print("FAIL: level 5 posted rank %s (cap D)" % rank)
			_fail = true
	if not _fail:
		print("  PASS: level 5 rank cap correct (%d posted)" % _t._qb_posted.size())
