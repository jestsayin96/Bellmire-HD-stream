class_name LorePool
extends RefCounted
## Centralized variant-line picker for Chronicle flavor.
##
## Reads data/lore_lines.json once, caches it, and serves random variants
## with token substitution. Modules that were emitting hardcoded Chronicle
## strings can swap to LorePool.pick(...) with a fallback and get per-event
## variety on stream.
##
## Added FX-40 wire-up. Pools live at the top level of lore_lines.json
## alongside existing pools (bet_lines, errand_lines, shadow_extras_lines,
## etc.). Pattern: { "pool_key": { "variant_key": [str, str, ...] } }

const SOURCE_PATH := "res://data/lore_lines.json"

static var _lore: Dictionary = {}
static var _loaded: bool = false

static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(SOURCE_PATH, FileAccess.READ)
	if f == null:
		push_warning("LorePool: %s not found; all picks will fall back." % SOURCE_PATH)
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_lore = parsed

## Pick a random variant from pool_key.variant_key, substitute tokens, and
## return the result. If the pool or variant is missing, or the array is
## empty, the fallback string is returned (with tokens still substituted).
static func pick(pool_key: String, variant_key: String, tokens: Dictionary, fallback: String) -> String:
	_load()
	var pool: Dictionary = _lore.get(pool_key, {})
	var arr: Array = []
	if pool is Dictionary:
		var v = pool.get(variant_key, [])
		if v is Array:
			arr = v
	var line := ""
	if arr.is_empty():
		line = fallback
	else:
		line = String(arr[randi() % arr.size()])
	return _interpolate(line, tokens)

static func _interpolate(line: String, tokens: Dictionary) -> String:
	for k in tokens.keys():
		line = line.replace("{" + String(k) + "}", String(tokens[k]))
	return line
