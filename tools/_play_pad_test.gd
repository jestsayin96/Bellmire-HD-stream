extends RefCounted
## Controller checks with made-up gamepad events. Run: JESTS_PLAY=1 CAP_T=200 sh tools/_cap.sh tools/_play_pad_test.gd pad
var h
var fails := 0

func _btn(b: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		Input.parse_input_event(e)
		await h.wait(0.12)

func _axis(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	await h.wait(0.1)

func _ok(name: String, good: bool, note = "") -> void:
	print("[PAD] ", "ok   " if good else "FAIL ", name, "  ", note)
	fails += 0 if good else 1

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	h.town.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/" + name + ".png")

func run(host):
	h = host
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	var a = pl.arena
	var s = a.services
	print("[PAD] real controllers Godot sees: ", Input.get_connected_joypads().map(func(i): return Input.get_joy_name(i)))
	# a real pad's resting drift must not move anyone
	var from: Vector3 = pl.body.global_position
	await _axis(JOY_AXIS_LEFT_X, 0.15)
	await h.wait(0.6)
	_ok("deadzone holds", from.distance_to(pl.body.global_position) < 0.05)
	await _axis(JOY_AXIS_LEFT_X, 0.0)
	pl.body.global_position = Vector3(0, t.height_at(0, 100), 100)
	pl.body.reset_physics_interpolation()
	pl.yaw = PI
	from = pl.body.global_position
	await _axis(JOY_AXIS_LEFT_Y, -1.0)
	await h.wait(1.0)
	await _axis(JOY_AXIS_LEFT_Y, 0.0)
	var ran: float = from.distance_to(pl.body.global_position)
	_ok("left stick runs", ran > 3.0, snappedf(ran, 0.1))
	from = pl.body.global_position
	await _axis(JOY_AXIS_LEFT_Y, -0.55)
	await h.wait(1.0)
	await _axis(JOY_AXIS_LEFT_Y, 0.0)
	var walked: float = from.distance_to(pl.body.global_position)
	_ok("small tilt walks", walked > 0.8 and walked < ran * 0.7, snappedf(walked, 0.1))
	var y0: float = pl.yaw
	await _axis(JOY_AXIS_RIGHT_X, 1.0)
	await h.wait(0.5)
	await _axis(JOY_AXIS_RIGHT_X, 0.0)
	_ok("right stick turns camera", absf(angle_difference(y0, pl.yaw)) > 0.6)
	var d0: float = pl.dist
	await _btn(JOY_BUTTON_DPAD_DOWN)
	_ok("d-pad zooms", pl.dist > d0)
	await _btn(JOY_BUTTON_START)
	_ok("start opens the menu", pl.menu.open and t.get_tree().paused)
	pl.menu.close()
	await h.wait(0.2)
	_ok("controller prompts on", pl.pad and pl._help.text == pl._help_text())
	_ok("hotbar shows buttons", String(a.hud._slots[0].key.text).begins_with("X"), String(a.hud._slots[0].key.text))
	# fighting: beside the creatures, facing them
	var foe = null
	for n in t.get_children():
		if n is Monster and a.alive(n):
			foe = n
			break
	pl.body.global_position = foe.global_position + Vector3(0, 0, -10)
	pl.body.reset_physics_interpolation()
	pl.yaw = PI
	await h.wait(0.3)
	await _btn(JOY_BUTTON_LEFT_SHOULDER)
	_ok("LB targets", a.target != null)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _axis(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	_ok("RT attacks", a.attacking)
	await _shot("pad_fight")
	var used := 0
	for b in [JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_B, JOY_BUTTON_RIGHT_SHOULDER]:
		var before := str(a.me["cd"]) + str(a.me["gcd"])
		a.me["gcd"] = 0.0
		before = str(a.me["cd"]) + str(a.me["gcd"])
		await _btn(b)
		if str(a.me["cd"]) + str(a.me["gcd"]) != before:
			used += 1
	_ok("face/shoulder buttons fire abilities", used >= 1, "%d of 4 changed a cooldown" % used)
	a.me["h"]["potions"] = 2
	a.me["hp"] = float(a.me["max"]) * 0.3
	a.me["gcd"] = 0.0
	a.me["cd"].erase("potion")
	await _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)
	await _btn(JOY_BUTTON_B)
	await _axis(JOY_AXIS_TRIGGER_LEFT, 0.0)
	_ok("LT+B drinks (slot 7)", int(a.me["h"]["potions"]) == 1, a.me["h"]["potions"])
	a.tab_target()
	_ok("a target is picked", a.target != null)
	await _btn(JOY_BUTTON_BACK)
	_ok("view clears target", a.target == null)
	await _btn(JOY_BUTTON_BACK)
	_ok("view again opens the character screen", pl.sheet.open)
	await _btn(JOY_BUTTON_RIGHT_SHOULDER)
	_ok("RB turns to the bags", pl.sheet.tab == "bags")
	await _btn(JOY_BUTTON_B)
	_ok("B shuts it", not pl.sheet.open and not t.get_tree().paused)
	# a menu: the bank
	var bank: Vector3
	for p in s.places:
		if p[0] == "bank":
			bank = p[1]
	pl.body.global_position = bank + Vector3(0, 0, 1.2)
	pl.body.reset_physics_interpolation()
	a.me["h"]["gold"] = 100
	await h.wait(0.4)
	_ok("prompt names A", s._prompt.text.begins_with("A"), s._prompt.text)
	await _btn(JOY_BUTTON_A)
	_ok("A opens the bank", s.open == "bank")
	var purse := int(a.me["h"]["gold"])
	await _btn(JOY_BUTTON_A)
	_ok("A picks the first row", int(a.me["h"]["gold"]) == purse - 10, a.me["h"]["gold"])
	await _btn(JOY_BUTTON_DPAD_DOWN)
	await _btn(JOY_BUTTON_DPAD_DOWN)
	_ok("d-pad moves the choice", s._sel == 2, s._sel)
	await _shot("pad_menu")
	await _btn(JOY_BUTTON_B)
	_ok("B leaves", s.open == "")
	var k := InputEventKey.new()
	k.physical_keycode = KEY_H
	k.pressed = true
	Input.parse_input_event(k)
	await h.wait(0.3)
	_ok("a key brings key prompts back", not pl.pad and String(a.hud._slots[0].key.text).begins_with("1"))
	print("[PAD] FAILS=", fails)
	t.get_tree().quit()
