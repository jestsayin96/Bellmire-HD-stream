extends CanvasLayer
## The title screen over the living town at dusk (a camera wheeling slowly above the square, embers drifting up)
## and the loading screen that comes before it. Shown when the game is started with PLAY.bat.

const UI := preload("res://scripts/player/ui.gd")
const TIPS := [
	"A heavy blow shows a ring on the ground. Step out of it.",
	"Hold LT on a controller for Second Wind, Sprint and a potion.",
	"C shows your character. I opens your bags. M unrolls the map.",
	"The field camps get harder the farther you go: south, then west, then east.",
	"Rest by the fire at the inn to mend. It costs nothing.",
	"The job board pays for honest work. Follow the WORK HERE sign.",
	"Interface effects can be turned down in Settings for a busy stream.",
]

static var wanted := false          # set by boot.gd

var player: Node3D
var open := false
var _root: Control
var _title_bits: Control
var _buttons: VBoxContainer
var _load_bits: Control
var _bar: Control
var _what: Label
var _tip: Label
var _embers: CPUParticles2D
var _cam: Camera3D
var _angle := 0.7
var _hidden: Array = []

func _init() -> void:
	layer = 58                    # under the pause menu, so Settings opens over it
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_build()

func setup(p: Node3D) -> void:
	player = p

func _full(c: Control, parent: Node) -> Control:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c

func _build() -> void:
	if _root != null:
		return
	_root = Control.new()
	_root.theme = UI.theme()
	_full(_root, self)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	# loading: a warm dark ground of its own
	_load_bits = _full(Control.new(), _root)
	var dark := ColorRect.new()
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	float d = distance(UV, vec2(0.5, 0.62));
	vec3 c = mix(vec3(0.20, 0.10, 0.05), vec3(0.035, 0.022, 0.018), smoothstep(0.0, 0.75, d));
	float x = UV.x * 22.0;
	float roof = 0.83 - 0.05 * fract(sin(floor(x) * 91.7) * 4375.5) - 0.045 * (1.0 - abs(fract(x) - 0.5) * 2.0);
	float tower = step(abs(UV.x - 0.31), 0.018) * step(0.66 + abs(UV.x - 0.31) * 3.0, UV.y);
	if (UV.y > roof || tower > 0.5) c = vec3(0.018, 0.012, 0.012);
	vec2 cell = floor(UV * vec2(180.0, 100.0));
	float lit = step(0.985, fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453));
	if (UV.y > roof + 0.025 && lit > 0.5) c = vec3(1.0, 0.62, 0.2) * (0.75 + 0.25 * sin(TIME * 3.0 + cell.x));
	COLOR = vec4(c, 1.0);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	dark.material = m
	_full(dark, _load_bits)
	_what = UI.label(_load_bits, "", 24, UI.PARCH, true)
	_place(_what, 0.5, 0.60, 900, 36)
	_bar = preload("res://scripts/player/bar.gd").new(Color(0.95, 0.62, 0.18), Vector2(620, 22))
	_load_bits.add_child(_bar)
	_bar.set_anchors_preset(Control.PRESET_CENTER)
	_bar.anchor_top = 0.66
	_bar.anchor_bottom = 0.66
	_bar.offset_left = -310
	_bar.offset_right = 310
	_bar.offset_top = 0
	_bar.offset_bottom = 22
	_tip = UI.label(_load_bits, "", 20, UI.MUTED)
	_place(_tip, 0.5, 0.73, 1100, 30)
	# the title
	_title_bits = _full(Control.new(), _root)
	var veil := ColorRect.new()
	var vs := Shader.new()
	vs.code = """shader_type canvas_item;
void fragment() {
	float top = 1.0 - smoothstep(0.0, 0.55, UV.y);
	float low = smoothstep(0.5, 1.0, UV.y);
	float side = smoothstep(0.3, 0.72, abs(UV.x - 0.5));
	COLOR = vec4(0.05, 0.02, 0.012, clamp(top * 0.62 + low * 0.7 + side * 0.45, 0.0, 0.86));
}"""
	var vm := ShaderMaterial.new()
	vm.shader = vs
	veil.material = vm
	_full(veil, _title_bits)
	_buttons = VBoxContainer.new()
	_buttons.add_theme_constant_override("separation", 12)
	_title_bits.add_child(_buttons)
	_place(_buttons, 0.5, 0.62, 360, 200)
	for b: Array in [["Enter Bellmire", _play], ["Settings", _settings], ["Quit", _quit]]:
		var btn := UI.button(_buttons, b[0], b[1])
		btn.custom_minimum_size = Vector2(360, 58)
		btn.add_theme_font_override("font", UI.title_font())
		btn.add_theme_font_size_override("font_size", 26)
	var mark := Control.new()                    # the wordmark, drawn here: a bell over the name
	mark.draw.connect(_draw_mark.bind(mark))
	_full(mark, _root)
	var name_ := UI.label(mark, "BELLMIRE", 128, Color(1.0, 0.80, 0.38), true)
	name_.add_theme_constant_override("outline_size", 22)
	name_.add_theme_color_override("font_outline_color", Color(0.20, 0.07, 0.02))
	name_.add_theme_constant_override("shadow_offset_y", 9)
	_place(name_, 0.5, 0.24, 1200, 160)
	UI.shimmer(name_)
	var sub := UI.label(mark, "HD  ·  A  MEDIEVAL  ADVENTURE", 28, UI.PARCH, true)
	sub.add_theme_constant_override("outline_size", 10)
	_place(sub, 0.5, 0.355, 1000, 40)
	_embers = CPUParticles2D.new()
	_embers.amount = 90
	_embers.lifetime = 7.0
	_embers.preprocess = 7.0
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.direction = Vector2(0.2, -1.0)
	_embers.spread = 25.0
	_embers.initial_velocity_min = 40.0
	_embers.initial_velocity_max = 120.0
	_embers.gravity = Vector2(6, -8)
	_embers.scale_amount_min = 1.5
	_embers.scale_amount_max = 4.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.75, 0.25, 0.0))
	fade.set_color(1, Color(1.0, 0.30, 0.05, 0.0))
	fade.add_point(0.15, Color(1.0, 0.72, 0.25, 0.95))
	_embers.color_ramp = fade
	_root.add_child(_embers)
	_root.visible = false

