extends Node
## FX-26: Town Events aggregator. Collects what the town can say about its events into the
## `town_events` list the hub's Events tab reads: {name, kind, status, day, ends_in, ...}.
## Live entries (status "open") come from the festival, the rally and the raid in flight; "Recent"
## entries are made here by watching those three end (bounded), plus the raids-held total.
## No class_name on purpose (headless runs do not register them); town mounts it with load().new().

const MAX_PAST := 8
const OUTCOME_STATUS := {"VICTORY": "turned", "TOWN_WIPE": "lost", "TIMEOUT_DRAW": "over"}

var town: Node
var _past: Array = []            # newest first, each a finished {name, kind, status, day}
var _was_raid := false
var _last_raid_name := ""
var _was_rally := false
var _last_rally_name := ""
var _t := 0.0
var _bag_t := 5.0               # FX-47: bag expiry check, every BAG_EVERY seconds
const BAG_EVERY := 10.0
const BAG_LINES := [
	"%s's bag of %s was never fetched. The reclaim window closed, and the floor kept it.",
	"Nobody claimed %s's bag (%s). Its time ran out in the dark.",
	"The week is up: %s's bag of %s is lost to the delve for good.",
	"%s never came back for the bag (%s). The stones have it now.",
]

func setup(t: Node) -> void:
	town = t
	print("EVENTS_PUB on: FX-26 (festival, rally and raid feed the Events tab)")

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or town == null:
		return
	_t = 1.0
	_watch()
	_bag_t -= 1.0
	if _bag_t <= 0.0:
		_bag_t = BAG_EVERY
		_expire_bags()

## The festival reports its own end (town._end_festival): it is short, and a poll can miss it.
func festival_ended(fest_name: String) -> void:
	_push_past({"name": fest_name if fest_name != "" else "A festival", "kind": "festival", "status": "ended"})

## Edge-detect the raid and the rally so a finished one lands in "Recent".
func _watch() -> void:
	var rs := _raid()
	var raid_on := bool(rs.get("active", false))
	if raid_on:
		_last_raid_name = String(rs.get("name", "Raid"))
	if _was_raid and not raid_on:
		var outcome := String(town.raids.get("_raid_outcome")) if town.get("raids") != null else ""
		_push_past({"name": _last_raid_name if _last_raid_name != "" else "A raid", "kind": "raid", "status": String(OUTCOME_STATUS.get(outcome, "over"))})
	_was_raid = raid_on
	var rd := _rally()
	var rally_on := bool(rd.get("rally_active", false))
	if rally_on:
		_last_rally_name = "Rally: " + String(rd.get("rally_boss", "the gate"))
	if _was_rally and not rally_on:
		_push_past({"name": _last_rally_name, "kind": "dragon", "status": "ended"})
	_was_rally = rally_on

## FX-47: a death bag the owner never reclaimed leaves a Chronicle line when its window closes (max 3 a pass).
func _expire_bags() -> void:
	var r: Variant = town.get("roster") if town else null
	if r == null or not r.has_method("expire_reclaims"):
		return
	var said := 0
	for bag in r.expire_reclaims():
		if said >= 3:
			break
		var inside: Array = []
		if int(bag.get("gold", 0)) > 0:
			inside.append("%d gold" % int(bag["gold"]))
		if int(bag.get("potions", 0)) > 0:
			inside.append("%d potion%s" % [int(bag["potions"]), "" if int(bag["potions"]) == 1 else "s"])
		if int(bag.get("oil", 0)) > 0:
			inside.append("%d oil" % int(bag["oil"]))
		var nm := String(bag.get("name", "A hero"))
		var line: String = String(BAG_LINES[absi(hash(String(bag.get("id", nm)))) % BAG_LINES.size()]) % [nm, ", ".join(inside)]
		if town.has_method("chronicle_line"):
			town.chronicle_line(line, "loot", [nm])
		print("[DEATH-BAG-EXPIRED] hero=%s bag=%s" % [nm, String(bag.get("id", ""))])
		said += 1

func _push_past(ev: Dictionary) -> void:
	ev["day"] = _day()
	_past.push_front(ev)
	if _past.size() > MAX_PAST:
		_past.resize(MAX_PAST)

func _day() -> int:
	var e: Variant = town.get("economy") if town else null
	return int(e.day) if e != null else 0

func _raid() -> Dictionary:
	var r: Variant = town.get("raids") if town else null
	if r != null and r.has_method("current_raid_summary"):
		return r.current_raid_summary()
	return {}

func _rally() -> Dictionary:
	var ra: Variant = town.get("rally") if town else null
	if ra != null and ra.has_method("snapshot_data"):
		return ra.snapshot_data()
	return {}

static func _mmss(secs: int) -> String:
	return "%d:%02d" % [secs / 60, secs % 60]

## The hub's Events tab list: live first, then what just ended, then the raids-held total.
func collect() -> Array:
	var out: Array = []
	if town == null:
		return out
	if bool(town.get("festival")):
		var fl := int(float(town.get("_fest_left")))
		out.append({"name": String(town.get("festival_name")) if String(town.get("festival_name")) != "" else "A festival", "kind": "festival", "status": "open", "day": _day(), "ends_in": _mmss(fl) if fl > 0 else ""})
	var rd := _rally()
	if bool(rd.get("rally_active", false)):
		out.append({"name": "Rally: " + String(rd.get("rally_boss", "the gate")), "kind": "dragon", "status": "open", "day": _day(), "ends_in": _mmss(int(rd.get("rally_time", 0)))})
	var dg = town.get("dragon_event")
	if dg != null and bool(dg.get("active")):
		out.append({"name": "Dragon attack: " + String(dg.get("dragon_name")), "kind": "dragon", "status": "open", "day": _day(), "ends_in": _mmss(int(dg.get("time_left")))})
	var rs := _raid()
	if bool(rs.get("active", false)):
		out.append({"name": String(rs.get("name", "Raid")), "kind": "raid", "status": "open", "day": _day(), "ends_in": _mmss(int(rs.get("left", 0)))})
	for ev in _past:
		out.append((ev as Dictionary).duplicate())
	var held := int(town.raids.get("raids_turned")) if town.get("raids") != null else 0
	if held > 0:
		out.append({"name": "Raids turned back so far: %d" % held, "kind": "raid", "status": "over"})
	return out

func snapshot_data() -> Dictionary:
	return {"town_events": collect()}
