extends Node3D
## Playable mode, Stage 1 (docs/playable/FEASIBILITY_2026-12-26.md). Only added when JESTS_PLAY is set.
## Drives one hero body by hand with a WoW-style orbit camera. It never saves and never talks to Twitch or the hub.
##   W A S D   move (relative to the camera)     Shift   walk
##   drag either mouse button   look round       wheel   zoom
##   right button turns your character with the camera; both buttons run forward
##   H   hide / show the key help
##   Tab or left click: target    right click a creature: attack    1-5: hotbar    E: talk / use    Esc: clear target

const RUN := 5.6
const WALK := 2.2
const BODY_R := 0.3           # clearance from walls and fences
const STEP := 0.15            # longest single move, so a thin fence is never jumped over
const MAX_RISE := 0.45        # per step: steeper ground is a wall
const EYE := 1.6
const NEAR_D := 0.15
const TIGHT_D := 1.6
const FAR_D := 14.0
# controller (Xbox names). LT held turns X into slot 5.
const DEAD := 0.22            # stick movement below this is ignored
const PAD_SLOTS := {JOY_BUTTON_X: 0, JOY_BUTTON_Y: 1, JOY_BUTTON_B: 2, JOY_BUTTON_RIGHT_SHOULDER: 3}
const HELP_KEYS := "WASD move  ·  Shift walk  ·  drag mouse to look  ·  wheel zoom  ·  H hide this\nTab or click: target  ·  right click: attack  ·  1-7: abilities  ·  E: talk, shop, bank, jobs\nMonsters wait south of town, past the gate\nPractice copy: nothing here is saved and Twitch is off"
const HELP_PAD := "Left stick move (tilt a little to walk)  ·  right stick look  ·  D-pad up/down zoom  ·  Start hide this\nLB target  ·  RT attack  ·  X Y B RB: abilities 1-4  ·  LT+X Y B: slots 5-7  ·  A: talk, shop, bank, jobs\nIn a menu: D-pad choose, A pick, B leave  ·  View: clear target\nPractice copy: nothing here is saved and Twitch is off"

var pad := false              # the last thing touched was a controller: prompts show its buttons
var _pad_id := 0
var _lt := false
var _rt := false

var town: Node3D
var body: HeroBody
var cam: Camera3D
var yaw := 0.0                # where the camera looks; 0 = towards -Z
var pitch := deg_to_rad(-16.0)
var dist := 6.0
var _shown_d := 6.0
var _lmb := false
var _rmb := false
var _moving := false
var _solids: RtsCamera        # never added to the tree: only its list of houses, towers, wall and props
var _help: Label
var test_move := Vector2.ZERO # tests steer with this (x right, y forward)
var arena: Node               # the training ground: targeting, hotbar, creatures
var frozen := false           # knocked out
var room: Node3D              # the interior you are in, or null out in the town
var _door_out := Vector3.ZERO # the doorstep to come back out to
var _press := Vector2.ZERO
var _dragged := 0.0

func setup(t: Node3D) -> void:
	town = t
	var level := int(OS.get_environment("JESTS_PLAY_LEVEL")) if OS.get_environment("JESTS_PLAY_LEVEL") != "" else 12
	town.economy.renown = maxi(int(town.economy.renown), 4000)
	town.economy.town_level = level
	town.show_level(level, true)
	_take_hero()
	_quiet_world()
	_solids = RtsCamera.new()
	_solids.town = town
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.08
	cam.far = 2000.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_help = Label.new()
	_help.text = HELP_KEYS
	_help.position = Vector2(16, 12)
	_help.add_theme_font_size_override("font_size", 18)
	_help.add_theme_color_override("font_outline_color", Color.BLACK)
	_help.add_theme_constant_override("outline_size", 6)
	layer.add_child(_help)
	yaw = body.rotation.y + PI
	_place_camera(1.0)
	arena = load("res://scripts/player/arena.gd").new()
	add_child(arena)
	arena.setup(self)
	print("[PLAY] driving ", body.person_name, " level ", town.economy.town_level, " at ", body.global_position)

