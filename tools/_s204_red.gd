extends SceneTree
## S204: snapshot_pub _town_block carries an additive `tiers` array [{part, name, tier, tier_max}]
## for the hub (H41 #stTiers) and the HUD (U251). Walks town levels 1..12 on a bare Economy and
## checks every row's shape against the hub's own validator (name 1..60, int tier 0..9,
## tier <= tier_max <= 9, <= 40 rows), that the wall / hall / well rows equal town_tiers' own
## answer at that level, that no row ever goes DOWN as the town grows, that plain houses are not
## listed and the three farms are one row, and that the list actually changes across the levels.
## Then forces the reader off and checks the key is ABSENT (the hub's honest "not yet"), not [].
## One verdict line; red if anything fails.
func _init() -> void:
	var bad: Array = []
	var tt = preload("res://scripts/town_tiers.gd").new()
	if not tt.setup():
		print("S204_RED FAIL reader_setup")
		quit(1)
		return
	var pub := SnapshotPublisher.new()
	pub._tiers_tried = true          # RED PROBE: the reader never loads
	var eco := Economy.new()
	eco.town = _FakeTown.new()         # population() walks town.people; a bare Economy has no town
	var hall: Dictionary = {}
	for b in tt.layout.get("buildings", []):
		if String(b.get("landmark", "")) == "lm_hall":
			hall = b
	var last: Dictionary = {}
	var sig: Array = []
	for lv in range(1, 13):
		eco.town_level = lv
		var blk: Dictionary = pub._town_block(eco)
		if not (blk.get("tiers") is Array):
			bad.append("no_tiers_L%d" % lv)
			continue
		var rows: Array = blk["tiers"]
		if rows.is_empty() or rows.size() > 40:
			bad.append("size_L%d_%d" % [lv, rows.size()])
		var by: Dictionary = {}
		var farms := 0
		for r in rows:
			if not (r is Dictionary) or not (r.has("part") and r.has("name") and r.has("tier") and r.has("tier_max")):
				bad.append("shape_L%d" % lv)
				continue
			var n := String(r["name"])
			var t: int = r["tier"]
			var m: int = r["tier_max"]
			if n == "" or n.length() > 60 or t < 0 or t > 9 or m < t or m > 9:
				bad.append("range_L%d_%s" % [lv, r["part"]])
			if String(r["part"]).begins_with("b") and String(r["part"]) != hall.get("id", "") and not ["b"].has(String(r["part"])):
				var e = tt.layout["buildings"].filter(func(x): return String(x.get("id", "")) == String(r["part"]))
				if e.is_empty() or String(e[0].get("landmark", "")) == "":
					bad.append("plain_house_L%d_%s" % [lv, r["part"]])
			if n.findn("farm") >= 0 or n.findn("plot") >= 0:
				farms += 1
			by[String(r["part"])] = t
			if last.has(String(r["part"])) and t < int(last[String(r["part"])]):
				bad.append("went_down_L%d_%s" % [lv, r["part"]])
			last[String(r["part"])] = t
		if farms > 1:
			bad.append("farms_%d_L%d" % [farms, lv])
		if int(by.get("wall", -1)) != int(tt.tier_of({"family": "wall", "level": 1}, lv)):
			bad.append("wall_L%d" % lv)
		if int(by.get(String(hall.get("id", "?")), -1)) != int(tt.tier_of(hall, lv)):
			bad.append("hall_L%d" % lv)
		if int(by.get("well_to_fountain", -1)) != int(tt.stage_index("well_to_fountain", lv)):
			bad.append("well_L%d" % lv)
		if JSON.parse_string(JSON.stringify(blk)) == null:
			bad.append("json_L%d" % lv)
		sig.append(JSON.stringify(rows))
		print("S204 L", lv, " rows=", rows.size(), " ", ", ".join(rows.map(func(r): return "%s %d/%d" % [r["name"], r["tier"], r["tier_max"]])))
	var distinct := {}
	for s in sig:
		distinct[s] = true
	if distinct.size() < 3:
		bad.append("list_never_changes_%d" % distinct.size())
	# the absent case: no reader -> NO key (the hub says "not yet"), never an empty list
	var off := SnapshotPublisher.new()
	off._tiers_tried = true
	eco.town_level = 5
	if off._town_block(eco).has("tiers"):
		bad.append("key_present_without_reader")
	off.free()
	eco.town.free()
	pub.free()
	eco.free()
	print("S204_RED %s levels=12 distinct=%d bad=%s" % ["OK" if bad.is_empty() else "FAIL", distinct.size(), str(bad)])
	quit(0 if bad.is_empty() else 1)

class _FakeTown extends Node3D:
	var people: Array = []
