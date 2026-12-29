extends CanvasLayer
## The minimap, the name of where you are, and the full map (M, the D-pad's left, or the pause menu). The map is
## drawn once, like a hand-drawn chart, from the real town: its river, roads, roofs, wall, gates, hills and camps.

const UI := preload("res://scripts/player/ui.gd")
const Zones := preload("res://scripts/player/zones.gd")

const SPAN := Rect2(-280.0, -210.0, 560.0, 420.0)    # the metres the chart covers (x, z)
const SHEET := Vector2i(1200, 900)
const MINI := 228.0
const NEAR := 55.0             # m from the middle of the minimap to its rim

var player: Node3D
var town: Node3D
var open := false
var zone := ""
var _bake: SubViewport
var _tex: Texture2D
var _mini: Control
var _face: ColorRect
var _marks: Control
var _where: Label
var _enter: Label
var _enter_tw: Tween
var _full: Control
var _panel: PanelContainer
var _chart: Control
var _t := 0.0
var _zt := 0.0

func setup(p: Node3D) -> void:
	player = p
	town = p.arena.town
	layer = 39                 # under the HUD's words and every menu
	process_mode = Node.PROCESS_MODE_ALWAYS
	_draw_chart()
	_build_mini()
	_build_full()

# ---------------------------------------------------------------- the chart, drawn once

func _px(x: float, z: float) -> Vector2:
	return Vector2((x - SPAN.position.x) / SPAN.size.x * SHEET.x, (z - SPAN.position.y) / SPAN.size.y * SHEET.y)

func _wall_shape() -> Array:
	var e: Dictionary = town._wall_info
	var auth: Dictionary = town._auth.get("wall", {}) if town._auth_on else {}
	return [float(e.get("ax", 60.0)), float(e.get("az", 60.0)), float(auth.get("n", 2.0))]

func in_town(p: Vector3) -> bool:
	var w := _wall_shape()
	return pow(absf(p.x / w[0]), w[2]) + pow(absf(p.z / w[1]), w[2]) < 1.0

func _draw_chart() -> void:
	_bake = SubViewport.new()
	_bake.size = SHEET
	_bake.disable_3d = true
	_bake.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_bake)
	var c := Control.new()
	c.size = Vector2(SHEET)
	_bake.add_child(c)
	c.draw.connect(_paint.bind(c))
	_tex = _bake.get_texture()

