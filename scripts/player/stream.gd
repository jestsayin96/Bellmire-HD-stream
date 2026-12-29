extends CanvasLayer
## Chat joining in while Mr E plays: a small feed, and three commands that are not rewards and cost nothing.
## OFF unless switched on in Settings. No bits, no points, no gold, no reward is touched.
##   !toast              a little health for the streamer
##   !omen wild|calm     vote on the next field lord: tougher, or gentler
##   !christen <name>    the next field lord is called this

const Store := preload("res://scripts/player/store.gd")
const UI := preload("res://scripts/player/ui.gd")
const EACH := 60.0          # s before one viewer may toast again
const ALL := 8.0            # s between toasts from anyone
const SHOWN := 5

var arena: Node
var player: Node3D
var town: Node3D
var votes := {}             # viewer -> "wild" | "calm"
var christened := ""
var christened_by := ""
var heard := 0              # tests read this
var _toasted := {}          # viewer -> time
var _last_toast := -100.0
var _lines: Array = []      # [text, seconds left, its plate]
var _feed: VBoxContainer

func setup(a: Node) -> void:
	arena = a
	player = a.player
	town = a.town
	layer = 41
	_feed = VBoxContainer.new()
	_feed.theme = UI.theme()
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.alignment = BoxContainer.ALIGNMENT_END
	_feed.add_theme_constant_override("separation", 5)
	add_child(_feed)
	_feed.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_feed.offset_left = 24
	_feed.offset_right = 520
	_feed.offset_top = -420
	_feed.offset_bottom = -170
	town.play_chat = heard_line

func _exit_tree() -> void:
	town.play_chat = Callable()

func note(text: String) -> void:
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_theme_stylebox_override("panel", UI.box("tip"))
	plate.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UI.label(plate, text, 18, Color(0.90, 0.86, 1.0))
	_feed.add_child(plate)
	_lines.append([text, 9.0, plate])
	while _lines.size() > SHOWN:
		(_lines.pop_front()[2] as Control).queue_free()
	if UI.fx() != "off":
		plate.modulate.a = 0.0
		plate.create_tween().tween_property(plate, "modulate:a", 1.0, 0.25)

static func clean_name(words: String) -> String:
	var out := ""
	for ch in words:
		if (ch >= "a" and ch <= "z") or (ch >= "A" and ch <= "Z") or (ch == " " and not out.ends_with(" ")):
			out += ch
	return out.strip_edges().left(20).capitalize()

## town.chat_line asks first. Returns the reply when the line was ours, or null to let the game have it.
func heard_line(uid: String, display: String, msg: String) -> Variant:
	if not bool(Store.opt["chat"]):
		return null
	var parts := msg.strip_edges().split(" ", false)
	if parts.is_empty():
		return null
	var verb := String(parts[0]).to_lower()
	var who := display.left(25)
	match verb:
		"!toast":
			var now := Time.get_ticks_msec() / 1000.0
			if now - _last_toast < ALL or now - float(_toasted.get(uid, -1000.0)) < EACH or arena.me.is_empty():
				return ""
			heard += 1
			_last_toast = now
			_toasted[uid] = now
			arena.me["hp"] = minf(float(arena.me["max"]), float(arena.me["hp"]) + float(arena.me["max"]) * 0.08)
			note("%s raises a toast to you" % who)
			return ""
		"!omen":
			var want := String(parts[1]).to_lower() if parts.size() > 1 else ""
			if want != "wild" and want != "calm":
				return "Say !omen wild or !omen calm to vote on the next field lord."
			heard += 1
			votes[uid] = want
			note("%s votes %s (%s)" % [who, want, tally()])
			return ""
		"!christen":
			var name := clean_name(msg.strip_edges().substr(verb.length()))
			if name.length() < 3 or christened != "":
				return ""
			heard += 1
			christened = name
			christened_by = who
			note("%s names the next field lord: %s" % [who, name])
			return ""
	return null

func tally() -> String:
	var wild := votes.values().count("wild")
	return "wild %d, calm %d" % [wild, votes.size() - wild]

## zones.gd calls this as a lord arrives; returns how much tougher it is
func on_lord(m: Monster) -> float:
	if not bool(Store.opt["chat"]):
		return 1.0
	if christened != "":
		m.def["name"] = christened
		note("Named by %s" % christened_by)
		christened = ""
	var wild := votes.values().count("wild")
	var calm := votes.size() - wild
	votes.clear()
	if wild > calm:
		note("Chat chose a WILD lord")
		return 1.3
	if calm > wild:
		note("Chat chose a calm lord")
		return 0.75
	return 1.0

func _process(delta: float) -> void:
	var i := _lines.size() - 1
	while i >= 0:
		var l: Array = _lines[i]
		l[1] -= delta
		if l[1] <= 0.0:
			(l[2] as Control).queue_free()
			_lines.remove_at(i)
		elif l[1] < 1.0:
			(l[2] as Control).modulate.a = l[1]
		i -= 1
