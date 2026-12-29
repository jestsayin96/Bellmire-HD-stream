extends CanvasLayer
## Playable mode: your frame, the target's frame, the hotbar and the short red messages.

const Store := preload("res://scripts/player/store.gd")

var arena: Node
var _mine: Array              # [name label, bar, hp label]
var _foe_box: Control
var _foe: Array
var _slots: Array = []        # [panel, name label, shade, count label]
var _msg: Label
var _msg_t := 0.0

func setup(a: Node) -> void:
	arena = a
	layer = 41
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_mine = _frame(root, Color(0.25, 0.7, 0.3))[1]
	var mine_box: Control = root.get_child(root.get_child_count() - 1)
	mine_box.position = Vector2(16, 122)
	var f := _frame(root, Color(0.8, 0.18, 0.15))
	_foe_box = f[0]
	_foe = f[1]
	_foe_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_foe_box.offset_left = -150
	_foe_box.offset_top = 122
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bar.offset_left = -286
	bar.offset_top = -124
	var list: Array = arena.slots()
	for i in range(list.size()):
		_slots.append(_slot(bar, i, list[i]))
	_msg = _label(root, 24, Color(1.0, 0.42, 0.35))
	_msg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_msg.offset_left = -400
	_msg.offset_right = 400
	_msg.offset_top = -170
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _label(parent: Node, size: int, col: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l

func _box(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(5)
	s.set_content_margin_all(6)
	return s

func _frame(root: Control, col: Color) -> Array:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _box(Color(0.06, 0.05, 0.04, 0.82)))
	root.add_child(p)
	var v := VBoxContainer.new()
	p.add_child(v)
	var nm := _label(v, 19, Color(1.0, 0.86, 0.45))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(288, 20)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	bar.add_theme_stylebox_override("fill", _box(col))
	bar.add_theme_stylebox_override("background", _box(Color(0.18, 0.16, 0.14)))
	v.add_child(bar)
	var hp := _label(v, 15, Color(0.95, 0.92, 0.85))
	return [p, [nm, bar, hp]]

func _slot(bar: Control, i: int, a: Dictionary) -> Array:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(108, 92)
	p.add_theme_stylebox_override("panel", _box(Color(0.12, 0.1, 0.08, 0.9)))
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			arena.use_slot(i))
	bar.add_child(p)
	var shade := ColorRect.new()              # the cooldown sweep: drains downwards
	shade.color = Color(0.0, 0.0, 0.0, 0.65)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(holder)
	var nm := _label(holder, 15, Color(1.0, 0.9, 0.65))
	nm.text = "%s\n%s" % [Store.prompt("slot%d" % (i + 1), false), String(a["name"]).replace(" ", "\n")]
	nm.set_anchors_preset(Control.PRESET_FULL_RECT)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(shade)
	var n := _label(holder, 24, Color.WHITE)
	n.set_anchors_preset(Control.PRESET_FULL_RECT)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return [p, nm, shade, n]

func say(text: String) -> void:
	_msg.text = text
	_msg_t = 2.0

func _process(delta: float) -> void:
	_msg_t -= delta
	_msg.modulate.a = clampf(_msg_t, 0.0, 1.0)
	var me: Dictionary = arena.me
	var h: Dictionary = me["h"]
	_fill(_mine, "%s  ·  level %d %s" % [h["name"], int(h.get("level", 1)), String(h["class"]).capitalize()], float(me["hp"]), float(me["max"]))
	var t: Monster = arena.target
	_foe_box.visible = t != null
	if t != null:
		_fill(_foe, String(t.def.get("name", "?")).capitalize() + ("   (attacking)" if arena.attacking else ""), t.hp, t.max_hp)
	var list: Array = arena.slots()
	var keys: Array = range(1, 8).map(func(i): return Store.prompt("slot%d" % i, arena.player.pad))
	for i in range(_slots.size()):
		var a: Dictionary = list[i]
		var s: Array = _slots[i]
		var left: float = float(me["cd"].get(a["id"], 0.0))
		var gcd: float = float(me["gcd"])
		var frac := clampf(maxf(left / maxf(1.0, float(a["cooldown"])), gcd / arena.GCD), 0.0, 1.0)
		var holder: Control = (s[2] as ColorRect).get_parent()
		(s[2] as ColorRect).position = Vector2.ZERO
		(s[2] as ColorRect).size = Vector2(holder.size.x, holder.size.y * frac)
		(s[3] as Label).text = "%d" % ceili(left) if left > 0.0 else ""
		(s[1] as Label).text = "%s\n%s" % [keys[i], String(a["name"]).replace(" ", "\n")]
		if String(a["id"]) == "potion":
			(s[1] as Label).text = "%s\nPotion\nx%d" % [keys[i], int(h.get("potions", 0))]
		(s[0] as Control).modulate = Color(0.45, 0.45, 0.45) if arena.locked(a) else Color.WHITE

func _fill(f: Array, nm: String, hp: float, mx: float) -> void:
	(f[0] as Label).text = nm
	(f[1] as ProgressBar).value = clampf(hp / maxf(mx, 1.0), 0.0, 1.0)
	(f[2] as Label).text = "%d / %d" % [ceili(maxf(hp, 0.0)), ceili(mx)]