func _paint(c: Control) -> void:
	var ink := Color(0.28, 0.17, 0.08)
	var k := SHEET.x / SPAN.size.x                      # pixels to the metre
	var rng := RandomNumberGenerator.new()
	rng.seed = 96
	c.draw_rect(Rect2(Vector2.ZERO, Vector2(SHEET)), Color(0.86, 0.76, 0.54))
	for i in 1400:                                       # the grain of the paper
		var at := Vector2(rng.randf() * SHEET.x, rng.randf() * SHEET.y)
		c.draw_circle(at, rng.randf_range(3.0, 26.0), Color(0.45, 0.30, 0.12, rng.randf_range(0.015, 0.05)))
	var wall := _wall_shape()
	var river := PackedVector2Array()
	for p: Vector3 in town.river_pts:
		river.append(_px(p.x, p.z))
	# hills and woods, outside the wall
	var z := SPAN.position.y + 8.0
	while z < SPAN.end.y:
		var x := SPAN.position.x + 8.0
		while x < SPAN.end.x:
			var wx := x + rng.randf_range(-4.0, 4.0)
			var wz := z + rng.randf_range(-4.0, 4.0)
			x += 13.0
			if pow(absf(wx / (wall[0] + 14.0)), wall[2]) + pow(absf(wz / (wall[1] + 14.0)), wall[2]) < 1.0:
				continue
			if town.river_dist(wx, wz) < 16.0 or _by_camp(wx, wz, 26.0):
				continue
			var h: float = town.height_at(wx, wz)
			var at := _px(wx, wz)
			if h > 5.0:
				var s := clampf(6.0 + h * 0.5, 8.0, 17.0)
				c.draw_colored_polygon(PackedVector2Array([at + Vector2(-s, s * 0.5), at + Vector2(0, -s * 0.8), at + Vector2(s, s * 0.5)]), Color(0.62, 0.48, 0.30, 0.75))
				c.draw_polyline(PackedVector2Array([at + Vector2(-s, s * 0.5), at + Vector2(0, -s * 0.8), at + Vector2(s, s * 0.5)]), ink, 1.6, true)
			elif rng.randf() < 0.30:
				c.draw_circle(at + Vector2(1.5, 1.5), 5.0, Color(ink, 0.45))
				c.draw_circle(at, 5.0, Color(0.36, 0.45, 0.22))
		z += 13.0
	if river.size() > 1:
		c.draw_polyline(river, ink, town.RIVER_W * 2.0 * k + 4.0, true)
		c.draw_polyline(river, Color(0.42, 0.60, 0.68), town.RIVER_W * 2.0 * k, true)
		c.draw_polyline(river, Color(0.60, 0.76, 0.80), town.RIVER_W * 0.7 * k, true)
	for seg: Array in town._road_segs:
		var a := _px((seg[0] as Vector3).x, (seg[0] as Vector3).z)
		var b := _px((seg[1] as Vector3).x, (seg[1] as Vector3).z)
		c.draw_line(a, b, Color(ink, 0.6), float(seg[2]) * 2.0 * k + 3.0, true)
	for seg: Array in town._road_segs:
		var a := _px((seg[0] as Vector3).x, (seg[0] as Vector3).z)
		var b := _px((seg[1] as Vector3).x, (seg[1] as Vector3).z)
		c.draw_line(a, b, Color(0.94, 0.86, 0.66), float(seg[2]) * 2.0 * k, true)
	for plot: Dictionary in town.plots:
		var pp: Vector3 = plot["pos"]
		c.draw_set_transform(_px(pp.x, pp.z), -float(plot.get("yaw", 0.0)), Vector2.ONE)
		var r := Rect2(-3.0 * k, -2.6 * k, 6.0 * k, 5.2 * k)
		c.draw_rect(r, Color(0.63, 0.31, 0.18) if not plot.has("shop") else Color(0.30, 0.36, 0.55))
		c.draw_rect(r, ink, false, 1.5)
		c.draw_line(Vector2(r.position.x, 0), Vector2(r.end.x, 0), Color(ink, 0.6), 1.0)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# the wall, open at its gates
	var gates: Array = town._wall_info.get("gates", [])
	var prev := Vector2.INF
	for i in 241:
		var a := TAU * i / 240.0
		var cs := cos(a)
		var sn := sin(a)
		var wx: float = wall[0] * signf(cs) * pow(absf(cs), 2.0 / wall[2])
		var wz: float = wall[1] * signf(sn) * pow(absf(sn), 2.0 / wall[2])
		var here := _px(wx, wz)
		var gap := false
		for g: Vector3 in gates:
			gap = gap or Vector2(g.x - wx, g.z - wz).length() < 5.0
		if gap:
			prev = Vector2.INF
			continue
		if prev != Vector2.INF:
			c.draw_line(prev, here, ink, 9.0, true)
			c.draw_line(prev, here, Color(0.64, 0.60, 0.54), 5.0, true)
		if i % 20 == 0:
			c.draw_circle(here, 8.0, ink)
			c.draw_circle(here, 5.5, Color(0.72, 0.68, 0.60))
		prev = here
	for g: Vector3 in gates:
		c.draw_rect(Rect2(_px(g.x, g.z) - Vector2(7, 7), Vector2(14, 14)), ink, false, 3.0)
	for camp in Zones.CAMPS.values():
		var at := _px(camp["at"].x, camp["at"].y)
		for i in 3:
			var o := at + Vector2(-20 + i * 20, 8 if i != 1 else -12)
			c.draw_colored_polygon(PackedVector2Array([o + Vector2(-9, 7), o + Vector2(0, -9), o + Vector2(9, 7)]), Color(0.66, 0.20, 0.12))
			c.draw_polyline(PackedVector2Array([o + Vector2(-9, 7), o + Vector2(0, -9), o + Vector2(9, 7), o + Vector2(-9, 7)]), ink, 1.6, true)
	# a compass, and the frame
	var cc := Vector2(SHEET.x - 74, SHEET.y - 78)
	c.draw_arc(cc, 42.0, 0, TAU, 48, ink, 2.0, true)
	for i in 4:
		var d := Vector2.UP.rotated(i * PI / 2.0)
		var side := d.orthogonal() * 8.0
		c.draw_colored_polygon(PackedVector2Array([cc + d * 46.0, cc + side, cc - side]), Color(0.55, 0.12, 0.08) if i == 0 else ink)
	c.draw_string(UI.title_font(), cc + Vector2(-9, -50), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, ink)
	c.draw_rect(Rect2(Vector2(6, 6), Vector2(SHEET) - Vector2(12, 12)), ink, false, 3.0)
	c.draw_rect(Rect2(Vector2(13, 13), Vector2(SHEET) - Vector2(26, 26)), Color(ink, 0.6), false, 1.0)

func _by_camp(x: float, z: float, r: float) -> bool:
	for camp in Zones.CAMPS.values():
		if (camp["at"] as Vector2).distance_to(Vector2(x, z)) < r:
			return true
	return false

# ---------------------------------------------------------------- the minimap

