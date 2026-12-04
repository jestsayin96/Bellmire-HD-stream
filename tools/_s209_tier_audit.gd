extends SceneTree
## S209: Tier mesh audit. Verifies every building family's mesh coverage and
## the full changes() pipeline across all 12 levels. Runs headless:
##   <godot> --headless --path . --script res://tools/_s209_tier_audit.gd
## Prints: family coverage table, works family status, changes() per-level
## summary, and ONE verdict line: S209_TIER_AUDIT OK|FAIL <detail>.
const TT := preload("res://scripts/town_tiers.gd")
const BUILDINGS := "res://assets/buildings/"

func _init() -> void:
	var tt := TT.new()
	var fails: Array = []
	if not tt.setup():
		print("S209_TIER_AUDIT FAIL setup: town_buildings or bellmire.json did not load")
		quit(1)
		return

	# --- 1. Catalogue every distinct family from layout buildings ---
	var families: Dictionary = {}  # family_name -> {1: bool, 2: bool, 3: bool}
	for kind in ["building", "site"]:
		var arr = tt.layout.get(kind + "s", [])
		if not (arr is Array):
			continue
		for e in arr:
			if not (e is Dictionary):
				continue
			var fam := tt.family_of(e, kind)
			if fam == "":
				continue
			if not families.has(fam):
				families[fam] = {}

	# Check mesh existence for each family at each tier
	var total_slots := 0
	var filled_slots := 0
	var mesh_families: Array = []
	var no_mesh_families: Array = []
	print("--- TIER MESH COVERAGE ---")
	print("%-20s  t1    t2    t3    mesh_for(t3)" % "FAMILY")
	var sorted_fams: Array = families.keys()
	sorted_fams.sort()
	for fam in sorted_fams:
		var row := "%-20s" % fam
		var has_any := false
		for t in [1, 2, 3]:
			total_slots += 1
			var p := BUILDINGS + "town_%s_t%d.glb" % [fam, t]
			var exists := FileAccess.file_exists(p + ".import")
			row += "  %-4s" % ("YES" if exists else " - ")
			if exists:
				filled_slots += 1
				has_any = true
		# Test mesh_for with a mock entry
		var mock := {"id": "audit_" + fam, "family": fam, "shape": "a", "district": "test", "level": 1}
		var resolved := tt.mesh_for(mock, 3)
		row += "  " + (resolved.get_file() if resolved != "" else "(none)")
		print(row)
		if has_any:
			mesh_families.append(fam)
		else:
			no_mesh_families.append(fam)
	print("")
	print("MESH COVERAGE: %d/%d slots filled (%d families with meshes, %d without)" % [
		filled_slots, total_slots, mesh_families.size(), no_mesh_families.size()])
	if no_mesh_families.size() > 0:
		print("NO MESHES: %s" % ", ".join(no_mesh_families))
	# --- 1b. Mesh files on disk with no layout entry ---
	var disk_families: Dictionary = {}
	var dir := DirAccess.open(ProjectSettings.globalize_path(BUILDINGS))
	if dir:
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if fname.begins_with("town_") and fname.ends_with(".glb"):
				# Parse family from town_<family>_t<N>.glb
				var base := fname.trim_prefix("town_").trim_suffix(".glb")
				var last_t := base.rfind("_t")
				if last_t > 0:
					var fam_name := base.substr(0, last_t)
					var tier_str := base.substr(last_t + 2)
					if tier_str.is_valid_int():
						if not disk_families.has(fam_name):
							disk_families[fam_name] = []
						(disk_families[fam_name] as Array).append(int(tier_str))
			fname = dir.get_next()
		dir.list_dir_end()
	var orphan_fams: Array = []
	for df in disk_families:
		if not families.has(df):
			orphan_fams.append(df)
	if orphan_fams.size() > 0:
		orphan_fams.sort()
		print("MESHES ON DISK BUT NOT IN LAYOUT (placed by show_level, not bellmire.json):")
		for of in orphan_fams:
			var tiers_arr: Array = disk_families[of]
			tiers_arr.sort()
			print("  %-20s tiers: %s" % [of, str(tiers_arr)])
		print("")
	else:
		print("All disk mesh families are in the layout.\n")

		print("")

	# --- 2. Works families status ---
	var works_keys := ["street_works", "market_works", "craft_works", "garrison_works", "harbour_works", "commons_works"]
	print("--- WORKS FAMILIES ---")
	var works_total := 0
	var works_with_tiers := 0
	for wk in works_keys:
		var wd = tt.tb.get(wk, {})
		if not (wd is Dictionary):
			print("%-18s  MISSING from town_buildings" % wk)
			fails.append("%s missing from town_buildings" % wk)
			continue
		var subs: Array = []
		for sub_id in (wd as Dictionary):
			if sub_id.begins_with("_"):
				continue
			var sd = wd[sub_id]
			if sd is Dictionary and (sd as Dictionary).get("tiers") is Array:
				subs.append(sub_id)
				works_total += 1
				var tiers_arr = sd["tiers"]
				if (tiers_arr as Array).size() >= 1:
					works_with_tiers += 1
		print("%-18s  %d sub-features: %s" % [wk, subs.size(), ", ".join(subs)])
	print("WORKS TOTAL: %d sub-features, %d with tier data" % [works_total, works_with_tiers])
	print("")

	# --- 3. Changes() pipeline across all 12 levels ---
	print("--- LEVEL TRANSITIONS ---")
	print("%-8s  %-6s  %-8s  %-8s  %-8s" % ["LEVEL", "TOTAL", "MESHED", "WORKS", "CRIED"])
	var grand_total := 0
	var grand_meshed := 0
	var grand_works := 0
	var grand_cried := 0
	for L in range(1, 12):
		var ch: Array = tt.changes(L, L + 1)
		var meshed := 0
		var works_count := 0
		var cried := 0
		for c in ch:
			if String(c.get("mesh", "")) != "":
				meshed += 1
			if String(c.get("kind", "")) in works_keys:
				works_count += 1
			if String(c.get("crier", "")) != "":
				cried += 1
		print("%-8s  %-6d  %-8d  %-8d  %-8d" % ["%d->%d" % [L, L+1], ch.size(), meshed, works_count, cried])
		grand_total += ch.size()
		grand_meshed += meshed
		grand_works += works_count
		grand_cried += cried
	print("%-8s  %-6d  %-8d  %-8d  %-8d" % ["TOTAL", grand_total, grand_meshed, grand_works, grand_cried])
	print("")

	# --- 4. Consistency checks ---
	# Every building with a mesh at tier 3 should also resolve at tier 1 and 2
	for fam in mesh_families:
		var mock := {"id": "check_" + fam, "family": fam, "shape": "a", "district": "test", "level": 1}
		for t in [1, 2, 3]:
			var m := tt.mesh_for(mock, t)
			if m == "":
				fails.append("mesh_for(%s, %d) empty despite family having meshes" % [fam, t])

	# No tier-1 crier (entering tier 1 is the starting state, not a progression)
	var ch1: Array = tt.changes(0, 1)
	for c in ch1:
		if String(c.get("crier", "")) != "" and int(c.get("tier", 0)) <= 1:
			if String(c.get("kind", "")) in ["building", "site"]:
				fails.append("tier-1 crier on %s/%s" % [c.get("kind", ""), c.get("id", "")])

	# Changes going down must be empty
	for L in range(2, 13):
		if tt.changes(L, L - 1).size() != 0:
			fails.append("changes(%d,%d) not empty going down" % [L, L - 1])

	if grand_total == 0:
		fails.append("no changes at all across levels 1..12")

	# --- Verdict ---
	if fails.is_empty():
		print("S209_TIER_AUDIT OK mesh=%d/%d works=%d changes=%d cried=%d" % [
			filled_slots, total_slots, works_total, grand_total, grand_cried])
	else:
		print("S209_TIER_AUDIT FAIL %s" % "; ".join(fails))
	quit(0 if fails.is_empty() else 1)