## the stream camera wants huge name plates and rings; at eye level they fill the screen
func _quiet_world() -> void:
	Townsfolk.rings_visible = false
	for r in town.find_children("SelectRing", "MeshInstance3D", true, false):
		(r as MeshInstance3D).visible = false
	for n in town.find_children("*", "Label3D", true, false):
		var lb := n as Label3D
		if lb.billboard != BaseMaterial3D.BILLBOARD_ENABLED or lb.pixel_size * lb.font_size < 0.18:
			continue          # painted signs and small print stay as they are
		lb.pixel_size = 0.18 / float(lb.font_size)
		lb.visibility_range_end = 18.0

## the named hero from the copied save; a practice knight when there is none
func _take_hero() -> void:
	var roster: Roster = town.roster
	roster.load_all()         # read only: the town has already blocked every write
	var want := OS.get_environment("JESTS_PLAY_NAME")
	if want == "":
		want = "JestSayin96"
	uid = ""
	for k in roster.heroes:
		if String((roster.heroes[k] as Dictionary).get("name", "")).to_lower() == want.to_lower():
			uid = String(k)
			break
	if uid == "":
		uid = "play"
		town.chat_line(uid, want, "!enlist knight")
		print("[PLAY] no hero called ", want, " in this save: using a practice knight")
	if not town.heroes.has(uid):
		town._raise(uid)
	body = town.heroes[uid]
	body.driven = true
	town.played_uid = body.user_id
	town.people.erase(body)   # the crowd never shoves the player or thins them out with distance
	go_to_square()
	for c in body.get_children():
		if c is Label3D or c.name == "SelectRing":
			c.visible = false

## the town rebuilds a hero's body when their calling changes: take up the new one where the old stood
func _retake() -> bool:
	if town == null or uid == "":
		return false
	var fresh = town.heroes.get(uid)
	if fresh == null or not is_instance_valid(fresh):
		return false
	body = fresh
	body.driven = true
	town.people.erase(body)
	for c in body.get_children():
		if c is Label3D or c.name == "SelectRing":
			c.visible = false
	if _last != Vector3.INF:
		body.global_position = _last
		body.reset_physics_interpolation()
	return true

var _last := Vector3.INF
var uid := ""

func go_to_square() -> void:
	leave()
	var start: Vector3 = town._post_clear(town._market_pos + Vector3(4.0, 0.0, 9.0), 0.6)
	start.y = town.height_at(start.x, start.z)
	body.global_position = start
	body.rotation.y = PI
	body.reset_physics_interpolation()

func still() -> bool:
	return not _moving

func _click(button: int, down: bool, at: Vector2) -> void:
	if down:
		_press = at
		_dragged = 0.0
	elif _dragged < 8.0 and arena != null:
		var m: Monster = arena.pick(_press)
		if m != null:
			arena.set_target(m)
			if button == MOUSE_BUTTON_RIGHT:
				arena.start_attack()

func _exit_tree() -> void:
	if _solids != null:
		_solids.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _use_pad(on: bool) -> void:
	if pad == on:
		return
	pad = on
	_help.text = HELP_PAD if on else HELP_KEYS

## which device was used last (a resting stick that drifts does not count)
func _input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton or (ev is InputEventJoypadMotion and absf(ev.axis_value) > 0.5):
		_pad_id = ev.device
		_use_pad(true)
	elif ev is InputEventKey or ev is InputEventMouseButton or (ev is InputEventMouseMotion and ev.screen_relative.length() > 2.0):
		_use_pad(false)

func _pad_button(b: int) -> void:
	var menu: bool = arena != null and arena.services.open != ""
	if b == JOY_BUTTON_START:
		_help.visible = not _help.visible
	elif b == JOY_BUTTON_DPAD_UP or b == JOY_BUTTON_DPAD_DOWN:
		var up := b == JOY_BUTTON_DPAD_UP
		if menu:
			arena.services.move_pick(-1 if up else 1)
		else:
			dist = clampf(dist + (-0.8 if up else 0.8), NEAR_D * 2.0, FAR_D)
	elif arena == null:
		return
	elif menu:
		if b == JOY_BUTTON_A:
			arena.services.take_pick()
		elif b == JOY_BUTTON_B:
			arena.services.close()
	elif b == JOY_BUTTON_BACK:
		arena.set_target(null)
	elif b == JOY_BUTTON_LEFT_SHOULDER:
		arena.tab_target()
	elif b == JOY_BUTTON_A:
		if not frozen:
			arena.services.interact()
	elif PAD_SLOTS.has(b):
		arena.use_slot(int(PAD_SLOTS[b]) + (4 if _lt and b != JOY_BUTTON_RIGHT_SHOULDER else 0))