func _build_mini() -> void:
	_mini = Control.new()
	_mini.theme = UI.theme()
	_mini.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_mini)
	_mini.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mini.offset_left = -MINI - 26.0
	_mini.offset_right = -26.0
	_mini.offset_top = 22.0
	_mini.offset_bottom = 22.0 + MINI
	_face = ColorRect.new()
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.size = Vector2(MINI, MINI)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D chart : filter_linear;
uniform vec2 centre = vec2(0.5);
uniform vec2 reach = vec2(0.1);
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	vec3 c = texture(chart, centre + p * reach).rgb;
	c *= 1.0 - 0.35 * smoothstep(0.55, 0.9, d);
	float lit = clamp(0.75 - (p.x + p.y) * 0.3, 0.3, 1.2);
	if (d > 0.90) c = vec3(0.30, 0.28, 0.27) * lit;
	if (d > 0.90 && d < 0.925) c = vec3(0.90, 0.70, 0.30) * lit;
	if (d > 0.975) c = vec3(0.06, 0.04, 0.03);
	COLOR = vec4(c, 1.0 - smoothstep(0.985, 1.0, d));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("chart", _tex)
	m.set_shader_parameter("reach", Vector2(NEAR / SPAN.size.x, NEAR / SPAN.size.y))
	_face.material = m
	_mini.add_child(_face)
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.size = Vector2(MINI, MINI)
	_marks.draw.connect(_draw_marks)
	_mini.add_child(_marks)
	_where = UI.label(_mini, "", 18, UI.GOLD, true)
	_where.position = Vector2(-60, MINI + 2)
	_where.size = Vector2(MINI + 120, 26)
	_where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enter = UI.label(self, "", 34, Color(1.0, 0.90, 0.66), true)
	_enter.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_enter.offset_left = -500
	_enter.offset_right = 500
	_enter.offset_top = 146
	_enter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_enter.modulate.a = 0.0
	UI.shimmer(_enter)

func _arrow(c: Control, at: Vector2, yaw: float, size_: float) -> void:
	var f := Vector2(sin(yaw), cos(yaw))
	var s := f.orthogonal()
	var pts := PackedVector2Array([at + f * size_, at - f * size_ * 0.7 + s * size_ * 0.65, at - f * size_ * 0.3, at - f * size_ * 0.7 - s * size_ * 0.65])
	c.draw_colored_polygon(pts, Color(1.0, 0.93, 0.55))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.12, 0.06, 0.02), 2.0, true)

func _draw_marks() -> void:
	if player.body == null or not is_instance_valid(player.body):
		return
	var mid := Vector2(MINI, MINI) * 0.5
	var k := MINI * 0.5 / NEAR
	var me: Vector3 = player.body.global_position
	if player.room == null:
		for f in player.arena.foes:
			if is_instance_valid(f):
				var d := Vector2(f.global_position.x - me.x, f.global_position.z - me.z)
				if d.length() < NEAR * 0.86:
					_marks.draw_circle(mid + d * k, 4.5, Color(0.1, 0.02, 0.0))
					_marks.draw_circle(mid + d * k, 3.2, Color(0.95, 0.22, 0.14))
		var goal: Vector3 = player.arena.guide.aim
		if goal != Vector3.INF:
			var d := Vector2(goal.x - me.x, goal.z - me.z)
			var at := mid + d.limit_length(NEAR * 0.80) * k
			_diamond(_marks, at, 9.0)
	_arrow(_marks, mid, player.body.rotation.y, 11.0)

func _diamond(c: Control, at: Vector2, s: float) -> void:
	var pts := PackedVector2Array([at + Vector2(0, -s), at + Vector2(s * 0.7, 0), at + Vector2(0, s), at + Vector2(-s * 0.7, 0)])
	c.draw_colored_polygon(pts, Color(1.0, 0.82, 0.25))
	pts.append(pts[0])
	c.draw_polyline(pts, Color(0.15, 0.08, 0.0), 2.0, true)

# ---------------------------------------------------------------- where you are

func zone_at(p: Vector3) -> String:
	var below: Node = player.arena.below
	if below != null and below.active():
		return "The Scar"
	if player.room != null:
		return String(player.arena.services.TITLES.get(player.room.kind, "indoors")).capitalize()
	for camp in Zones.CAMPS.values():
		if (camp["at"] as Vector2).distance_to(Vector2(p.x, p.z)) < 60.0:
			return String(camp["name"])
	if town._scar_info.has("mouth") and Vector2(p.x - town._scar_info["mouth"].x, p.z - town._scar_info["mouth"].z).length() < 28.0:
		return "The Scar's Mouth"
	if Vector2(p.x - town._market_pos.x, p.z - town._market_pos.z).length() < 24.0:
		return "Market Square"
	if in_town(p):
		return "Bellmire"
	if town.river_dist(p.x, p.z) < 24.0:
		return "The Riverside"
	return "Bellmire Valley"

