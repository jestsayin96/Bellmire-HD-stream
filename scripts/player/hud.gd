extends CanvasLayer
## Playable mode's heads-up display: your frame, the target's, a field lord's, the hotbar, the experience bar,
## what is on you, the edge of the screen reddening when you are nearly down, and the short messages.

const Store := preload("res://scripts/player/store.gd")
const UI := preload("res://scripts/player/ui.gd")
const Bar := preload("res://scripts/player/bar.gd")
const Icon := preload("res://scripts/player/icon.gd")
const Slot := preload("res://scripts/player/slot.gd")
const Telegraph := preload("res://scripts/player/telegraph.gd")
const TEXTS := {"second_wind": "Catch your breath: 30% of your health back.", "sprint": "Run half as fast again for 8 s.",
	"potion": "Drink a potion: half your health back."}

var arena: Node
var root: Control
var _mine: Dictionary
var _foe: Dictionary
var _lord: Dictionary
var _cast: Control
var _cast_bar: Control
var _slots: Array = []
var _list: Array = []
var _list_for := ""
var _xp: Control
var _xp_text: Label
var _xp_seen := Vector2i(-1, -1)
var _msg: Label
var _msg_t := 0.0
var _vignette: ColorRect
var _danger := -1.0
var _status: Array = []          # [box, seconds label, shown]
var _tip: PanelContainer
var _tip_title: Label
var _tip_text: Label
var _tip_slot := -1
var _hp_shown := {}              # frame -> last numbers written

