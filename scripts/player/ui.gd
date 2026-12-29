extends RefCounted
## THE ONE PLACE THE LOOK LIVES. Dark medieval: leather panels in hammered iron with riveted corners and a gold
## line inside; Cinzel for titles, Alegreya Sans for reading. Every screen takes its colours, fonts, frames,
## buttons, sounds and tweens from here. All frames are drawn by this file; nothing is borrowed art.
## To restyle the game, change the constants below.

const Store := preload("res://scripts/player/store.gd")

const GOLD := Color(0.95, 0.76, 0.36)
const GOLD_DIM := Color(0.62, 0.47, 0.22)
const PARCH := Color(0.93, 0.87, 0.72)
const INK := Color(0.20, 0.13, 0.07)
const TEXT := Color(0.95, 0.90, 0.80)
const MUTED := Color(0.70, 0.64, 0.54)
const GOOD := Color(0.47, 0.90, 0.45)
const BAD := Color(1.0, 0.38, 0.30)
const HEALTH := Color(0.30, 0.74, 0.30)
const FOE := Color(0.82, 0.19, 0.14)
const XP := Color(0.62, 0.38, 0.88)
const LEATHER := Color(0.155, 0.105, 0.072)
const IRON := Color(0.27, 0.26, 0.26)
const CLASS_COL := {
	"knight": Color(0.55, 0.68, 0.85), "warden": Color(0.45, 0.70, 0.45), "paladin": Color(0.96, 0.62, 0.74),
	"barbarian": Color(0.85, 0.52, 0.28), "rogue": Color(0.95, 0.88, 0.40), "duelist": Color(0.90, 0.35, 0.35),
	"ranger": Color(0.60, 0.80, 0.35), "mage": Color(0.42, 0.75, 0.95), "sage": Color(0.55, 0.62, 0.95),
	"cleric": Color(0.95, 0.95, 0.90), "necromancer": Color(0.45, 0.85, 0.62), "druid": Color(0.98, 0.58, 0.15),
	"warlock": Color(0.68, 0.50, 0.92), "monk": Color(0.25, 0.90, 0.65), "bard": Color(0.92, 0.45, 0.80)}
## gear tier -> colour and how much it glows: grey, green, blue, purple, orange
const RARITY := [Color(0.66, 0.66, 0.66), Color(0.40, 0.85, 0.35), Color(0.30, 0.55, 1.0), Color(0.72, 0.38, 0.95), Color(1.0, 0.58, 0.12)]

static var _theme: Theme
static var _boxes: Dictionary = {}           # frames (StyleBoxTexture) and the crests
static var _title_font: Font
static var _body: Font
static var _bold: Font
static var _sounds: Dictionary = {}
static var _players: Array = []
static var _next := 0
static var _shimmer: ShaderMaterial

## "full", "reduced" or "off" (Settings)
static func fx() -> String:
	return String(Store.opt.get("ui_fx", "full"))

static func class_col(cls: String) -> Color:
	return CLASS_COL.get(cls, GOLD)

static func rarity(tier: int) -> int:
	return clampi(tier - 1, 0, 4) if tier > 0 else 0

# ---------------------------------------------------------------- fonts

static func title_font() -> Font:
	if _title_font == null:
		var f := FontVariation.new()
		f.base_font = load("res://assets/ui/fonts/Cinzel.ttf")
		f.variation_opentype = {"wght": 800}
		_title_font = f
	return _title_font

static func body_font() -> Font:
	if _body == null:
		_body = load("res://assets/ui/fonts/AlegreyaSans-Medium.ttf")
	return _body

static func bold_font() -> Font:
	if _bold == null:
		_bold = load("res://assets/ui/fonts/AlegreyaSans-ExtraBold.ttf")
	return _bold

# ---------------------------------------------------------------- the frames, drawn once

