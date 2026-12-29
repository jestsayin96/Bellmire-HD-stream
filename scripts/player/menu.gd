extends CanvasLayer
## Pause and settings (Esc with nothing targeted, or Start). Works with mouse, keys or a controller: the D-pad or
## stick moves the highlight, A picks, B or Esc goes back, LB and RB change tab.

const Store := preload("res://scripts/player/store.gd")
const UI := preload("res://scripts/player/ui.gd")
const Glyph := preload("res://scripts/player/glyph.gd")
const TABS := [["pause", "Game"], ["settings", "Settings"], ["keys", "Keyboard"], ["pad", "Controller"], ["coop", "Together"]]

var player: Node3D
var open := false
var page := ""
var _root: Control
var _panel: PanelContainer
var _list: VBoxContainer
var _head: Label
var _tabs: Dictionary = {}
var _foot: Label
var _wait_table: Dictionary = {}     # binding: which table and action the next press goes to
var _wait_action := ""

func setup(p: Node3D) -> void:
	player = p
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UI.theme()
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR = vec4(0.02, 0.012, 0.008, 0.45 + 0.45 * smoothstep(0.2, 0.8, d));
}"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	shade.material = sm
	_root.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mid := CenterContainer.new()
	_root.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	mid.add_child(_panel)
	_panel.add_child(UI.torchlight(0.12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.custom_minimum_size = Vector2(720, 0)
	_panel.add_child(v)
	_head = UI.label(v, "", 40, UI.GOLD, true)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.shimmer(_head)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	v.add_child(bar)
	for t: Array in TABS:
		var b := UI.button(bar, t[1], _page.bind(t[0]))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_override("font", UI.title_font())
		b.add_theme_font_size_override("font_size", 18)
		_tabs[t[0]] = b
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(720, 560)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 16)
	pad.add_theme_constant_override("margin_top", 6)
	scroll.add_child(pad)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 7)
	pad.add_child(_list)
	_foot = UI.label(v, "", 16, UI.MUTED)
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_root.visible = false

func show_menu() -> void:
	open = true
	_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_page("pause")
	UI.open_anim(_panel)

func close() -> void:
	open = false
	_root.visible = false
	_wait_action = ""
	get_tree().paused = false
	UI.sfx(self, "close")
	Store.save_settings()

func _button(text: String, do: Callable) -> Button:
	var b := UI.button(_list, text, do)
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(0, 46)
	return b

