extends CanvasLayer
## The first five minutes, then a standing quest: one line saying what to do, the key or button for it, how far and
## which way. It only watches what you do, it never does it for you. Progress is kept in the play save.

const Store := preload("res://scripts/player/store.gd")
const UI := preload("res://scripts/player/ui.gd")
const SOUTH := Vector3(0, 0, 108)       # the training ground past the south gate

## id, what to do ({keys} are filled in), how much of it, gold, xp
const STEPS := [
	["move", "Walk around: {move}", 8.0, 0, 0],
	["look", "Look around: {look}", 2.0, 0, 0],
	["go_fight", "Creatures wait past the south gate. Go there.", 1.0, 0, 0],
	["target", "Pick a creature: {target}", 1.0, 0, 0],
	["kill", "Bring it down: {attack}, then {abilities}", 1.0, 25, 60],
	["talk", "Head back and talk to someone: {use}", 1.0, 10, 0],
	["job", "Find the job board and take a job: {use}", 1.0, 20, 0],
	["scar", "Go down into the scar, north of the town: {use} at its mouth", 1.0, 0, 0],
	["floor", "Clear the first floor of the scar", 1.0, 100, 150],
]
## after the guided start: these come round again and again
const QUESTS := [
	["hunt", "Bounty: bring down creatures", 5.0, 40, 80],
	["deep", "Bounty: clear floors of the scar", 2.0, 90, 140],
	["chest", "Bounty: open chests in the scar", 3.0, 70, 90],
	["west", "Bounty: cull the West Fields (level 4)", 4.0, 90, 160],
	["east", "Bounty: cull the East Reach (level 8)", 4.0, 180, 300],
	["lord", "Bounty: bring down a field lord", 1.0, 200, 300],
]

var arena: Node
var player: Node3D
var town: Node3D
var step := 0
var quest := 0
var have := 0.0
var done_count := 0           # quests finished, ever
var _box: PanelContainer
var _title: Label
var _what: Label
var _where: Label
var _flash: Label
var _flash_t := 0.0
var _marker: Sprite3D
var _arrow: Polygon2D
var _arrow_box: Control
var _tick: Label
var _way := ""
var aim := Vector3.INF          # where the arrow points (the minimap reads it)
var _last_pos := Vector3.INF
var _last_yaw := 0.0
var _last_kills := -1
var _floors_cleared := 0
var _chests := 0
var _zone_seen := {}           # camp kills already counted

func setup(a: Node) -> void:
	arena = a
	player = a.player
	town = a.town
	layer = 42
	_box = PanelContainer.new()
	_box.theme = UI.theme()
	_box.add_theme_stylebox_override("panel", UI.box("parchment"))
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_box.offset_left = -400
	_box.offset_right = -24
	_box.offset_top = 290                # below the minimap
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_box.add_child(v)
	_title = UI.ink(v, "", 20, Color(0.45, 0.20, 0.08), true)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_tick = UI.ink(row, "◇", 26, Color(0.45, 0.30, 0.14))
	_what = UI.ink(row, "", 21)
	_what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_what.custom_minimum_size = Vector2(300, 0)
	var way := HBoxContainer.new()
	way.add_theme_constant_override("separation", 8)
	v.add_child(way)
	_arrow_box = Control.new()
	_arrow_box.custom_minimum_size = Vector2(28, 26)
	_arrow_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	way.add_child(_arrow_box)
	_arrow = Polygon2D.new()
	_arrow.polygon = PackedVector2Array([Vector2(0, -12), Vector2(9, 10), Vector2(0, 4), Vector2(-9, 10)])
	_arrow.color = Color(0.55, 0.14, 0.06)
	_arrow.position = Vector2(14, 13)
	_arrow_box.add_child(_arrow)
	_where = UI.ink(way, "", 18, Color(0.33, 0.20, 0.10))
	_flash = UI.label(self, "", 40, UI.GOLD, true)
	UI.shimmer(_flash)
	_flash.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_flash.offset_left = -600
	_flash.offset_right = 600
	_flash.offset_top = 340
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash.modulate.a = 0.0
	_marker = Sprite3D.new()
	_marker.texture = _diamond()
	_marker.pixel_size = 0.012
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.no_depth_test = true
	_marker.shaded = false
	_marker.visible = false
	town.add_child(_marker)
	var g: Dictionary = Store.read_save().get("guide", {})
	step = int(g.get("step", 0))
	quest = int(g.get("quest", 0))
	have = float(g.get("have", 0.0))
	done_count = int(g.get("done", 0))
	if not bool(Store.opt["guide"]):
		step = maxi(step, STEPS.size())

