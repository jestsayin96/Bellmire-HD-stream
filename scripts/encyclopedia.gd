extends Node
## FX-54: System 41 Encyclopedia - the Ledger of Things. A per-hero tracker of which drops, materials and
## recipes the hero has met, and how often. Content lives in data/drops.json, materials.json and recipes.json
## (read through Economy's static readers); this module only counts encounters and shapes the hub's arrays.
##
## Progressive discovery (Mr E, Nov 27): a silhouette ({known:false}) until the 1st encounter, a named entry
## after 1, and the full entry (source, rarity, uses...) after SEEN_FULL (5) encounters.
## State lives on the hero dict as h["ency"] = {drops:{id:n}, materials:{id:n}, recipes:{id:n}}, so it saves
## and loads with the roster. No class_name (headless runs do not register them); town mounts it via load().

const SEEN_KNOWN := 1
const SEEN_FULL := 5
const KINDS := ["drops", "materials", "recipes"]

var town: Node
static var _gear_names: Dictionary = {}      # equipment id -> display name (items.json weapons + armour)
static var _drop_rows: Array = []            # [{id, material, source, place}] built once from drops.json

func setup(t: Node) -> void:
	town = t

## One encounter. kind is "drops" | "materials" | "recipes"; key is the entry id. Returns the new count.
func note(user_id: String, kind: String, key: String, n: int = 1) -> int:
	if not (kind in KINDS) or key == "":
		return 0
	var r: Variant = town.get("roster") if town != null else null
	var h: Dictionary = r.get_hero(user_id) if r != null else {}
	if h.is_empty():
		return 0
	var e: Dictionary = h.get("ency", {})
	var bucket: Dictionary = e.get(kind, {})
	bucket[key] = int(bucket.get(key, 0)) + maxi(1, n)
	e[kind] = bucket
	h["ency"] = e
	return int(bucket[key])

func seen(h: Dictionary, kind: String, key: String) -> int:
	var e: Variant = h.get("ency", {})
	if not (e is Dictionary):
		return 0
	var b: Variant = (e as Dictionary).get(kind, {})
	return int((b as Dictionary).get(key, 0)) if b is Dictionary else 0

# ---- content, built once ------------------------------------------------------------------------------------------
static func _gear() -> Dictionary:
	if _gear_names.is_empty():
		var f := FileAccess.open("res://data/items.json", FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		if d is Dictionary:
			var eq: Dictionary = (d as Dictionary).get("equipment", {})
			for sec in ["weapons", "armour"]:
				var rows: Variant = eq.get(sec, {})
				if rows is Dictionary:
					for k in rows:
						if rows[k] is Dictionary:
							_gear_names[String(k)] = String(rows[k].get("name", k))
		if _gear_names.is_empty():
			_gear_names["_"] = "_"
	return _gear_names

static func _mat_name(key: String) -> String:
	return String(Economy.materials().get(key, {}).get("name", key.replace("_", " ").capitalize()))

static func _drops() -> Array:
	if _drop_rows.is_empty():
		var d: Dictionary = Economy.s41().get("drops", {})
		for mb in (d.get("miniboss", {}) as Dictionary):
			var who := String(Delve.MB_NAME.get(mb, String(mb).capitalize()))
			for e in d["miniboss"][mb]:
				_drop_rows.append({"id": "mb:%s:%s" % [mb, e["material"]], "material": String(e["material"]), "source": who, "place": "the dungeon"})
		for fi in (d.get("fishing", {}) as Dictionary):
			for e in d["fishing"][fi]:
				_drop_rows.append({"id": "fish:%s:%s" % [fi, e["material"]], "material": String(e["material"]), "source": String(fi).replace("_", " "), "place": "the water"})
		for m in (d.get("floor_haul", {}) as Dictionary):
			_drop_rows.append({"id": "haul:%s" % m, "material": String(m), "source": "a delve's haul of " + String(d["floor_haul"][m].get("good", "goods")), "place": "the dungeon floors"})
		if _drop_rows.is_empty():
			_drop_rows.append({"id": "_", "material": "_", "source": "_", "place": "_"})
	return _drop_rows

# ---- the hub's three arrays --------------------------------------------------------------------------------------
func hero_snapshot(user_id: String) -> Dictionary:
	var r: Variant = town.get("roster") if town != null else null
	var h: Dictionary = r.get_hero(user_id) if r != null else {}
	var drops: Array = []
	for row in _drops():
		if row["id"] == "_":
			continue
		var n := seen(h, "drops", row["id"])
		if n < SEEN_KNOWN:
			drops.append({"known": false})
			continue
		var it := {"known": true, "name": _mat_name(row["material"]), "seen": n}
		if n >= SEEN_FULL:
			it["source"] = row["source"]
			it["place"] = row["place"]
			it["rarity"] = String(Economy.materials().get(row["material"], {}).get("rarity", ""))
		drops.append(it)
	var mats: Array = []
	var recs_all: Dictionary = Economy.recipes()
	var held: Dictionary = h.get("materials", {}) if h.get("materials", {}) is Dictionary else {}
	for mk in Economy.materials():
		var n := seen(h, "materials", String(mk))
		if n < SEEN_KNOWN:
			mats.append({"known": false})
			continue
		var m: Dictionary = Economy.materials()[mk]
		var it := {"known": true, "name": String(m.get("name", mk)), "seen": n, "have": int(held.get(mk, 0))}
		if n >= SEEN_FULL:
			it["recipe_count"] = (m.get("feeds", []) as Array).size()
			it["rarity"] = String(m.get("rarity", ""))
			var srcs: Array = []
			for s in m.get("sources", []):
				srcs.append(String(s.get("kind", "")).replace("_", " "))
			it["source"] = ", ".join(srcs)
		mats.append(it)
	var recs: Array = []
	for rk in recs_all:
		var n := seen(h, "recipes", String(rk))
		if n < SEEN_KNOWN:
			recs.append({"known": false})
			continue
		var rc: Dictionary = recs_all[rk]
		var it := {"known": true, "name": String(_gear().get(String(rc.get("output", rk)), rk)), "seen": n}
		if n >= SEEN_FULL:
			it["makes"] = it["name"]
			var parts: Array = []
			var lack: Array = []
			var need: Dictionary = rc.get("materials", {})
			for mk in need:
				parts.append("%d %s" % [int(need[mk]), _mat_name(String(mk))])
				if int(held.get(mk, 0)) < int(need[mk]):
					lack.append("%d more %s" % [int(need[mk]) - int(held.get(mk, 0)), _mat_name(String(mk))])
			it["needs"] = ", ".join(parts)
			it["tier"] = int(rc.get("tier", 1))
			it["place"] = "the smithy (level %d)" % int(rc.get("smithy_level", 1))
			it["have_all"] = lack.is_empty()
			if not lack.is_empty():
				it["lack"] = ", ".join(lack)
		recs.append(it)
	return {"encyclopedia_drops": drops, "encyclopedia_materials": mats, "encyclopedia_recipes": recs}
