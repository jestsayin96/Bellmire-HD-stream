extends CanvasLayer
## Your character and your bags (C and I, or View on a controller). The hero stands on a turntable with what is
## worn around them; the bag holds the rest. Click or press A to wear and take off, or drag a thing onto a slot.
## Gear rules are the town's own (Roster.wear).

const UI := preload("res://scripts/player/ui.gd")
const Icon := preload("res://scripts/player/icon.gd")
const Tile := preload("res://scripts/player/tile.gd")

const ACC := ["ring", "amulet", "cloak", "boots", "gloves"]
const COS := ["hat", "banner", "pet", "title"]
const STAT_NAMES := {"atk": "Attack", "hp": "Health", "ac": "Armour", "hit": "To hit", "dmg": "Damage", "luck": "Luck", "save": "Saves", "init": "Initiative", "heal": "Healing", "xp": "Experience", "gold": "Gold"}

var player: Node3D
var open := false
var tab := "character"
var _root: Control
var _panel: PanelContainer
var _name: Label
var _view: SubViewport
var _doll: Node3D
var _turn := 0.6
var _dragging := false
var _left: VBoxContainer
var _right_col: VBoxContainer
var _body: VBoxContainer
var _tabs: Dictionary = {}
var _gold: Label
var _tip: PanelContainer
var _tip_box: VBoxContainer
var _note: Label

func setup(p: Node3D) -> void:
	player = p
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UI.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.012, 0.008, 0.62)
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mid := CenterContainer.new()
	_root.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	mid.add_child(_panel)
	_panel.add_child(UI.torchlight(0.11))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_name = UI.label(v, "", 36, UI.GOLD, true)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.shimmer(_name)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	v.add_child(cols)
	_left = _column(cols)
	_build_doll(cols)
	_right_col = _column(cols)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.custom_minimum_size = Vector2(470, 600)
	cols.add_child(side)
	var bar := HBoxContainer.new()
	side.add_child(bar)
	for t: Array in [["character", "Character"], ["bags", "Bags"]]:
		var b := UI.button(bar, t[1], show_tab.bind(t[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UI.title_font())
		_tabs[t[0]] = b
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(_body)
	var purse := HBoxContainer.new()
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.add_theme_constant_override("separation", 8)
	side.add_child(purse)
	var coin: Control = Icon.new("gold", 34)
	purse.add_child(coin)
	_gold = UI.label(purse, "", 26, UI.GOLD, true)
	_note = UI.label(v, "", 17, UI.MUTED)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", UI.box("tip"))
	_root.add_child(_tip)
	_tip_box = VBoxContainer.new()
	_tip_box.custom_minimum_size = Vector2(300, 0)
	_tip.add_child(_tip_box)
	_tip.visible = false
	_root.visible = false

func _column(parent: Node) -> VBoxContainer:
	var c := VBoxContainer.new()
	c.add_theme_constant_override("separation", 12)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(c)
	return c

# ---------------------------------------------------------------- the turntable

func _build_doll(parent: Node) -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box("slot"))
	parent.add_child(frame)
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size = Vector2(390, 590)
	holder.stretch = true
	frame.add_child(holder)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	holder.add_child(_view)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.085, 0.060, 0.050)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.50, 0.48)
	env.environment = e
	_view.add_child(env)
	for l: Array in [[Vector3(-35, 35, 0), Color(1.0, 0.88, 0.70), 1.3], [Vector3(-10, -130, 0), Color(0.45, 0.60, 1.0), 0.8]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_color = l[1]
		sun.light_energy = l[2]
		_view.add_child(sun)
	var plinth := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.75
	cyl.bottom_radius = 0.9
	cyl.height = 0.18
	plinth.mesh = cyl
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color(0.24, 0.21, 0.19)
	plinth.material_override = stone
	plinth.position.y = -0.09
	_view.add_child(plinth)
	var cam := Camera3D.new()
	cam.fov = 32.0
	_view.add_child(cam)
	cam.position = Vector3(0, 1.2, 5.3)
	cam.rotation_degrees.x = -3.0
	holder.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
			_dragging = ev.pressed
		elif ev is InputEventMouseMotion and _dragging:
			_turn += ev.relative.x * 0.012)