func setup(a: Node) -> void:
	arena = a
	layer = 41
	root = Control.new()
	root.theme = UI.theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_vignette = ColorRect.new()
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float amount = 0.0;
void fragment() {
	float d = distance(UV, vec2(0.5));
	float beat = 0.82 + 0.18 * sin(TIME * 4.6);
	COLOR = vec4(0.55, 0.0, 0.0, smoothstep(0.32, 0.75, d) * amount * beat);
}"""
	var vm := ShaderMaterial.new()
	vm.shader = sh
	_vignette.material = vm
	_vignette.visible = false
	root.add_child(_vignette)
	_mine = _unit_frame(UI.HEALTH, 270.0, true)
	(_mine["box"] as Control).position = Vector2(24, 24)
	_foe = _unit_frame(UI.FOE, 290.0, true)
	_centre_top(_foe["box"], 24.0, 400.0)
	_lord = _unit_frame(UI.FOE, 560.0, true)
	_centre_top(_lord["box"], 24.0, 680.0)
	(_lord["bar"] as Control).set("notches", 10)
	UI.shimmer(_lord["name"])
	_cast = VBoxContainer.new()
	_cast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_cast)
	_centre_top(_cast, 128.0, 300.0)
	var cl := UI.label(_cast, "Heavy blow!  Step out", 19, Color(1.0, 0.6, 0.35))
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cast_bar = Bar.new(Color(0.98, 0.55, 0.12), Vector2(300, 16))
	_cast.add_child(_cast_bar)
	_cast.visible = false
	_build_status()
	_build_bar()
	_build_tip()
	_msg = UI.label(root, "", 27, Color(1.0, 0.52, 0.40))
	_msg.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_msg.offset_left = -500
	_msg.offset_right = 500
	_msg.offset_top = -196
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _centre_top(c: Control, y: float, width: float) -> void:
	c.set_anchors_preset(Control.PRESET_CENTER_TOP)
	c.offset_left = -width * 0.5
	c.offset_right = width * 0.5
	c.offset_top = y

func _unit_frame(col: Color, width: float, emblem: bool) -> Dictionary:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UI.box("frame"))
	root.add_child(p)
	p.add_child(UI.torchlight(0.09))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	p.add_child(row)
	var face: Control = null
	var ring: Panel = null
	if emblem:
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(72, 72)
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(holder)
		face = Icon.new("unknown", 72)
		face.size = Vector2(72, 72)
		holder.add_child(face)
		ring = Panel.new()
		ring.size = Vector2(72, 72)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ring)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var nm := UI.label(v, "", 21, UI.GOLD, true)
	nm.clip_text = true
	nm.custom_minimum_size = Vector2(width, 0)
	var sub := UI.label(v, "", 16, UI.MUTED)
	var bar: Control = Bar.new(col, Vector2(width, 24))
	v.add_child(bar)
	var hp := UI.label(bar, "", 17, Color.WHITE)
	hp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return {"box": p, "name": nm, "sub": sub, "bar": bar, "hp": hp, "face": face, "ring": ring, "who": null}

func _build_status() -> void:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.position = Vector2(26, 136)
	row.add_theme_constant_override("separation", 8)
	root.add_child(row)
	for id in ["holy_ward", "sprint"]:
		var box := Control.new()
		box.custom_minimum_size = Vector2(44, 58)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(box)
		var ic: Control = Icon.new(id, 44)
		ic.size = Vector2(44, 44)
		box.add_child(ic)
		var t := UI.label(box, "", 16)
		t.position = Vector2(0, 40)
		t.size = Vector2(44, 18)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.visible = false
		_status.append([box, t, -1])

func _build_bar() -> void:
	var bar := HBoxContainer.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", 8)
	root.add_child(bar)
	bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	var list: Array = arena.slots()
	var wide: float = list.size() * Slot.SIZE + (list.size() - 1) * 8.0
	bar.offset_left = -wide * 0.5
	bar.offset_top = -(Slot.SIZE + 46.0)
	for i in range(list.size()):
		var s: Control = Slot.new(i, list[i])
		s.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				s.press()
				arena.use_slot(i))
		s.mouse_entered.connect(hover.bind(i))
		s.mouse_exited.connect(hover.bind(-1))
		bar.add_child(s)
		_slots.append(s)
	_xp = Bar.new(UI.XP, Vector2(wide, 19))
	_xp.set("notches", 10)
	root.add_child(_xp)
	_xp.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_xp.offset_left = -wide * 0.5
	_xp.offset_right = wide * 0.5
	_xp.offset_top = -32
	_xp.offset_bottom = -13
	_xp_text = UI.label(_xp, "", 14, Color.WHITE)
	_xp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _build_tip() -> void:
	_tip = PanelContainer.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", UI.box("tip"))
	root.add_child(_tip)
	var v := VBoxContainer.new()
	v.custom_minimum_size = Vector2(340, 0)
	_tip.add_child(v)
	_tip_title = UI.label(v, "", 21, UI.GOLD, true)
	_tip_text = UI.label(v, "", 18)
	_tip_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_text.custom_minimum_size = Vector2(340, 0)
	_tip.visible = false

## show the tooltip of this slot (-1 hides it)
func hover(i: int) -> void:
	_tip_slot = i
	if i < 0 or i >= _list.size():
		_tip.visible = false
		return
	var a: Dictionary = _list[i]
	_tip_title.text = String(a["name"])
	var lines := [String(a.get("text", TEXTS.get(String(a["id"]), "")))]
	lines.append("Cooldown %d s" % int(a["cooldown"]))
	if arena.locked(a):
		lines.append("Opens at level %d" % int(a.get("level", 1)))
	_tip_text.text = "\n".join(lines)
	_tip.reset_size()
	_tip.visible = true
	UI.sfx(self, "hover")
	_place_tip.call_deferred(i)

## once the words have wrapped, the box knows its height
func _place_tip(i: int) -> void:
	if i != _tip_slot or not _tip.visible:
		return
	_tip.reset_size()
	var at: Vector2 = (_slots[i] as Control).global_position
	_tip.position = Vector2(clampf(at.x + Slot.SIZE * 0.5 - _tip.size.x * 0.5, 12.0, root.size.x - _tip.size.x - 12.0), at.y - _tip.size.y - 12.0)

# ---------------------------------------------------------------- kept for the older screens

func _label(parent: Node, size: int, col: Color) -> Label:
	return UI.label(parent, "", size, col)

func _box(col: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(5)
	s.set_content_margin_all(6)
	return s

func say(text: String) -> void:
	_msg.text = text
	_msg_t = 2.0

# ---------------------------------------------------------------- every frame

func _numbers(f: Dictionary, hp: float, mx: float) -> void:
	var v := Vector2i(ceili(maxf(hp, 0.0)), ceili(mx))
	(f["bar"] as Control).call("set_value", hp / maxf(mx, 1.0))
	if _hp_shown.get(f["name"]) != v:
		_hp_shown[f["name"]] = v
		(f["hp"] as Label).text = "%d / %d" % [v.x, v.y]

func _face(f: Dictionary, icon: String, ring: Color) -> void:
	(f["face"] as Control).call("show_id", icon)
	(f["ring"] as Panel).add_theme_stylebox_override("panel", UI.ring(ring, 3, 8))

func _set_text(l: Label, t: String) -> void:
	if l.text != t:
		l.text = t

func _process(delta: float) -> void:
	_msg_t -= delta
	_msg.modulate.a = clampf(_msg_t, 0.0, 1.0)
	var me: Dictionary = arena.me
	if me.is_empty():
		return
	var h: Dictionary = me["h"]
	var cls := String(h["class"])
	var level := int(h.get("level", 1))
	if _list_for != cls:
		_list_for = cls
		_list = arena.slots()
		for i in mini(_list.size(), _slots.size()):
			(_slots[i] as Control).call("set_ability", _list[i])
		_face(_mine, "class_" + cls, UI.class_col(cls))
		(_mine["name"] as Label).add_theme_color_override("font_color", UI.class_col(cls))
	# you
	if _mine["who"] != level:
		_mine["who"] = level
		(_mine["name"] as Label).text = String(h["name"])
		(_mine["sub"] as Label).text = "Level %d %s" % [level, cls.capitalize()]
	_numbers(_mine, float(me["hp"]), float(me["max"]))
	var share: float = float(me["hp"]) / maxf(1.0, float(me["max"]))
	var danger := snappedf(clampf((0.35 - share) / 0.3, 0.0, 1.0), 0.05) if UI.fx() != "off" else 0.0
	if danger != _danger:
		_danger = danger
		_vignette.visible = danger > 0.0
		(_vignette.material as ShaderMaterial).set_shader_parameter("amount", danger * (0.75 if UI.fx() == "full" else 0.4))
	# experience
	var xp := Vector2i(int(h.get("xp", 0)), level)
	if xp != _xp_seen:
		var need: int = arena.town.roster._xp_needed(level)
		_xp.call("set_value", float(xp.x) / float(maxi(1, need)), _xp_seen.y >= 0 and level > _xp_seen.y)
		_xp_text.text = "Level %d   ·   %d / %d experience" % [level, xp.x, need]
		_xp_seen = xp
	# what is on you
	var left := [float(me.get("ward_t", 0.0)), float(arena.sprint_t)]
	for i in 2:
		var st: Array = _status[i]
		var secs := ceili(left[i])
		if secs != st[2]:
			st[2] = secs
			(st[0] as Control).visible = secs > 0
			(st[1] as Label).text = "%ds" % secs
	# the lord, then whatever you have picked
	var lord: Monster = null
	if arena.zones != null and arena.zones.lord != null and is_instance_valid(arena.zones.lord) and arena.alive(arena.zones.lord) \
			and arena.player.body.global_position.distance_to(arena.zones.lord.global_position) < 60.0:
		lord = arena.zones.lord
	(_lord["box"] as Control).visible = lord != null
	if lord != null:
		if _lord["who"] != lord:
			_lord["who"] = lord
			(_lord["name"] as Label).text = String(lord.def.get("name", "?"))
			(_lord["sub"] as Label).text = "Field lord"
			_face(_lord, "bone_rot", Color(1.0, 0.55, 0.1))
			(_lord["bar"] as Control).call("set_value", lord.hp / lord.max_hp, true)
		_numbers(_lord, lord.hp, lord.max_hp)
	var t: Monster = arena.target
	var show_foe := t != null and is_instance_valid(t) and t != lord
	(_foe["box"] as Control).visible = show_foe
	(_foe["box"] as Control).offset_top = 150.0 if lord != null else 24.0
	_cast.offset_top = (276.0 if lord != null else 150.0)
	var casting := false
	if show_foe:
		if _foe["who"] != t:
			_foe["who"] = t
			var boss := bool(t.def.get("boss", false))
			(_foe["name"] as Label).text = String(t.def.get("name", "?")).capitalize()
			_face(_foe, "bone_rot" if boss else "weapon", Color(1.0, 0.55, 0.1) if boss else UI.FOE)
			(_foe["bar"] as Control).call("set_value", t.hp / maxf(1.0, t.max_hp), true)
		var hunting := String(t.get_meta("mood", "idle")) == "fight"
		_set_text(_foe["sub"], "Has its eyes on you" if hunting else ("Attacking" if arena.attacking else "Not yet roused"))
		_numbers(_foe, t.hp, t.max_hp)
		var wind := float(t.get_meta("wind", 0.0))
		if wind > 0.0:
			casting = true
			_cast_bar.call("set_value", 1.0 - wind / Telegraph.WIND, true)
	_cast.visible = casting
	# the hotbar
	var pad: bool = arena.player.pad
	var gcd: float = float(me["gcd"])
	var far := 0.0
	if show_foe:
		far = arena._flat(t.global_position, arena.player.body.global_position) - arena.reach_of(t)
	for i in mini(_slots.size(), _list.size()):
		var a: Dictionary = _list[i]
		var s: Control = _slots[i]
		var cool: float = float(me["cd"].get(a["id"], 0.0))
		var frac := clampf(maxf(cool / maxf(1.0, float(a["cooldown"])), gcd / arena.GCD), 0.0, 1.0)
		s.call("set_cooldown", snappedf(frac, 0.005), ceili(cool) if cool > 0.0 else 0)
		var aimed: bool = String(a["kind"]) in ["strike", "volley", "drain"]
		s.call("set_state", 2 if arena.locked(a) else (1 if aimed and show_foe and far > 0.3 else 0))
		(s.get("key") as Control).call("show_key", Store.prompt("slot%d" % (i + 1), pad), pad)
		if String(a["id"]) == "potion":
			s.call("set_count", str(int(h.get("potions", 0))))
