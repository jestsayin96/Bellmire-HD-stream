extends SceneTree
## U230: _trim_index logic. Headless-safe (no UI).
func _initialize() -> void:
	var fh := FeedHUD.new()
	var f := 0
	var a := [{"pri": 2}, {"pri": 0}]
	var r1 := fh._trim_index(a)
	if r1 != 1: f += 1
	var b := [{"pri": 0}, {"pri": 0}, {"pri": 0}]
	if fh._trim_index(b) != 0: f += 1
	var c := [{"pri": 1}, {"pri": 0}, {"pri": 2}]
	if fh._trim_index(c) != 1: f += 1
	var d := [{"pri": 0}, {"pri": 2}]
	if fh._trim_index(d) != 0: f += 1
	var ow := 0
	for i in range(0, maxi(1, a.size() - 1)):
		if int(a[i]["pri"]) < int(a[ow]["pri"]):
			ow = i
	print("U230_OLD_LOGIC_ON_CASE_A idx=%d (0 = the LEVEL UP trimmed = RED)" % ow)
	print("U230_TRIM r1=%d fails=%d" % [r1, f])
	print("U230_TRIM_", "OK" if f == 0 else "RED")
	quit()
