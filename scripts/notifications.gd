class_name Notifications
extends Node
## S282: Hub Notifications (System 36) — per-hero event feed for the hub.
##
## Every notable event (level up, rare item find, death, achievement unlock, bounty
## completion, scout report, crafting milestone, season reward) pushes a short
## notification into the hero's queue. The hub reads the queue from the snapshot and
## shows an inbox / notification bell.
##
## The queue is capped at MAX_NOTES per hero (oldest fall off). hero_snapshot() exports
## the unread count and the last EXPORT_NOTES entries each snapshot cycle. The hub can
## mark notifications read via the action queue (kind: notify_read).
##
## Other systems push notifications by calling town.notifications.push(h, type, text).
## The notification dict: {type, text, at (unix timestamp), read (bool)}.

const MAX_NOTES := 50          # per hero — oldest pruned when exceeded
const EXPORT_NOTES := 20       # sent to hub each snapshot cycle

## Notification types — the hub uses these for icon/colour mapping.
const TYPES := [
	"level_up",        # hero gained a level
	"item_found",      # rare or better item found in a delve
	"death",           # hero died (dropped bag, respawn)
	"achievement",     # deed / achievement unlocked
	"bounty_done",     # bounty completed and claimed
	"bounty_failed",   # bounty abandoned or expired
	"scout_done",      # scouting report returned
	"craft_done",      # crafting operation completed
	"gold_earned",     # notable gold event (bounty reward, raid loot)
	"party_change",    # joined or left a party
	"raid_survived",   # survived a town raid
	"season_reward",   # end-of-season prestige reward
	"quest_done",      # quest completed
	"errand_done",     # errand completed
	"general",         # catch-all for miscellaneous events
]

var town: Node

# S300: notification_lines from data/lore_lines.json (C-359 content).
var _lines: Dictionary = {}
var _lines_alt: Dictionary = {}
var _lines_tried := false

func setup(t: Node) -> void:
	town = t

## S300: lazy-load notification_lines from lore_lines.json (C-359 content).
## Template text for each notification type, plus alt pool (C-372).
func _lines_ready() -> bool:
	if not _lines.is_empty():
		return true
	if _lines_tried:
		return false
	_lines_tried = true
	var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			var nl = (d as Dictionary).get("notification_lines")
			if nl is Dictionary:
				var l = (nl as Dictionary).get("lines")
				if l is Dictionary:
					_lines = l as Dictionary
				var la = (nl as Dictionary).get("lines_alt")
				if la is Dictionary:
					_lines_alt = la as Dictionary
	return not _lines.is_empty()

## S300: push a notification with a data-driven line from lore_lines.json.
## Picks a random line from lines + lines_alt for the given type,
## formats token placeholders ({name}, {item}, {gold}, {level}, etc.),
## and pushes via push().
func push_line(h: Dictionary, type: String, tokens: Dictionary = {}) -> void:
	if not _lines_ready():
		return
	var pool: Array = []
	var base = _lines.get(type, [])
	if base is Array:
		pool.append_array(base as Array)
	var alt = _lines_alt.get(type, [])
	if alt is Array:
		pool.append_array(alt as Array)
	if pool.is_empty():
		return
	var line: String = String(pool.pick_random())
	for key in tokens:
		line = line.replace("{%s}" % key, String(tokens[key]))
	push(h, type, line)

## Push a notification for one hero (by hero dict).
## type must be one of TYPES; unknown types become "general".
func push(h: Dictionary, type: String, text: String) -> void:
	if text.strip_edges() == "":
		return
	if not type in TYPES:
		type = "general"
	if not h.has("notifications"):
		h["notifications"] = []
	var notes: Array = h["notifications"]
	notes.append({
		"type": type,
		"text": text.substr(0, 200),
		"at": int(Time.get_unix_time_from_system()),
		"read": false,
	})
	while notes.size() > MAX_NOTES:
		notes.pop_front()

## Push a notification for a hero by user id. Looks up via the town roster.
## Silently does nothing if the roster is missing or the hero does not exist.
func push_uid(uid: String, type: String, text: String) -> void:
	var r: Roster = _roster()
	if r == null:
		return
	var h: Dictionary = r.get_hero(uid)
	if h.is_empty():
		return
	push(h, type, text)

## Mark all unread notifications as read for one hero. Returns count marked.
func mark_read(uid: String) -> int:
	var r: Roster = _roster()
	if r == null:
		return 0
	var h: Dictionary = r.get_hero(uid)
	if h.is_empty():
		return 0
	var count := 0
	for n in h.get("notifications", []):
		if not bool(n.get("read", false)):
			n["read"] = true
			count += 1
	return count

## Mark notifications up to a given timestamp as read. Returns count marked.
func mark_read_before(uid: String, before_at: int) -> int:
	var r: Roster = _roster()
	if r == null:
		return 0
	var h: Dictionary = r.get_hero(uid)
	if h.is_empty():
		return 0
	var count := 0
	for n in h.get("notifications", []):
		if int(n.get("at", 0)) <= before_at and not bool(n.get("read", false)):
			n["read"] = true
			count += 1
	return count

## Count unread notifications for one hero.
func unread(h: Dictionary) -> int:
	var count := 0
	for n in h.get("notifications", []):
		if not bool(n.get("read", false)):
			count += 1
	return count

## Export for snapshot_pub.gd — unread count + last N entries, newest first.
## Called per hero each snapshot cycle.
func hero_snapshot(h: Dictionary) -> Dictionary:
	var notes: Array = h.get("notifications", [])
	var recent: Array = []
	# newest first, up to EXPORT_NOTES
	var start := maxi(0, notes.size() - EXPORT_NOTES)
	for i in range(notes.size() - 1, start - 1, -1):
		recent.append(notes[i])
	return {
		"notify_unread": unread(h),
		"notify_total": notes.size(),
		"notify_recent": recent,
	}

## Called by hub_actions.gd decide() for kind "notify_read".
## Returns a human-readable result string.
func hub_mark_read(uid: String) -> String:
	var count := mark_read(uid)
	if count == 0:
		return "No unread notifications."
	return "Marked %d notification%s as read." % [count, "s" if count != 1 else ""]

func _roster() -> Roster:
	if town == null:
		return null
	if town.has_node("Roster"):
		return town.get_node("Roster") as Roster
	return null
