extends Control
## The ribbon a great moment arrives on: a dark band that opens outwards, gold lines, the words in Cinzel,
## and sparks for a level or a rare find. It sits in the upper third, never over the middle of the fight.

const UI := preload("res://scripts/player/ui.gd")

var head: Label
var sub: Label
var _band: ColorRect
var _sparks: CPUParticles2D
var _tw: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -600
	offset_right = 600
	offset_top = 200
	offset_bottom = 330
	_band = ColorRect.new()
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform vec4 gold : source_color = vec4(0.95, 0.76, 0.36, 1.0);
void fragment() {
	float side = 1.0 - smoothstep(0.18, 0.5, abs(UV.x - 0.5));
	float body = smoothstep(0.02, 0.2, UV.y) * (1.0 - smoothstep(0.8, 0.98, UV.y));
	float line = (1.0 - smoothstep(0.0, 0.012, abs(UV.y - 0.09))) + (1.0 - smoothstep(0.0, 0.012, abs(UV.y - 0.91)));
	float thin = (1.0 - smoothstep(0.0, 0.006, abs(UV.y - 0.15))) + (1.0 - smoothstep(0.0, 0.006, abs(UV.y - 0.85)));
	float glint = smoothstep(0.93, 0.97, fract(UV.x * 0.8 - TIME * 0.35));
	vec3 c = mix(vec3(0.07, 0.035, 0.02), gold.rgb * (1.0 + glint * 0.7), clamp(line + thin * 0.55, 0.0, 1.0));
	float a = max(body * 0.82, clamp(line + thin * 0.55, 0.0, 1.0)) * side;
	float diamond = 1.0 - smoothstep(0.9, 1.0, abs(UV.x - 0.5) * 120.0 + abs(UV.y - 0.09) * 16.0);
	COLOR = vec4(mix(c, gold.rgb, diamond), max(a, diamond));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_band.material = m
	add_child(_band)
	_sparks = CPUParticles2D.new()
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 70
	_sparks.lifetime = 1.4
	_sparks.explosiveness = 0.85
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(320, 30)
	_sparks.position = Vector2(600, 62)
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 90.0
	_sparks.initial_velocity_min = 60.0
	_sparks.initial_velocity_max = 210.0
	_sparks.gravity = Vector2(0, 150)
	_sparks.scale_amount_min = 2.0
	_sparks.scale_amount_max = 5.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.93, 0.6, 1.0))
	fade.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
	_sparks.color_ramp = fade
	add_child(_sparks)
	head = UI.label(self, "", 56, UI.GOLD, true)
	head.position = Vector2(0, 18)
	head.size = Vector2(1200, 68)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub = UI.label(self, "", 24, UI.TEXT)
	sub.position = Vector2(0, 86)
	sub.size = Vector2(1200, 30)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	modulate.a = 0.0

func show_banner(title: String, under: String, sparkle := false) -> void:
	head.text = title
	sub.text = under
	UI.shimmer(head)
	if _tw != null:
		_tw.kill()
	var candy := UI.fx()
	modulate.a = 1.0 if candy == "off" else 0.0
	_tw = create_tween()
	if candy != "off":
		_band.pivot_offset = Vector2(600, 65)
		_band.scale = Vector2(0.05, 1.0) if candy == "full" else Vector2.ONE
		head.pivot_offset = Vector2(600, 34)
		head.scale = Vector2.ONE * (1.6 if candy == "full" else 1.0)
		_tw.tween_property(self, "modulate:a", 1.0, 0.16)
		_tw.parallel().tween_property(_band, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tw.parallel().tween_property(head, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_interval(3.0)
	_tw.tween_property(self, "modulate:a", 0.0, 0.6)
	if sparkle and candy == "full":
		_sparks.restart()
