extends SceneTree
## new-hero rolls, 200k abilities old and new, species bonus included
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 2:
		return false
	var R = load("res://scripts/roster.gd")
	var r = R.new()
	for k in [0.0, 0.25]:
		R.high_reroll = k
		r.rng.seed = 7
		var c := [0, 0, 0]
		var n := 0
		var total := 0
		for i in 40000:
			var sp: String = r.SPECIES.keys()[i % r.SPECIES.size()] if "SPECIES" in r else ""
			var s: Dictionary = r._with_species(r.roll_stats("knight"), sp)
			for v in s.values():
				n += 1
				total += int(v)
				c[0] += int(v > 10)
				c[1] += int(v > 15)
				c[2] += int(v > 18)
		print("[STATS] %s above10=%.2f%% above15=%.2f%% above18=%.3f%% mean=%.2f" % ["old" if k == 0.0 else "new", 100.0 * c[0] / n, 100.0 * c[1] / n, 100.0 * c[2] / n, float(total) / n])
	r.free()
	quit()
	return true
