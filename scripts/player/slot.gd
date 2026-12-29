extends Control
## One hotbar slot: framed icon, the cooldown sweep and its seconds, the key or button, a flash when it is ready.

const UI := preload("res://scripts/player/ui.gd")
const Icon := preload("res://scripts/player/icon.gd")
const Glyph := preload("res://scripts/player/glyph.gd")

const ROLE := {"strike": Color(0.86, 0.30, 0.22), "area": Color(0.93, 0.50, 0.15), "volley": Color(0.93, 0.50, 0.15),
	"drain": Color(0.66, 0.36, 0.86), "heal": Color(0.40, 0.82, 0.36), "healall": Color(0.40, 0.82, 0.36),
	"self_heal": Color(0.40, 0.82, 0.36), "potion": Color(0.40, 0.82, 0.36), "ward": Color(0.45, 0.70, 0.95),
	"haste": Color(0.98, 0.80, 0.30), "sprint": Color(0.98, 0.80, 0.30), "leap": Color(0.45, 0.85, 0.80), "retreat": Color(0.45, 0.85, 0.80)}
const SIZE := 78.0

static var _sweep: Shader

var index := 0
var icon: Control
var key: Control
var _ring: Panel
var _cool: ColorRect
var _num: Label
var _count: Label
var _flash: ColorRect
var _frac := -1.0
var _secs := -1
var _state := -1
var _role := Color.WHITE

func _init(i: int, a: Dictionary) -> void:
	index = i
	custom_minimum_size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var back := Panel.new()
	back.theme = UI.theme()
	back.add_theme_stylebox_override("panel", UI.box("slot"))
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	icon = Icon.new(String(a["id"]), SIZE - 12)
	icon.position = Vector2(6, 6)
	icon.size = Vector2(SIZE - 12, SIZE - 12)
	add_child(icon)
	_cool = ColorRect.new()
	_cool.position = icon.position
	_cool.size = icon.size
	_cool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _sweep == null:
		_sweep = Shader.new()
		_sweep.code = """shader_type canvas_item;
uniform float frac = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float a = fract(atan(p.x, -p.y) / 6.2831853 + 1.0);
	float dark = step(1.0 - frac, a) * step(0.001, frac);
	float edge = (1.0 - smoothstep(0.0, 0.012, abs(a - (1.0 - frac)))) * step(0.001, frac) * step(frac, 0.999);
	COLOR = vec4(vec3(1.0, 0.85, 0.45) * edge, max(dark * 0.72, edge * 0.9));
}"""
	var m := ShaderMaterial.new()
	m.shader = _sweep
	_cool.material = m
	add_child(_cool)
	_flash = ColorRect.new()
	_flash.position = icon.position
	_flash.size = icon.size
	_flash.color = Color(1.0, 0.92, 0.6, 0.0)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_ring = Panel.new()
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ring)
	_role = ROLE.get(String(a.get("kind", "")), UI.GOLD)
	_ring.add_theme_stylebox_override("panel", UI.ring(Color(_role, 0.85), 2, 0))
	_num = UI.label(self, "", 30, Color.WHITE, true)
	_num.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_count = UI.label(self, "", 17, Color.WHITE)
	_count.position = Vector2(SIZE - 34, 4)
	_count.size = Vector2(28, 20)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key = Glyph.new()
	add_child(key)
	key.position = Vector2(SIZE * 0.5, SIZE - 4)

func set_ability(a: Dictionary) -> void:
	icon.show_id(String(a["id"]))
	_role = ROLE.get(String(a.get("kind", "")), UI.GOLD)
	_state = -1

func set_count(text: String) -> void:
	if _count.text != text:
		_count.text = text

func set_cooldown(frac: float, secs: int) -> void:
	if not is_equal_approx(frac, _frac):
		# it has just come back
		if _frac > 0.02 and frac <= 0.0 and UI.fx() != "off" and is_inside_tree():
			_flash.color.a = 0.75
			create_tween().tween_property(_flash, "color:a", 0.0, 0.35)
			if UI.fx() == "full":
				pivot_offset = size * 0.5
				var tw := create_tween()
				tw.tween_property(self, "scale", Vector2.ONE * 1.12, 0.08)
				tw.tween_property(self, "scale", Vector2.ONE, 0.16)
		_frac = frac
		(_cool.material as ShaderMaterial).set_shader_parameter("frac", frac)
	if secs != _secs:
		_secs = secs
		_num.text = str(secs) if secs > 0 else ""

## 0 ready, 1 out of reach, 2 not yet learned
func set_state(s: int) -> void:
	if s == _state:
		return
	_state = s
	icon.modulate = Color.WHITE if s == 0 else (Color(1.0, 0.45, 0.4) if s == 1 else Color(0.35, 0.35, 0.38))
	_ring.add_theme_stylebox_override("panel", UI.ring(Color(_role, 0.85) if s == 0 else (Color(1.0, 0.2, 0.15) if s == 1 else Color(0.3, 0.3, 0.3)), 2, 0))

func press() -> void:
	if UI.fx() == "off" or not is_inside_tree():
		return
	pivot_offset = size * 0.5
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2.ONE * 0.9, 0.05)
	tw.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