func _dress_doll() -> void:
	if _doll != null:
		_doll.queue_free()
		_doll = null
	var town: Node3D = player.arena.town
	var b := HeroBody.new()
	b.setup(town.roster, player.body.user_id)
	_view.add_child(b)
	b.rotation.y = _turn
	for l in b.find_children("*", "Label3D", true, false):
		(l as Label3D).visible = false
	_doll = b

# ---------------------------------------------------------------- open and shut

func show_sheet(which := "character") -> void:
	open = true
	_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_turn = 0.35
	_dress_doll()
	show_tab(which)
	UI.open_anim(_panel)

func close() -> void:
	open = false
	_root.visible = false
	_tip.visible = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if _doll != null:
		_doll.queue_free()
		_doll = null
	get_tree().paused = false
	UI.sfx(self, "close")

func _hero() -> Dictionary:
	return player.arena.me["h"]

func show_tab(which: String) -> void:
	tab = which
	_tip.visible = false
	for k in _tabs:
		(_tabs[k] as Button).add_theme_stylebox_override("normal", UI.box("button_hover" if k == which else "button"))
		(_tabs[k] as Button).add_theme_color_override("font_color", UI.GOLD if k == which else UI.TEXT)
	var h := _hero()
	var cls := String(h["class"])
	_name.text = "%s  ·  level %d %s %s" % [h["name"], int(h.get("level", 1)), String(h.get("species", "")).capitalize(), cls.capitalize()]
	_gold.text = "%d" % int(h.get("gold", 0))
	_note.text = "A wear or take off  ·  B close  ·  LB / RB tabs  ·  right stick turns" if player.pad else "Click to wear or take off, or drag onto a slot  ·  drag the hero to turn  ·  Esc closes"
	_fill_slots()
	_clear(_body)
	if which == "character":
		_fill_stats(h)
	else:
		_fill_bag(h)
	_focus_first.call_deferred()

func _clear(c: Node) -> void:
	for k in c.get_children():
		c.remove_child(k)
		k.queue_free()

func _focus_first() -> void:
	if not open:
		return
	var list: Array = _left.get_children()
	if tab == "bags" and _body.get_child_count() > 0:
		list = _body.find_children("*", "Button", true, false)
	for c in list:
		if c is Button:
			c.grab_focus()
			return

# ---------------------------------------------------------------- what is worn

func _fill_slots() -> void:
	_clear(_left)
	_clear(_right_col)
	var h := _hero()
	_left.add_child(_tile(_gear_thing("weapon"), "weapon"))
	_left.add_child(_tile(_gear_thing("armour"), "armour"))
	for s in ["ring", "amulet"]:
		_left.add_child(_tile(_item_thing(String((h.get("acc", {}) as Dictionary).get(s, "")), s), s))
	for s in ["cloak", "boots", "gloves", "hat"]:
		var held: Dictionary = h.get("cos" if s == "hat" else "acc", {})
		_right_col.add_child(_tile(_item_thing(String(held.get(s, "")), s), s))

## a description of a thing: what the tile draws and the tooltip says
func _gear_thing(slot: String) -> Dictionary:
	var h := _hero()
	var r: Roster = player.arena.town.roster
	var tier := int(h.get(slot, 0))
	var dur := r.durability(h, slot)
	if slot == "weapon":
		var d: Array = r.weapon_dice(h)
		return {"icon": "weapon", "name": r.weapon_name(h).capitalize(), "kind": "Weapon", "tier": UI.rarity(tier),
			"lines": ["Damage %dd%d" % [int(d[0]), int(d[1])], "Attack +%d" % int(Roster.WEAPONS[tier].get("atk", 0)), "Condition %d%%" % dur]}
	var a: Dictionary = Roster.ARMOUR[clampi(tier, 0, Roster.ARMOUR.size() - 1)]
	return {"icon": "armour", "name": r.armour_name(h).capitalize(), "kind": "Armour", "tier": UI.rarity(tier),
		"lines": ["Health +%d" % int(a["hp"]), "Armour +%d" % int(a["ac"]), "Condition %d%%" % dur]}

