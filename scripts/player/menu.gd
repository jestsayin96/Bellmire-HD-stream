extends CanvasLayer
## Pause and settings (Esc with nothing targeted, or Start). Works with mouse, keys or a controller: the D-pad or
## stick moves the highlight, A picks, B or Esc goes back.

const Store := preload("res://scripts/player/store.gd")

var player: Node3D
var open := false
var page := ""
var _root: Control
var _list: VBoxContainer
var _head: Label
var _wait_table: Dictionary = {}     # binding: which table and action the next press goes to
var _wait_action := ""

func setup(p: Node3D) -> void:
	player = p
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(shade)
	var mid := CenterContainer.new()
	mid.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(mid)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.08, 0.07, 0.06, 0.96)
	box.set_corner_radius_all(10)
	box.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", box)
	mid.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(620, 0)
	panel.add_child(v)
	_head = Label.new()
	_head.add_theme_font_size_override("font_size", 34)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_head)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 620)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)
	_root.visible = false

func show_menu() -> void:
	open = true
	_root.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	_page("pause")

func close() -> void:
	open = false
	_root.visible = false
	_wait_action = ""
	get_tree().paused = false
	Store.save_settings()

func _button(text: String, do: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(do)
	_list.add_child(b)
	return b

func _slider(text: String, key: String, lo: float, hi: float, stp: float) -> void:
	var row := HBoxContainer.new()
	_list.add_child(row)
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.custom_minimum_size = Vector2(260, 34)
	row.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = stp
	s.value = float(Store.opt[key])
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(s)
	s.value_changed.connect(func(v: float) -> void:
		Store.opt[key] = v
		Store.apply_volume()
		if player.cam != null:
			player.cam.fov = float(Store.opt["fov"]))

func _check(text: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = text
	c.add_theme_font_size_override("font_size", 20)
	c.button_pressed = bool(Store.opt[key])
	c.toggled.connect(func(on: bool) -> void: Store.opt[key] = on)
	_list.add_child(c)

## a button that steps through a few values
func _choice(text: String, key: String, values: Array) -> void:
	var b := _button("%s:  %s" % [text, String(Store.opt[key]).capitalize()], func() -> void: pass)
	b.pressed.connect(func() -> void:
		Store.opt[key] = values[(values.find(Store.opt[key]) + 1) % values.size()]
		b.text = "%s:  %s" % [text, String(Store.opt[key]).capitalize()])

func _page(name: String) -> void:
	page = name
	_wait_action = ""
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	match name:
		"pause":
			_head.text = "Paused"
			_button("Carry on", close)
			_button("Settings", _page.bind("settings"))
			_button("Keyboard", _page.bind("keys"))
			_button("Controller", _page.bind("pad"))
			_button("Play together (prototype)", _page.bind("coop"))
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
			_note("A prototype: one other player, on this PC or your own network. The creatures south of town are\nshared. The scar is solo for now.")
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
			_button("Back", _page.bind("pause"))
		"settings":
			_head.text = "Settings"
			_slider("Overall volume", "master", 0.0, 1.0, 0.05)
			_slider("Music", "music", 0.0, 1.0, 0.05)
			_slider("Effects", "effects", 0.0, 1.0, 0.05)
			_slider("Ambience", "ambience", 0.0, 1.0, 0.05)
			_slider("Mouse look speed", "mouse", 0.2, 3.0, 0.1)
			_slider("Stick look speed", "stick", 0.2, 3.0, 0.1)
			_slider("Field of view", "fov", 55.0, 100.0, 1.0)
			_check("Look up and down reversed", "invert_y")
			_choice("Interface effects", "ui_fx", ["full", "reduced", "off"])
			_check("View shakes when you are hit", "shake")
			_check("Critical hits pause for a beat", "hitstop")
			_check("Field camps and field lords outside the walls", "camps")
			_check("Let chat join in (!toast, !omen, !christen)", "chat")
			_check("Clean view for streaming (no hints)", "clean")
			_button("Show the guided start again", func() -> void:
				player.arena.guide.restart()
				close())
			_button("Start again from your stream hero", _page.bind("forget"))
			_button("Back", _page.bind("pause"))
		"forget":
			_head.text = "Start again?"
			_note("Your play-mode progress is set aside (kept as play_save.json.old) and your hero is\ncopied from the stream save the next time you start. The stream save is not touched.")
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
				var shown: String = Store.key_name(a) if name == "keys" else Store.pad_name(int(table[a]))
				_button("%s:   %s" % [Store.NAMES[a], shown], func() -> void:
					_wait_table = table
					_wait_action = a
					_head.text = "Press the new %s for %s" % ["key" if name == "keys" else "button", Store.NAMES[a]])
			_button("Put them all back", func() -> void:
				if name == "keys":
					Store.keys = Store.DEF_KEYS.duplicate()
				else:
					Store.pad = Store.DEF_PAD.duplicate()
				_page(name))
			_button("Back", _page.bind("pause"))
	for c in _list.get_children():
		if c is Button:
			c.grab_focus.call_deferred()
			break

func _note(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(l)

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
