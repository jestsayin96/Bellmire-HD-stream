extends RefCounted
## fit_verified (master prompt 2, 18 Dec). A worn thing may be SOLD only if its shape passed tools/_fit_test.gd on
## both bodies; data/fit_verified.json is written from that test. What a hero already owns stays theirs.
## Titles, pets and plain goods are not worn on the body, so they are not gated here.

const FILE := "res://data/fit_verified.json"
static var _data := {}

static func _load() -> Dictionary:
	if _data.is_empty():
		var f := FileAccess.open(FILE, FileAccess.READ)
		var d: Variant = JSON.parse_string(f.get_as_text()) if f else null
		_data = d if d is Dictionary else {"shapes": [], "items": {}}
	return _data

static func items() -> Dictionary:
	return _load()["items"]

static func shape_ok(shape: String) -> bool:
	return (_load()["shapes"] as Array).has(shape)

## `item` is the items.json row for `key` (an accessory has a "slot", a cosmetic a "kind")
static func ok(key: String, item: Dictionary) -> bool:
	var worn := item.has("slot") or String(item.get("kind", "")) in ["hat", "banner"]
	if not worn:
		return true
	return shape_ok(String((_load()["items"] as Dictionary).get(key, "")))