func _place(c: Control, ax: float, ay: float, w: float, h: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = -w * 0.5
	c.offset_right = w * 0.5
	c.offset_top = -h * 0.5
	c.offset_bottom = h * 0.5
	if c is Label:
		(c as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(c as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _draw_mark(c: Control) -> void:
	var x := c.size.x * 0.5
	var y := c.size.y * 0.115
	var gold := Color(1.0, 0.80, 0.38)
	var ink := Color(0.20, 0.07, 0.02)
	var bell := PackedVector2Array([Vector2(-8, -38), Vector2(8, -38), Vector2(22, -24), Vector2(27, 8), Vector2(40, 24), Vector2(-40, 24), Vector2(-27, 8), Vector2(-22, -24)])
	for i in bell.size():
		bell[i] += Vector2(x, y)
	c.draw_colored_polygon(bell, gold)
	bell.append(bell[0])
	c.draw_polyline(bell, ink, 4.0, true)
	c.draw_circle(Vector2(x, y + 33), 9.0, ink)
	c.draw_circle(Vector2(x, y + 33), 6.0, gold)
	c.draw_arc(Vector2(x, y - 40), 8.0, PI, TAU, 16, gold, 4.0, true)
	var ly := c.size.y * 0.395
	for side in [-1.0, 1.0]:
		c.draw_line(Vector2(x + side * 26, ly), Vector2(x + side * 430, ly), Color(gold, 0.85), 2.0, true)
		c.draw_line(Vector2(x + side * 70, ly + 7), Vector2(x + side * 330, ly + 7), Color(gold, 0.45), 1.0, true)
		c.draw_circle(Vector2(x + side * 434, ly), 4.0, gold)
	c.draw_colored_polygon(PackedVector2Array([Vector2(x, ly - 11), Vector2(x + 14, ly), Vector2(x, ly + 11), Vector2(x - 14, ly)]), gold)

func _fit_embers() -> void:
	var s := _root.get_viewport_rect().size
	_embers.position = Vector2(s.x * 0.5, s.y + 20.0)
	_embers.emission_rect_extents = Vector2(s.x * 0.55, 10.0)
	_embers.emitting = UI.fx() == "full"
	_embers.visible = UI.fx() == "full"

func show_loading(progress: float, what := "Raising Bellmire...") -> void:
	_build()
	_root.visible = true
	_load_bits.visible = true
	_title_bits.visible = false
	_fit_embers()
	_what.text = what
	_bar.call("set_value", progress, true)
	if _tip.text == "":
		_tip.text = TIPS[randi() % TIPS.size()]

func show_title() -> void:
	_build()
	open = true
	_root.visible = true
	_load_bits.visible = false
	_title_bits.visible = true
	_fit_embers()
	if player == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var town: Node3D = player.arena.town
	if town.daylight != null:
		town.daylight.override_hour = 17.6
	_hidden.clear()
	for c: Node in player.find_children("*", "CanvasLayer", true, false):
		if c != self and c != player.menu and (c as CanvasLayer).visible:
			(c as CanvasLayer).visible = false
			_hidden.append(c)
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 62.0
		_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		town.add_child(_cam)
	_turn(0.0)
	_cam.make_current()
	(_buttons.get_child(0) as Button).grab_focus.call_deferred()

func hide_all() -> void:
	if _root == null:
		return
	_root.visible = false
	if not open:
		return
	open = false
	var town: Node3D = player.arena.town
	if town.daylight != null:
		town.daylight.override_hour = -1.0
	for c in _hidden:
		if is_instance_valid(c):
			c.visible = true
	_hidden.clear()
	if _cam != null:
		_cam.queue_free()
		_cam = null
	player.cam.make_current()

func _turn(delta: float) -> void:
	_angle += delta * 0.035
	var at: Vector3 = player.arena.town._market_pos
	_cam.global_position = at + Vector3(sin(_angle) * 46.0, 19.0, cos(_angle) * 46.0)
	_cam.look_at(at + Vector3(0, 4.0, 0))

func _process(delta: float) -> void:
	if not open or _cam == null or _root == null or _load_bits.visible:
		return
	_turn(delta)
	for v in player.arena.town.people:      # no chatter across the wordmark
		if is_instance_valid(v) and v._shout != null:
			v._shout.visible = false
	# Settings is up over us: get the big words out of its way
	_title_bits.visible = not player.menu.open
	_root.get_child(2).visible = not player.menu.open

func _play() -> void:
	UI.sfx(self, "quest", -6.0)
	hide_all()

func _settings() -> void:
	player.menu.show_menu()
	player.menu._page("settings")

func _quit() -> void:
	if player != null:
		player.save_play()
	get_tree().quit()