## the gold point that hangs over where to go
static func _diamond() -> ImageTexture:
	var img := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 96:
			var d := absf(x - 47.5) / 34.0 + absf(y - 63.5) / 56.0
			var c := Color(0, 0, 0, 0)
			if d < 0.72:
				c = Color(1.0, 0.86, 0.36).lightened(clampf((47.5 - x) / 80.0 + (63.5 - y) / 200.0, 0.0, 0.5))
				if x > 47:
					c = c.darkened(0.22)
				c.a = 1.0
			elif d < 0.86:
				c = Color(0.22, 0.12, 0.02, 1.0)
			elif d < 1.3:
				c = Color(1.0, 0.75, 0.25, (1.3 - d) * 0.7)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

func state() -> Dictionary:
	return {"step": step, "quest": quest, "have": have, "done": done_count}

func restart() -> void:
	step = 0
	have = 0.0
	Store.opt["guide"] = true

func guiding() -> bool:
	return step < STEPS.size()

func _row() -> Array:
	return STEPS[step] if guiding() else QUESTS[quest % QUESTS.size()]

func _words(text: String) -> String:
	var p: bool = player.pad
	var move := "left stick" if p else "%s %s %s %s" % [Store.key_name("fwd"), Store.key_name("left"), Store.key_name("back"), Store.key_name("right")]
	var abilities := "%s %s %s %s" % [Store.prompt("slot1", p), Store.prompt("slot2", p), Store.prompt("slot3", p), Store.prompt("slot4", p)]
	return text.format({"move": move, "look": "right stick" if p else "hold a mouse button and drag",
		"target": Store.prompt("target", p) + ("" if p else " or click it"), "attack": "RT" if p else "right click",
		"abilities": abilities, "use": Store.prompt("use", p)})

## where the current thing is, or INF when it is wherever you like
func _goal() -> Vector3:
	var below: Node = arena.below
	if below != null and below.active():
		return Vector3.INF          # the dungeon has its own line
	if player.room != null:
		return Vector3.INF          # indoors, "which way" means nothing
	return _by_the_gate(_target_of(String(_row()[0])))

## the wall stands between: by the nearest gate first
func _by_the_gate(goal: Vector3) -> Vector3:
	if goal == Vector3.INF:
		return goal
	var me: Vector3 = player.body.global_position
	if _within(me) == _within(goal):
		return goal
	var e: Dictionary = town._auth.get("wall", {}) if town._auth_on else {}
	var best := goal
	var bd := INF
	for g: Array in e.get("gates", []):
		var at := Vector3(g[0], me.y, g[1])
		var d := me.distance_to(at) + at.distance_to(goal)
		if d < bd:
			bd = d
			best = at
	return goal if best != goal and me.distance_to(best) < 5.0 else best

func _within(p: Vector3) -> bool:
	var e: Dictionary = town._auth.get("wall", {}) if town._auth_on else {}
	if e.is_empty():
		return false
	var n := float(e.get("n", 4.0))
	return pow(absf(p.x / float(e["ax"])), n) + pow(absf(p.z / float(e["az"])), n) < 1.0

func _camp(key: String) -> Vector3:
	var at: Vector2 = arena.zones.CAMPS[key]["at"]
	return Vector3(at.x, town.height_at(at.x, at.y), at.y)

func _target_of(id: String) -> Vector3:
	match id:
		"go_fight", "kill", "hunt":
			var best := SOUTH
			var bd := INF
			for m in arena.foes:
				if arena.alive(m):
					var d: float = m.global_position.distance_to(player.body.global_position)
					if d < bd:
						bd = d
						best = m.global_position
			return best
		"target":
			return Vector3.INF
		"job":
			for p in arena.services.places:
				if p[0] == "jobs":
					return p[1]
		"scar", "floor", "deep", "chest":
			return town._scar_info.get("mouth", Vector3.INF)
		"west", "east":
			return _camp(id)
		"lord":
			if arena.zones.lord != null and is_instance_valid(arena.zones.lord):
				return arena.zones.lord.global_position
	return Vector3.INF