static func tier_of_cost(cost: int) -> int:
	return 1 if cost < 120 else (2 if cost < 350 else (3 if cost < 800 else 4))

func _item_thing(key: String, slot: String) -> Dictionary:
	if key == "":
		return {"icon": "slot_" + slot, "name": slot.capitalize(), "kind": "Empty " + slot + " slot", "tier": -1, "lines": []}
	var it: Dictionary = Roster.item(key)
	var lines: Array = []
	for k in STAT_NAMES:
		if it.has(k) and float(it[k]) != 0.0:
			lines.append("%s %+d" % [STAT_NAMES[k], int(it[k])])
	if it.has("flavour"):
		lines.append(String(it["flavour"]))
	return {"icon": "slot_" + slot, "name": String(it.get("name", key)).capitalize(), "kind": slot.capitalize(), "tier": tier_of_cost(int(it.get("cost", 0))), "lines": lines, "key": key, "slot": slot, "stats": it}

func _tile(thing: Dictionary, slot: String, size_ := 82.0) -> Button:
	var t: Button = Tile.new(thing, size_)
	t.tipped.connect(_show_tip)
	if slot in ACC or slot == "hat":
		if thing.has("key"):
			t.pressed.connect(func() -> void: _wear("off " + slot))
		# drop a bag item here
		t.set_drag_forwarding(Callable(),
			func(_at: Vector2, data: Variant) -> bool: return data is Dictionary and String(data.get("slot", "")) == slot,
			func(_at: Vector2, data: Variant) -> void: _wear(String(data["key"])))
	return t

func _wear(words: String) -> void:
	player.arena.town.roster.wear(player.body.user_id, words)
	UI.sfx(self, "equip")
	player.body.refresh()
	player.arena.me["max"] = player.arena.town.roster.max_hp(_hero())
	player.arena.me["hp"] = minf(float(player.arena.me["hp"]), float(player.arena.me["max"]))
	_dress_doll()
	show_tab.call_deferred(tab)

# ---------------------------------------------------------------- the two pages

func _row(a: String, b: String) -> void:
	var row := HBoxContainer.new()
	_body.add_child(row)
	var l := UI.label(row, a, 20, UI.MUTED)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(row, b, 21, UI.TEXT).add_theme_font_override("font", UI.bold_font())

func _head(text: String) -> void:
	UI.label(_body, text, 22, UI.GOLD, true)
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD_DIM, 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	_body.add_child(rule)

func _fill_stats(h: Dictionary) -> void:
	var r: Roster = player.arena.town.roster
	var d: Array = r.weapon_dice(h)
	_head("In a fight")
	_row("Health", "%d / %d" % [ceili(float(player.arena.me["hp"])), int(r.max_hp(h))])
	_row("Armour class", str(r.armour_class(h)))
	_row("To hit", "%+d" % r.attack_bonus(h))
	_row("Damage", "%dd%d" % [int(d[0]), int(d[1])])
	_head("Abilities")
	var stats: Dictionary = h.get("stats", {})
	for s in stats:
		_row(String(s).to_upper(), str(int(stats[s])))
	_head("Deeds")
	_row("Foes felled", str(int(h.get("kills", 0))))
	_row("Deepest floor", str(int(h.get("deepest", 0))))
	_row("Deaths", str(int(h.get("deaths", 0))))

