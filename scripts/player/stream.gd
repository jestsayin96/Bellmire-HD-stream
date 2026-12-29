extends CanvasLayer
## Chat joining in while Mr E plays: a small feed, and three commands that are not rewards and cost nothing.
## OFF unless switched on in Settings. No bits, no points, no gold, no reward is touched.
##   !toast              a little health for the streamer
##   !omen wild|calm     vote on the next field lord: tougher, or gentler
##   !christen <name>    the next field lord is called this

const Store := preload("res://scripts/player/store.gd")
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
var _lines: Array = []      # [text, seconds left]
var _feed: Label

func setup(a: Node) -> void:
	arena = a
	player = a.player
	town = a.town
	layer = 41
	_feed = arena.hud._label(self, 18, Color(0.85, 0.82, 0.95))
	_feed.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_feed.offset_left = 16
	_feed.offset_right = 520
	_feed.offset_top = -330
	_feed.offset_bottom = -170
	_feed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	town.play_chat = heard_line

func _exit_tree() -> void:
	town.play_chat = Callable()

func note(text: String) -> void:
	_lines.append([text, 9.0])
	while _lines.size() > SHOWN:
		_lines.pop_front()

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
	for l: Array in _lines:
		l[1] -= delta
	_lines = _lines.filter(func(l): return l[1] > 0.0)
	_feed.text = "\n".join(_lines.map(func(l): return String(l[0])))