static func _noise(n: int, seed_: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array = []
	for i in n * n:
		out.append(rng.randf())
	return out

## value noise that wraps, so a tiled centre shows no seams
static func _soft(grid: Array, n: int, x: float, y: float) -> float:
	var x0 := int(floor(x)) % n
	var y0 := int(floor(y)) % n
	var x1 := (x0 + 1) % n
	var y1 := (y0 + 1) % n
	var fx_: float = x - floor(x)
	var fy: float = y - floor(y)
	return lerpf(lerpf(grid[y0 * n + x0], grid[y0 * n + x1], fx_), lerpf(grid[y1 * n + x0], grid[y1 * n + x1], fx_), fy)

## size, margin: the 9-slice. look: fill colour, border width of iron, gold line, rivets, grain strength, alpha
static func _paint(size: int, margin: int, fill: Color, iron: float, gold: Color, rivets: bool, grain: float, glow: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var inner := size - margin * 2
	var coarse := _noise(8, 11)
	var fine := _noise(32, 23)
	var radius := 7.0
	for y in size:
		for x in size:
			var px := x + 0.5
			var py := y + 0.5
			var edge: float = minf(minf(px, size - px), minf(py, size - py))
			# rounded corners
			var cx: float = minf(px, size - px)
			var cy: float = minf(py, size - py)
			var out_a := 1.0
			if cx < radius and cy < radius:
				out_a = clampf(radius - Vector2(radius - cx, radius - cy).length() + 0.5, 0.0, 1.0)
				edge = minf(edge, radius - Vector2(radius - cx, radius - cy).length())
			var u := fposmod(px - margin, inner)
			var v := fposmod(py - margin, inner)
			var g := (_soft(coarse, 8, u * 8.0 / inner, v * 8.0 / inner) - 0.5) * 1.3 + (_soft(fine, 32, u * 32.0 / inner, v * 32.0 / inner) - 0.5) * 0.7
			var c := fill.lightened(g * grain) if g > 0.0 else fill.darkened(-g * grain)
			c.a = fill.a
			# light gathered inside the edge
			var near := clampf(1.0 - (edge - iron) / 14.0, 0.0, 1.0)
			c = c.lerp(Color(glow.r, glow.g, glow.b, c.a), near * near * glow.a)
			if edge < iron:
				# hammered iron: lit from the top left
				var lit := 1.0 if (py < size * 0.5 and py <= px and py <= size - px) or (px < py and px < size - py and px < size * 0.5) else 0.72
				var bevel := 1.0 - absf(edge - iron * 0.45) / (iron * 0.6)
				var hammer := _soft(fine, 32, px * 0.55, py * 0.55) * 0.22
				c = IRON * (0.55 + bevel * 0.55 + hammer) * lit
				c.a = 1.0
				if edge < 1.2:
					c = Color(0.03, 0.02, 0.02, 1.0)
			elif edge < iron + 1.6 and gold.a > 0.0:
				c = gold * (1.1 - 0.35 * (py / size))
				c.a = 1.0
			elif edge < iron + 3.2 and gold.a > 0.0:
				c = c.darkened(0.45)
			if rivets:
				var r := iron * 0.78
				var rc := Vector2(cx - iron * 0.9 - 1.0, cy - iron * 0.9 - 1.0)
				var d := rc.length()
				if d < r + 1.0:
					var shade := clampf(1.0 - Vector2(rc.x + r * 0.35, rc.y + r * 0.35).length() / (r * 1.6), 0.0, 1.0)
					var metal := gold.darkened(0.35).lerp(Color(1.0, 0.95, 0.75), shade * shade) if gold.a > 0.0 else IRON.lerp(Color.WHITE, shade * shade)
					metal.a = 1.0
					c = metal if d < r else Color(0.05, 0.04, 0.03, 1.0)
			c.a *= out_a
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func _stylebox(tex: Texture2D, margin: int, pad: float) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(margin)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	s.set_content_margin_all(pad)
	return s

## the named frames every screen uses
static func box(kind: String) -> StyleBoxTexture:
	if _boxes.has(kind):
		return _boxes[kind]
	var s: StyleBoxTexture
	var warm := Color(0.55, 0.34, 0.14, 0.55)
	match kind:
		"panel":
			s = _stylebox(_paint(256, 24, Color(LEATHER, 0.96), 8.0, GOLD_DIM, true, 0.11, warm), 24, 20.0)
		"frame":        # the small HUD frames
			s = _stylebox(_paint(160, 16, Color(LEATHER, 0.90), 5.0, GOLD_DIM, true, 0.13, warm), 16, 11.0)
		"parchment":
			s = _stylebox(_paint(256, 24, Color(PARCH, 0.97), 6.0, GOLD_DIM, true, 0.10, Color(0.55, 0.36, 0.16, 0.75)), 24, 18.0)
		"tip":
			s = _stylebox(_paint(160, 12, Color(0.08, 0.06, 0.05, 0.97), 3.0, GOLD_DIM, false, 0.08, warm), 12, 12.0)
		"slot":
			s = _stylebox(_paint(64, 12, Color(0.07, 0.05, 0.04, 0.95), 5.0, GOLD_DIM, false, 0.2, Color(0, 0, 0, 0.7)), 12, 4.0)
		"slot_lit":
			s = _stylebox(_paint(64, 12, Color(0.14, 0.09, 0.05, 0.95), 5.0, Color(1.0, 0.9, 0.55), false, 0.2, Color(1.0, 0.75, 0.3, 0.8)), 12, 4.0)
		"button":
			s = _stylebox(_paint(64, 14, Color(0.24, 0.15, 0.09, 0.98), 4.0, GOLD_DIM, false, 0.15, Color(0, 0, 0, 0.5)), 14, 9.0)
		"button_hover":
			s = _stylebox(_paint(64, 14, Color(0.38, 0.23, 0.11, 0.99), 4.0, Color(1.0, 0.86, 0.5), false, 0.15, Color(1.0, 0.66, 0.24, 0.55)), 14, 9.0)
		"button_down":
			s = _stylebox(_paint(64, 14, Color(0.14, 0.09, 0.06, 0.99), 4.0, GOLD, false, 0.15, Color(0, 0, 0, 0.8)), 14, 9.0)
		"bar":
			s = _stylebox(_paint(48, 8, Color(0.05, 0.04, 0.03, 0.96), 3.0, Color(GOLD_DIM, 1.0), false, 0.1, Color(0, 0, 0, 0.8)), 8, 3.0)
		_:
			s = box("frame")
	_boxes[kind] = s
	return s

## a plain glowing border in one colour (rarity, class, focus)
static func ring(col: Color, width := 2, glow := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.set_corner_radius_all(7)
	s.set_border_width_all(width)
	s.border_color = col
	if glow > 0:
		s.shadow_color = Color(col, 0.55)
		s.shadow_size = glow
	s.set_expand_margin_all(1.0)
	return s

# ---------------------------------------------------------------- the theme

static func _dot(size: int, fill: Color, rim: Color) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var r := size * 0.5
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - r, y + 0.5 - r).length()
			var c := fill.lightened(clampf(1.0 - Vector2(x - r * 0.6, y - r * 0.6).length() / r, 0.0, 1.0) * 0.5)
			if d > r - 3.0:
				c = rim
			c.a = clampf(r - d, 0.0, 1.0)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 19
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color(0.04, 0.02, 0.01, 0.95))
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0.55))
	t.set_constant("outline_size", "Label", 5)
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 2)
	t.set_stylebox("panel", "PanelContainer", box("panel"))
	t.set_stylebox("panel", "Panel", box("panel"))
	t.set_stylebox("panel", "TooltipPanel", box("tip"))
	for cls in ["Button", "CheckButton", "OptionButton"]:
		t.set_stylebox("normal", cls, box("button"))
		t.set_stylebox("hover", cls, box("button_hover"))
		t.set_stylebox("pressed", cls, box("button_down"))
		t.set_stylebox("disabled", cls, box("button"))
		t.set_stylebox("hover_pressed", cls, box("button_hover"))
		t.set_stylebox("focus", cls, ring(Color(1.0, 0.85, 0.4), 3, 10))
		t.set_font("font", cls, bold_font())
		t.set_color("font_color", cls, TEXT)
		t.set_color("font_hover_color", cls, Color(1.0, 0.95, 0.75))
		t.set_color("font_focus_color", cls, Color(1.0, 0.95, 0.75))
		t.set_color("font_pressed_color", cls, GOLD)
		t.set_color("font_hover_pressed_color", cls, Color(1.0, 0.95, 0.75))
		t.set_color("font_disabled_color", cls, Color(0.5, 0.45, 0.38))
		t.set_color("font_outline_color", cls, Color(0.05, 0.02, 0.0, 0.9))
		t.set_constant("outline_size", cls, 4)
	var on := _dot(22, Color(0.98, 0.72, 0.22), Color(0.25, 0.14, 0.05))
	var off := _dot(22, Color(0.22, 0.18, 0.15), Color(0.55, 0.45, 0.30))
	for k in ["checked", "checked_disabled"]:
		t.set_icon(k, "CheckButton", on)
	for k in ["unchecked", "unchecked_disabled"]:
		t.set_icon(k, "CheckButton", off)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.035, 0.025)
	track.set_corner_radius_all(5)
	track.set_border_width_all(1)
	track.border_color = GOLD_DIM
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var filled := track.duplicate() as StyleBoxFlat
	filled.bg_color = Color(0.75, 0.48, 0.14)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_icon("grabber", "HSlider", _dot(20, Color(0.85, 0.62, 0.22), Color(0.2, 0.12, 0.05)))
	t.set_icon("grabber_highlight", "HSlider", _dot(24, Color(1.0, 0.82, 0.38), Color(0.3, 0.18, 0.06)))
	var grip := StyleBoxFlat.new()
	grip.bg_color = GOLD_DIM
	grip.set_corner_radius_all(4)
	var lane := StyleBoxFlat.new()
	lane.bg_color = Color(0, 0, 0, 0.4)
	lane.content_margin_left = 4
	lane.content_margin_right = 4
	t.set_stylebox("scroll", "VScrollBar", lane)
	t.set_stylebox("grabber", "VScrollBar", grip)
	t.set_stylebox("grabber_highlight", "VScrollBar", grip)
	t.set_stylebox("grabber_pressed", "VScrollBar", grip)
	t.set_stylebox("normal", "LineEdit", box("slot"))
	t.set_stylebox("focus", "LineEdit", ring(GOLD, 2, 6))
	t.set_color("font_color", "LineEdit", TEXT)
	_theme = t
	return t