func _section(text: String) -> void:
	var l := UI.label(_list, text, 22, UI.GOLD, true)
	l.custom_minimum_size = Vector2(0, 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var rule := ColorRect.new()
	rule.color = Color(UI.GOLD_DIM, 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	_list.add_child(rule)

func _slider(text: String, key: String, lo: float, hi: float, stp: float) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_list.add_child(row)
	var l := UI.label(row, text, 20)
	l.custom_minimum_size = Vector2(230, 36)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = stp
	s.value = float(Store.opt[key])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	var n := UI.label(row, "", 18, UI.MUTED)
	n.custom_minimum_size = Vector2(56, 0)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var show := func(v: float) -> void:
		n.text = "%d%%" % roundi(v * 100.0) if hi <= 1.0 else ("%d°" % int(v) if key == "fov" else "%.1f×" % v)
	show.call(s.value)
	s.focus_entered.connect(func() -> void: l.add_theme_color_override("font_color", UI.GOLD))
	s.focus_exited.connect(func() -> void: l.add_theme_color_override("font_color", UI.TEXT))
	s.value_changed.connect(func(v: float) -> void:
		Store.opt[key] = v
		show.call(v)
		UI.sfx(self, "hover")
		Store.apply_volume()
		if player.cam != null:
			player.cam.fov = float(Store.opt["fov"]))

func _check(text: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.add_theme_font_size_override("font_size", 20)
	c.button_pressed = bool(Store.opt[key])
	c.toggled.connect(func(on: bool) -> void: Store.opt[key] = on)
	UI.lively(c)
	_list.add_child(c)

## a button that steps through a few values
func _choice(text: String, key: String, values: Array) -> void:
	var b := _button("%s:  %s" % [text, String(Store.opt[key]).capitalize()], Callable())
	b.pressed.connect(func() -> void:
		Store.opt[key] = values[(values.find(Store.opt[key]) + 1) % values.size()]
		b.text = "%s:  %s" % [text, String(Store.opt[key]).capitalize()])

## one binding: what it does on the left, its key or button drawn on the right
func _binding(table: Dictionary, a: String, keys: bool) -> void:
	var shown: String = Store.key_name(a) if keys else Store.pad_name(int(table[a]))
	var b := _button(String(Store.NAMES[a]), func() -> void:
		_wait_table = table
		_wait_action = a
		_head.text = "Press the new %s for %s" % ["key" if keys else "button", Store.NAMES[a]])
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var g: Control = Glyph.new()
	g.call("show_key", shown, not keys)
	b.add_child(g)
	b.resized.connect(func() -> void: g.position = Vector2(b.size.x - 60.0, b.size.y * 0.5))

func _page(name: String) -> void:
	page = name
	_wait_action = ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for k in _tabs:
		var on: bool = k == name or (name == "forget" and k == "settings")
		(_tabs[k] as Button).add_theme_stylebox_override("normal", UI.box("button_hover" if on else "button"))
		(_tabs[k] as Button).add_theme_color_override("font_color", UI.GOLD if on else UI.TEXT)
	_foot.text = "A choose  ·  B back  ·  LB / RB tabs" if player.pad else "Click to choose  ·  Esc back"
	match name:
		"pause":
			_head.text = "Paused"
			_button("Carry on", close)
			_button("Character and bags", func() -> void:
				close()
				player.sheet.show_sheet("character"))
			_button("Map of the valley", func() -> void:
				close()
				if player.map != null:
					player.map.toggle())
			_button("Back to the square", func() -> void:
				close()
				if player.arena != null and not player.arena.below.active():
					player.go_to_square())
			_button("Save and quit", func() -> void:
				player.save_play()
				Store.save_settings()
				get_tree().quit())
		"coop":
			var co: Node = player.arena.coop
			_head.text = "Play together"
			_note("A prototype: one other player, on this PC or your own network. The creatures south of town are shared. The scar is solo for now.")
			_note("Now: %s" % co.status)
			if co.mode == "":
				_button("Host", func() -> void:
					co.host()
					_page("coop"))
				var line := LineEdit.new()
				line.placeholder_text = "Join code"
				line.add_theme_font_size_override("font_size", 22)
				_list.add_child(line)
				_button("Join with the code", func() -> void:
					co.join(line.text)
					_page("coop"))
			else:
				_button("Stop playing together", func() -> void:
					co.leave()
					_page("coop"))
		"settings":
			_head.text = "Settings"
			_section("Sound")
			_slider("Overall volume", "master", 0.0, 1.0, 0.05)
			_slider("Music", "music", 0.0, 1.0, 0.05)
			_slider("Effects", "effects", 0.0, 1.0, 0.05)
			_slider("Ambience", "ambience", 0.0, 1.0, 0.05)
			_section("Looking around")
			_slider("Mouse look speed", "mouse", 0.2, 3.0, 0.1)
			_slider("Stick look speed", "stick", 0.2, 3.0, 0.1)
			_slider("Field of view", "fov", 55.0, 100.0, 1.0)
			_check("Look up and down reversed", "invert_y")
			_section("Show and feel")
			_choice("Interface effects", "ui_fx", ["full", "reduced", "off"])
			_check("View shakes when you are hit", "shake")
			_check("Critical hits pause for a beat", "hitstop")
			_check("Clean view for streaming (no hints)", "clean")
			_section("The game")
			_check("Field camps and field lords outside the walls", "camps")
			_check("Let chat join in (!toast, !omen, !christen)", "chat")
			_button("Show the guided start again", func() -> void:
				player.arena.guide.restart()
				close())
			_button("Start again from your stream hero", _page.bind("forget"))
		"forget":
			_head.text = "Start again?"
			_note("Your play-mode progress is set aside (kept as play_save.json.old) and your hero is copied from the stream save the next time you start. The stream save is not touched.")
			_button("No, keep my progress", _page.bind("settings"))
			_button("Yes, set it aside and quit", func() -> void:
				player.no_save = true
				Store.forget_save()
				get_tree().quit())
		"keys", "pad":
			var table: Dictionary = Store.keys if name == "keys" else Store.pad
			_head.text = "Keyboard" if name == "keys" else "Controller"
			_note("Pick a line, then press the new %s." % ("key" if name == "keys" else "button"))
			if name == "pad":
				_note("Left stick walks, right stick looks, RT attacks, hold LT for Second Wind, Sprint and Potion.")
			for a in (Store.KEY_ORDER if name == "keys" else Store.PAD_ORDER):
				_binding(table, a, name == "keys")
			_button("Put them all back", func() -> void:
				if name == "keys":
					Store.keys = Store.DEF_KEYS.duplicate()
				else:
					Store.pad = Store.DEF_PAD.duplicate()
				_page(name))
	_focus_first.call_deferred()

func _focus_first() -> void:
	if not open:
		return
	for c in _list.get_children():
		if c is Button:
			c.grab_focus()
			return

func _note(text: String) -> void:
	var l := UI.label(_list, text, 18, UI.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(660, 0)

func _turn_tab(by: int) -> void:
	var names: Array = TABS.map(func(t): return t[0])
	var i := names.find("settings" if page == "forget" else page)
	_page(names[wrapi(i + by, 0, names.size())])

func _input(ev: InputEvent) -> void:
	if not open:
		return
	if _wait_action != "":
		var got := -1
		if page == "keys" and ev is InputEventKey and ev.pressed and not ev.echo:
			if ev.physical_keycode != KEY_ESCAPE and ev.physical_keycode != KEY_H:
				got = ev.physical_keycode
			else:
				got = -2
		elif page == "pad" and ev is InputEventJoypadButton and ev.pressed:
			var reserved := [JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT]
			got = -2 if reserved.has(ev.button_index) else ev.button_index
		elif ev is InputEventKey and ev.pressed and ev.physical_keycode == KEY_ESCAPE:
			got = -2
		if got != -1:
			if got >= 0:
				Store.bind(_wait_table, _wait_action, got)
				Store.save_settings()
			get_viewport().set_input_as_handled()
			_page(page)
		return
	if ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		get_viewport().set_input_as_handled()
		_turn_tab(-1 if ev.button_index == JOY_BUTTON_LEFT_SHOULDER else 1)
		return
	var back := false
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_ESCAPE:
		back = true
	elif ev is InputEventJoypadButton and ev.pressed and (ev.button_index == JOY_BUTTON_B or ev.button_index == JOY_BUTTON_START):
		back = true
	if back:
		get_viewport().set_input_as_handled()
		if page == "pause":
			close()
		else:
			_page("pause")