func _count(delta: float) -> void:
	var b: Node3D = player.body
	var id := String(_row()[0])
	var h: Dictionary = arena.me["h"]
	var kills := int(h.get("kills", 0))
	var new_kills := 0 if _last_kills < 0 else maxi(0, kills - _last_kills)
	_last_kills = kills
	var below: Node = arena.below
	var floors := 0
	var chests := 0
	if below != null and below.active():
		if below.floor_clear() and _floors_cleared != below.delve.floor_no:
			_floors_cleared = below.delve.floor_no
			floors = 1
		chests = maxi(0, int(below.delve.chests_found + below.delve.chests_empty) - _chests)
		_chests = int(below.delve.chests_found + below.delve.chests_empty)
	else:
		_floors_cleared = 0
		_chests = 0
	for z: String in arena.zones.kills:
		var now := int(arena.zones.kills[z])
		if z == id:
			have += now - int(_zone_seen.get(z, now))
		_zone_seen[z] = now
	match id:
		"move":
			if _last_pos != Vector3.INF and not player.frozen:
				have += minf(b.global_position.distance_to(_last_pos), 1.0)
		"look":
			have += absf(wrapf(player.yaw - _last_yaw, -PI, PI))
		"go_fight":
			if b.global_position.distance_to(Vector3(SOUTH.x, b.global_position.y, SOUTH.z)) < 26.0:
				have = 1.0
		"target":
			if arena.target != null:
				have = 1.0
		"kill", "hunt":
			have += new_kills
		"talk":
			if arena.services.open == "talk":
				have = 1.0
		"job":
			if String(h.get("errand", "")) != "":
				have = 1.0
		"scar":
			if below != null and below.active():
				have = 1.0
		"floor", "deep":
			have += floors
		"chest":
			have += chests
	_last_pos = b.global_position
	_last_yaw = player.yaw

func _finish_row() -> void:
	var r: Array = _row()
	var gold := int(r[3])
	var xp := int(r[4])
	var roster: Roster = town.roster
	var h: Dictionary = arena.me["h"]
	var level := int(h.get("level", 1))
	if gold > 0 or xp > 0:
		roster.award(String(arena.me["uid"]), gold, xp, 0, 0)
	var line := "Done!"
	if gold > 0 or xp > 0:
		line = "Done!  +%d gold%s" % [gold, "  +xp" if xp > 0 else ""]
	if guiding():
		step += 1
		if not guiding():
			line = "You know your way about. Bounties are yours now."
	else:
		done_count += 1
		quest += 1
		line = "Bounty done!  +%d gold  +xp" % gold
	have = 0.0
	flash(line)
	if int(h.get("level", 1)) > level:
		flash("LEVEL %d!" % int(h["level"]))
	UI.sfx(self, "quest", -5.0)
	_tick.text = "✔"
	if UI.fx() != "off":
		_tick.pivot_offset = _tick.size * 0.5
		var tw := _tick.create_tween()
		_tick.scale = Vector2.ONE * 2.4
		_tick.modulate = Color(0.4, 1.6, 0.4)
		tw.tween_property(_tick, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_tick, "modulate", Color.WHITE, 0.9)
	_box.set_meta("done_t", 1.4)
	player.save_play()

func flash(text: String) -> void:
	_flash.text = text
	_flash_t = 3.0

func _process(delta: float) -> void:
	if arena == null or arena.me.is_empty() or player.body == null or not is_instance_valid(player.body):
		return
	_flash_t -= delta
	_flash.modulate.a = clampf(_flash_t, 0.0, 1.0)
	_count(delta)
	var r := _row()
	if have >= float(r[2]):
		_finish_row()
		r = _row()
	var clean := bool(Store.opt["clean"])
	_box.visible = not clean and arena.services.open == ""
	_title.text = "Getting started  %d / %d" % [step + 1, STEPS.size()] if guiding() else "Quest"
	var count := ""
	if not guiding():
		count = "  %d / %d" % [int(have), int(r[2])]
	var line := _words(String(r[1])) + count
	var done_t := float(_box.get_meta("done_t", 0.0))
	if done_t > 0.0:
		_box.set_meta("done_t", done_t - delta)
	else:
		_tick.text = "◇"
	if _what.text != line:
		_what.text = line
		if UI.fx() != "off":
			_box.modulate = Color(1.3, 1.2, 1.0)
			_box.create_tween().tween_property(_box, "modulate", Color.WHITE, 0.5)
	var goal := _goal()
	aim = goal
	_where.visible = goal != Vector3.INF
	_arrow_box.visible = goal != Vector3.INF
	_marker.visible = false
	if goal != Vector3.INF:
		var d: Vector3 = goal - player.body.global_position
		var a := wrapf(atan2(-d.x, -d.z) - player.yaw, -PI, PI)
		var dir := "ahead"
		if absf(a) > 2.36:
			dir = "behind you"
		elif a > 0.78:
			dir = "to your left"
		elif a < -0.78:
			dir = "to your right"
		var far := Vector2(d.x, d.z).length()
		_arrow.rotation = -a
		var way := "%d m %s" % [int(far), dir]
		if way != _way:
			_way = way
			_where.text = way
		_marker.visible = not clean and far > 6.0 and player.room == null
		_marker.global_position = goal + Vector3(0, 4.0 + sin(Time.get_ticks_msec() * 0.004) * 0.3, 0)
		_marker.scale = Vector3.ONE * clampf(far / 40.0, 0.6, 2.4)