func _stick(ax: int, ay: int) -> Vector2:
	var v := Vector2(Input.get_joy_axis(_pad_id, ax), Input.get_joy_axis(_pad_id, ay))
	var m := v.length()
	if m < DEAD:
		return Vector2.ZERO
	return v / m * minf((m - DEAD) / (1.0 - DEAD), 1.0)      # no jump at the edge of the deadzone

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventJoypadButton:
		if ev.pressed:
			_pad_button(ev.button_index)
	elif ev is InputEventJoypadMotion:
		if ev.axis == JOY_AXIS_TRIGGER_LEFT:
			_lt = ev.axis_value > 0.5
		elif ev.axis == JOY_AXIS_TRIGGER_RIGHT:
			var down: bool = ev.axis_value > 0.5
			if down and not _rt and arena != null and arena.services.open == "":
				if arena.target == null:
					arena.tab_target()
				if arena.target != null:
					arena.start_attack()
			_rt = down
	elif ev is InputEventMouseButton:
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				_lmb = ev.pressed
				_click(MOUSE_BUTTON_LEFT, ev.pressed, ev.position)
			MOUSE_BUTTON_RIGHT:
				_rmb = ev.pressed
				_click(MOUSE_BUTTON_RIGHT, ev.pressed, ev.position)
			MOUSE_BUTTON_WHEEL_UP:
				if ev.pressed:
					dist = maxf(NEAR_D * 2.0, dist - 0.8)
			MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed:
					dist = minf(FAR_D, dist + 0.8)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if _lmb or _rmb else Input.MOUSE_MODE_VISIBLE
	elif ev is InputEventMouseMotion and (_lmb or _rmb):
		_dragged += ev.screen_relative.length()
		yaw -= ev.screen_relative.x * 0.004
		pitch = clampf(pitch - ev.screen_relative.y * 0.004, deg_to_rad(-70.0), deg_to_rad(35.0))
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_H:
				_help.visible = not _help.visible
			KEY_TAB:
				if arena != null:
					arena.tab_target()
			KEY_ESCAPE:
				if arena != null:
					if arena.services.open != "":
						arena.services.close()
					else:
						arena.set_target(null)
			KEY_E:
				if arena != null and not frozen:
					arena.services.interact()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7:
				if arena != null:
					var n: int = ev.physical_keycode - KEY_1
					if arena.services.open != "":
						arena.services.choose(n)      # a shop or board is up: the numbers pick from it
					else:
						arena.use_slot(n)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_lt = false
		_rt = false
		_lmb = false
		_rmb = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _wish() -> Vector2:
	if test_move != Vector2.ZERO:
		return test_move
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or (_lmb and _rmb):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_S):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		v.x += 1.0
	if v == Vector2.ZERO:
		var s := _stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
		v = Vector2(s.x, -s.y)
	return v

func _physics_process(delta: float) -> void:
	if body != null and is_instance_valid(body):
		_last = body.global_position
	elif not _retake():
		_moving = false
		return
	if frozen:
		_moving = false
		return
	var w := _wish()
	_moving = w != Vector2.ZERO
	if _rmb and not _moving:
		body.rotation.y = yaw + PI
	var ap: AnimationPlayer = body._anim
	if ap != null and not ap.is_playing() and not body.fallen:   # a swing ended: back to the run or the stand
		Rig.play(ap, "Running_A" if _moving else Rig.idle_of(ap))
	if not _moving:
		return
	var tilt := minf(w.length(), 1.0)
	w = w.normalized()
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var dir := fwd * w.y + right * w.x
	body.rotation.y = atan2(dir.x, dir.z)      # no strafe or backpedal clips yet: face the way you go
	var pace := WALK if Input.is_physical_key_pressed(KEY_SHIFT) or tilt < 0.6 else RUN
	if arena != null and arena.sprint_t > 0.0:
		pace *= 1.5
	var left := pace * minf(delta, 0.05)
	while left > 0.0:
		var s := minf(left, STEP)
		left -= s
		body.global_position = move_from(body.global_position, dir * s)