# ---------------------------------------------------------------- pieces

static func label(parent: Node, text := "", size := 19, col := TEXT, title := false) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.theme = theme()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if title:
		l.add_theme_font_override("font", title_font())
		l.add_theme_constant_override("outline_size", maxi(5, size / 6))
	if parent != null:
		parent.add_child(l)
	return l

## dark writing on parchment
static func ink(parent: Node, text := "", size := 19, col := INK, title := false) -> Label:
	var l := label(parent, text, size, col, title)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color(1.0, 0.96, 0.85, 0.35))
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

static func button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.theme = theme()
	b.text = text
	lively(b)
	if on_press.is_valid():
		b.pressed.connect(on_press)
	if parent != null:
		parent.add_child(b)
	return b

## the hover swell, the press dip and the sounds, for any button
static func lively(b: BaseButton) -> void:
	var swell := func(to: float, snd: String) -> void:
		if snd != "":
			sfx(b, snd)
		if fx() == "off" or not b.is_inside_tree():
			return
		b.pivot_offset = b.size * 0.5
		var tw := b.create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(b, "scale", Vector2.ONE * to, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	b.mouse_entered.connect(swell.bind(1.025, "hover"))
	b.focus_entered.connect(swell.bind(1.025, "hover"))
	b.mouse_exited.connect(swell.bind(1.0, ""))
	b.focus_exited.connect(swell.bind(1.0, ""))
	b.button_down.connect(swell.bind(0.96, "click"))
	b.button_up.connect(swell.bind(1.0, ""))

## ease a panel in: a little scale and a fade
static func open_anim(c: Control) -> void:
	sfx(c, "open")
	if fx() == "off" or not c.is_inside_tree():
		c.modulate.a = 1.0
		c.scale = Vector2.ONE
		return
	c.modulate.a = 0.0
	c.scale = Vector2.ONE * (0.93 if fx() == "full" else 1.0)
	(func() -> void:
		if not is_instance_valid(c):
			return
		c.pivot_offset = c.size * 0.5
		var tw := c.create_tween().set_parallel(true)
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(c, "modulate:a", 1.0, 0.16)
		tw.tween_property(c, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)).call_deferred()

## a slow band of light across gold lettering
static func shimmer(c: CanvasItem) -> void:
	if fx() != "full":
		return
	if _shimmer == null:
		var sh := Shader.new()
		sh.code = """shader_type canvas_item;
void fragment() {
	float band = fract((SCREEN_UV.x * 1.6 + SCREEN_UV.y * 0.6) - TIME * 0.22);
	float lit = smoothstep(0.90, 0.96, band) * (1.0 - smoothstep(0.96, 1.0, band));
	float bright = step(0.35, max(COLOR.r, COLOR.g));
	COLOR.rgb += vec3(0.45, 0.40, 0.25) * lit * bright;
}"""
		_shimmer = ShaderMaterial.new()
		_shimmer.shader = sh
	c.material = _shimmer

## a soft torch-light that breathes behind a panel; add as its first child
static func torchlight(strength := 0.10) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
render_mode blend_add;
uniform float strength = 0.1;
void fragment() {
	float f = 0.85 + 0.09 * sin(TIME * 7.3) + 0.06 * sin(TIME * 17.1 + 2.0);
	float d = distance(UV, vec2(0.5, 0.0));
	COLOR = vec4(1.0, 0.55, 0.18, strength * f * (1.0 - smoothstep(0.0, 0.85, d)));
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("strength", strength if fx() == "full" else 0.0)
	r.material = m
	return r

## the mark over a field lord (skull) or a tougher camp creature (diamond), for the 3D world
static func crest(skull: bool) -> ImageTexture:
	var key := "skull" if skull else "elite"
	if _boxes.has(key):
		return _boxes[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var p := Vector2(x + 0.5, y + 0.5)
			var d: float
			if skull:
				d = minf(p.distance_to(Vector2(32, 27)) - 21.0, maxf(absf(p.x - 32.0) - 12.0, absf(p.y - 47.0) - 10.0))
			else:
				d = (absf(p.x - 32.0) + absf(p.y - 32.0) - 24.0) * 0.7
			var c := Color(0, 0, 0, 0)
			if d < -2.5:
				c = Color(1.0, 0.80, 0.32) if skull else Color(0.82, 0.86, 0.92)
				c = c.darkened(clampf((p.y - 20.0) / 90.0, 0.0, 0.45))
				if skull and (p.distance_to(Vector2(23, 29)) < 6.5 or p.distance_to(Vector2(41, 29)) < 6.5 or (p.y > 46.0 and absf(fmod(p.x, 7.0) - 3.5) < 1.0)):
					c = Color(0.12, 0.03, 0.02)
			elif d < 1.0:
				c = Color(0.08, 0.04, 0.02)
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_boxes[key] = tex
	return tex

# ---------------------------------------------------------------- sounds, made here

static func _tone(seconds: float, parts: Array, noise := 0.0, decay := 5.0) -> AudioStreamWAV:
	var rate := 22050
	var n := int(seconds * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var low := 0.0
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for p: Array in parts:       # [hz, volume, delay, slide]
			var tt := t - float(p[2])
			if tt >= 0.0:
				v += sin(TAU * (float(p[0]) + float(p[3]) * tt) * tt) * float(p[1]) * exp(-tt * decay) * minf(1.0, tt * 400.0)
		low = lerpf(low, rng.randf_range(-1.0, 1.0), 0.35)
		v += low * noise * exp(-t * decay * 2.0)
		data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

static func _sound(name: String) -> AudioStreamWAV:
	if not _sounds.has(name):
		match name:
			"hover":
				_sounds[name] = _tone(0.06, [[1250.0, 0.10, 0.0, 0.0]], 0.02, 60.0)
			"click":
				_sounds[name] = _tone(0.09, [[520.0, 0.30, 0.0, -1800.0], [180.0, 0.25, 0.0, 0.0]], 0.35, 45.0)
			"open":
				_sounds[name] = _tone(0.28, [[220.0, 0.16, 0.0, 420.0], [440.0, 0.08, 0.03, 500.0]], 0.22, 11.0)
			"close":
				_sounds[name] = _tone(0.22, [[420.0, 0.14, 0.0, -760.0]], 0.2, 14.0)
			"coin":
				_sounds[name] = _tone(0.45, [[1975.0, 0.20, 0.0, 0.0], [2637.0, 0.20, 0.07, 0.0], [3951.0, 0.06, 0.07, 0.0]], 0.0, 9.0)
			"equip":
				_sounds[name] = _tone(0.35, [[310.0, 0.22, 0.0, 0.0], [930.0, 0.16, 0.02, 0.0], [1553.0, 0.09, 0.02, 0.0]], 0.5, 12.0)
			"error":
				_sounds[name] = _tone(0.22, [[150.0, 0.30, 0.0, 0.0], [141.0, 0.30, 0.09, 0.0]], 0.05, 12.0)
			"quest":
				_sounds[name] = _tone(0.9, [[523.0, 0.18, 0.0, 0.0], [659.0, 0.18, 0.12, 0.0], [784.0, 0.18, 0.24, 0.0], [1047.0, 0.2, 0.36, 0.0]], 0.0, 4.0)
			_:
				_sounds[name] = _tone(0.05, [[800.0, 0.1, 0.0, 0.0]])
	return _sounds[name]

static func sfx(from: Node, name: String, db := -8.0) -> void:
	if from == null or not from.is_inside_tree():
		return
	_players = _players.filter(func(p): return is_instance_valid(p))
	if _players.size() < 6:
		var p := AudioStreamPlayer.new()
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		p.bus = "Sfx" if AudioServer.get_bus_index("Sfx") >= 0 else "Master"
		from.get_tree().root.add_child.call_deferred(p)
		_players.append(p)
	_next = (_next + 1) % _players.size()
	var pl: AudioStreamPlayer = _players[_next]
	pl.stream = _sound(name)
	pl.volume_db = db
	if pl.is_inside_tree():
		pl.play()
	else:
		pl.play.call_deferred()

# ---------------------------------------------------------------- size on screen

## the interface is drawn for 1080 lines and scaled to the window, so it reads the same at 720p and 1440p
static func fit(window: Window) -> void:
	window.content_scale_factor = clampf(minf(window.size.y / 1080.0, window.size.x / 1920.0), 0.67, 2.0)