func _enter_zone(z: String) -> void:
	_where.text = z
	var first := zone == ""
	zone = z
	if first or UI.fx() == "off":
		return
	_enter.text = z
	if _enter_tw != null:
		_enter_tw.kill()
	_enter_tw = create_tween()
	_enter.modulate.a = 0.0
	_enter_tw.tween_property(_enter, "modulate:a", 1.0, 0.4)
	_enter_tw.tween_interval(1.8)
	_enter_tw.tween_property(_enter, "modulate:a", 0.0, 0.9)

# ---------------------------------------------------------------- the full map

func _build_full() -> void:
	var over := CanvasLayer.new()
	over.layer = 54
	over.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(over)
	_full = Control.new()
	_full.theme = UI.theme()
	over.add_child(_full)
	_full.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.012, 0.008, 0.66)
	_full.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var mid := CenterContainer.new()
	_full.add_child(mid)
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	mid.add_child(_panel)
	var v := VBoxContainer.new()
	_panel.add_child(v)
	var head := UI.label(v, "Bellmire and its valley", 34, UI.GOLD, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UI.shimmer(head)
	_chart = Control.new()
	_chart.custom_minimum_size = Vector2(1147, 860)
	v.add_child(_chart)
	_chart.draw.connect(_draw_full)
	var foot := UI.label(v, "M, Esc or B closes", 16, UI.MUTED)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_full.visible = false

func _name_on(at: Vector2, text: String, size_: int, col := Color(0.20, 0.11, 0.04)) -> void:
	var f := UI.title_font()
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x
	var p := at - Vector2(w * 0.5, 0)
	_chart.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, 7, Color(0.96, 0.90, 0.70, 0.95))
	_chart.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, col)

func _on(x: float, z: float) -> Vector2:
	return _px(x, z) / Vector2(SHEET) * _chart.size

func _draw_full() -> void:
	_chart.draw_texture_rect(_tex, Rect2(Vector2.ZERO, _chart.size), false)
	var wall := _wall_shape()
	_name_on(_on(0, -wall[1] - 16.0), "Bellmire", 36)
	_name_on(_on(town._market_pos.x, town._market_pos.z) + Vector2(0, -12), "Market Square", 18)
	for camp in Zones.CAMPS.values():
		_name_on(_on(camp["at"].x, camp["at"].y) + Vector2(0, 40), "%s  ·  level %d" % [camp["name"], camp["level"]], 20, Color(0.45, 0.10, 0.06))
	if town._scar_info.has("mouth"):
		_name_on(_on(town._scar_info["mouth"].x, town._scar_info["mouth"].z), "The Scar", 22, Color(0.30, 0.08, 0.35))
	var me: Vector3 = player.body.global_position
	if player.room != null:
		me = player._door_out
	var goal: Vector3 = player.arena.guide.aim
	if goal != Vector3.INF:
		_diamond(_chart, _on(goal.x, goal.z), 13.0)
	var below: Node = player.arena.below
	if below == null or not below.active():
		_arrow(_chart, _on(me.x, me.z), player.body.rotation.y, 15.0)
		_name_on(_on(me.x, me.z) + Vector2(0, -22), "You", 18)

func toggle() -> void:
	open = not open
	_full.visible = open
	get_tree().paused = open
	if open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_chart.queue_redraw()
		UI.open_anim(_panel)
	else:
		UI.sfx(self, "close")

func _input(ev: InputEvent) -> void:
	if not open:
		return
	var shut := false
	if ev is InputEventKey and ev.pressed and not ev.echo:
		shut = ev.physical_keycode in [KEY_ESCAPE, KEY_M]
	elif ev is InputEventJoypadButton and ev.pressed:
		shut = ev.button_index in [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_DPAD_LEFT]
	if shut:
		get_viewport().set_input_as_handled()
		toggle()

# ---------------------------------------------------------------- every so often

func _process(delta: float) -> void:
	if player.body == null or not is_instance_valid(player.body):
		return
	var below: Node = player.arena.below
	_mini.visible = (below == null or not below.active())
	if open:
		return
	var p: Vector3 = player.body.global_position
	if _mini.visible and player.room == null:
		(_face.material as ShaderMaterial).set_shader_parameter("centre",
			Vector2((p.x - SPAN.position.x) / SPAN.size.x, (p.z - SPAN.position.y) / SPAN.size.y))
	_t -= delta
	if _t <= 0.0:
		_t = 0.066
		_marks.queue_redraw()
	_zt -= delta
	if _zt <= 0.0:
		_zt = 0.5
		var z := zone_at(p)
		if z != zone:
			_enter_zone(z)