## through a door: the room is built as you go in and freed as you leave
func enter(step_at: Vector3) -> void:
	if room != null:
		return
	_door_out = step_at
	room = load("res://scripts/player/interiors.gd").new()
	room.setup(self)
	cam.environment = room.environment()
	_warp(room.entry(), PI)
	yaw = 0.0
	dist = minf(dist, 4.5)
	arena.set_target(null)

func leave() -> void:
	if room == null:
		return
	cam.environment = null
	room.queue_free()
	room = null
	_warp(_door_out, body.rotation.y)

func _warp(at: Vector3, face: float) -> void:
	body.global_position = at
	body.rotation.y = face
	body.reset_physics_interpolation()
	_shown_d = 0.0

## one short step from p: walls push sideways (so you slide along them), water and cliffs stop you
func move_from(p: Vector3, step: Vector3) -> Vector3:
	if room != null and p.y < room.AT.y + 10.0:
		return room.move(p, step, BODY_R)
	var q := p + step
	for i in range(3):
		var r: Array = town.solid_at(q, BODY_R)
		if r.is_empty():
			break
		var ax: Vector2 = r[1]
		var az: Vector2 = r[2]
		var he: Vector2 = r[3]
		var d := Vector2(q.x, q.z) - (r[0] as Vector2)
		var lx := d.dot(ax)
		var lz := d.dot(az)
		var gx := he.x + BODY_R + 0.005 - absf(lx)
		var gz := he.y + BODY_R + 0.005 - absf(lz)
		var push := ax * signf(lx if lx != 0.0 else 1.0) * gx if gx < gz else az * signf(lz if lz != 0.0 else 1.0) * gz
		q.x += push.x
		q.z += push.y
	q.y = town.height_at(q.x, q.z)
	# standing inside something already (a doorstep, a start point) is never a trap: you may walk out
	if not town.solid_at(q, BODY_R - 0.01).is_empty() and town.solid_at(p, BODY_R - 0.01).is_empty():
		return p
	if town.in_river(q) and not town.in_river(p):
		return p
	if q.y - town.height_at(p.x, p.z) > MAX_RISE * maxf(step.length() / STEP, 0.2):
		return p
	return q

func _process(delta: float) -> void:
	if body != null and is_instance_valid(body):
		var look := _stick(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
		yaw -= look.x * 2.8 * delta
		pitch = clampf(pitch - look.y * 1.9 * delta, deg_to_rad(-70.0), deg_to_rad(35.0))
		_place_camera(delta)

func _place_camera(delta: float) -> void:
	var head := body.get_global_transform_interpolated().origin + Vector3(0.0, EYE, 0.0)
	var back := _back(pitch)
	var clear := _clear_length(head, back, dist)
	# in at once when something is in the way, out again gently
	_shown_d = clear if clear < _shown_d else lerpf(_shown_d, clear, minf(delta * 6.0, 1.0))
	# back to a wall: rise just over your own head and keep looking the same way, not into your hood
	var raise := maxf(0.0, TIGHT_D - _shown_d) * 0.55
	cam.global_position = head + back * _shown_d + Vector3(0.0, raise, 0.0)
	cam.look_at(cam.global_position - back, Vector3.UP)
	if body._mdl != null:
		body._mdl.visible = _shown_d > NEAR_D

func _back(p: float) -> Vector3:
	return Vector3(sin(yaw) * cos(p), -sin(p), cos(yaw) * cos(p))

## how far back the camera can go before a house, wall, tower, big prop or the ground is in the way
func _clear_length(head: Vector3, back: Vector3, want: float) -> float:
	if room != null:
		return room.clear_length(head, back, want)
	var rects: Array = _solids._house_rects()
	var near: Array = []
	for r in rects:
		if Vector2(head.x, head.z).distance_to(r[0]) < want + float(r[5]) + 1.0:
			near.append(r)
	var d := 0.2
	while d <= want:
		var p := head + back * d
		if p.y < town.height_at(p.x, p.z) + 0.25:
			return maxf(0.2, d - 0.2)
		for r in near:
			var o := Vector2(p.x, p.z) - (r[0] as Vector2)
			var he: Vector2 = r[3]
			if p.y < float(r[4]) and absf(o.dot(r[1])) < he.x + 0.05 and absf(o.dot(r[2])) < he.y + 0.05:
				return maxf(0.2, d - 0.15)
		d += 0.2
	return want