func _fill_bag(h: Dictionary) -> void:
	var things: Array = []
	if int(h.get("potions", 0)) > 0:
		things.append({"icon": "potion", "name": "Healing potion", "kind": "Drink with 7", "tier": 1, "count": int(h["potions"]), "lines": ["Half your health back."]})
	if int(h.get("oil", 0)) > 0:
		things.append({"icon": "oil", "name": "Lamp oil", "kind": "For the dark below", "tier": 0, "count": int(h["oil"]), "lines": []})
	for d: String in ["goods", "brews"]:
		var held: Dictionary = h.get(d, {})
		for k in held:
			if int(held[k]) > 0:
				things.append({"icon": "goods", "name": String(k).replace("_", " ").capitalize(), "kind": "Goods" if d == "goods" else "Brew", "tier": 0 if d == "goods" else 2, "count": int(held[k]), "lines": []})
	var worn: Array = (h.get("acc", {}) as Dictionary).values() + (h.get("cos", {}) as Dictionary).values()
	for key in h.get("owned", []):
		if worn.has(key):
			continue
		var it: Dictionary = Roster.item(String(key))
		if it.is_empty():
			continue
		var slot := String(it.get("slot", it.get("kind", "")))
		var thing := _item_thing(String(key), slot)
		var now := String((h.get("acc", {}) as Dictionary).get(slot, ""))
		thing["against"] = Roster.item(now) if now != "" else {}
		things.append(thing)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	for i in maxi(25, things.size()):
		var thing: Dictionary = things[i] if i < things.size() else {"icon": "", "name": "", "tier": -1}
		var t := _tile(thing, "bag", 82.0)
		if thing.has("key"):
			t.pressed.connect(func() -> void: _wear(String(thing["key"])))
		if i >= things.size():
			t.focus_mode = Control.FOCUS_NONE if i > 0 else Control.FOCUS_ALL
		grid.add_child(t)

# ---------------------------------------------------------------- the tooltip

func _show_tip(t: Control, thing: Dictionary) -> void:
	_clear(_tip_box)
	if thing.is_empty() or String(thing.get("name", "")) == "":
		_tip.visible = false
		return
	var tier := int(thing.get("tier", 0))
	var head := UI.label(_tip_box, String(thing["name"]), 21, UI.RARITY[tier] if tier >= 0 else UI.MUTED, true)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.custom_minimum_size = Vector2(300, 0)
	UI.label(_tip_box, String(thing.get("kind", "")), 15, UI.MUTED)
	for line in thing.get("lines", []):
		var l := UI.label(_tip_box, String(line), 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(300, 0)
	if thing.has("against"):
		var other: Dictionary = thing["against"]
		var mine: Dictionary = thing.get("stats", {})
		for k in STAT_NAMES:
			var diff := int(mine.get(k, 0)) - int(other.get(k, 0))
			if diff != 0:
				UI.label(_tip_box, "%s %s %+d" % ["▲" if diff > 0 else "▼", STAT_NAMES[k], diff], 18, UI.GOOD if diff > 0 else UI.BAD)
		UI.label(_tip_box, "against what you wear" if not other.is_empty() else "you wear nothing there", 14, UI.MUTED)
	_tip.visible = true
	_place_tip.call_deferred(t)

func _place_tip(t: Variant) -> void:
	if not is_instance_valid(t) or not _tip.visible:
		return
	_tip.reset_size()
	var c := t as Control
	var at := c.global_position + Vector2(c.size.x + 10.0, 0.0)
	if at.x + _tip.size.x > _root.size.x - 12.0:
		at.x = c.global_position.x - _tip.size.x - 10.0
	at.y = clampf(at.y, 12.0, _root.size.y - _tip.size.y - 12.0)
	_tip.position = at

# ---------------------------------------------------------------- every frame and every press

func _process(delta: float) -> void:
	if not open or _doll == null:
		return
	if player.pad:
		var x := Input.get_joy_axis(player._pad_id, JOY_AXIS_RIGHT_X)
		if absf(x) > 0.25:
			_turn += x * delta * 3.0
	_doll.rotation.y = _turn

func _input(ev: InputEvent) -> void:
	if not open:
		return
	var shut := false
	if ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.physical_keycode
		if k == KEY_ESCAPE or (k == KEY_C and tab == "character") or (k in [KEY_I, KEY_B] and tab == "bags"):
			shut = true
		elif k == KEY_C:
			show_tab("character")
		elif k in [KEY_I, KEY_B]:
			show_tab("bags")
		else:
			return
		get_viewport().set_input_as_handled()
	elif ev is InputEventJoypadButton and ev.pressed:
		if ev.button_index in [JOY_BUTTON_B, JOY_BUTTON_BACK, JOY_BUTTON_START]:
			shut = true
			get_viewport().set_input_as_handled()
		elif ev.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
			show_tab("bags" if tab == "character" else "character")
			get_viewport().set_input_as_handled()
	if shut:
		close()
