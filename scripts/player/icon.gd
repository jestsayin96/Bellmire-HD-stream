extends Control
## Icons drawn in code: a school-coloured field and a simple glyph. One per ability, plus items. All original.

const SCHOOL := {
	"steel": [Color(0.36, 0.38, 0.44), Color(0.08, 0.09, 0.12)],
	"fire": [Color(0.86, 0.36, 0.08), Color(0.22, 0.03, 0.01)],
	"frost": [Color(0.24, 0.60, 0.86), Color(0.02, 0.09, 0.24)],
	"holy": [Color(0.95, 0.76, 0.30), Color(0.30, 0.18, 0.02)],
	"shadow": [Color(0.46, 0.24, 0.66), Color(0.07, 0.02, 0.13)],
	"nature": [Color(0.30, 0.60, 0.22), Color(0.03, 0.13, 0.03)],
	"arcane": [Color(0.78, 0.30, 0.74), Color(0.14, 0.02, 0.22)],
	"blood": [Color(0.72, 0.12, 0.12), Color(0.16, 0.00, 0.01)]}

## id -> [school, glyph]
const MAP := {
	"shield_slam": ["steel", "shield"], "rallying_cry": ["holy", "horn"], "heroic_charge": ["steel", "boot"], "shield_sweep": ["steel", "sweep"],
	"thorn_snare": ["nature", "thorns"], "stand_fast": ["steel", "tower"], "oaken_charge": ["nature", "boot"], "earthshaker": ["nature", "quake"],
	"consecration": ["holy", "ring"], "holy_shield": ["holy", "shield"], "judgement": ["holy", "hammer"], "lay_on_hands": ["holy", "hand"],
	"cleaving_leap": ["blood", "axe"], "blood_howl": ["blood", "horn"], "reckless_swing": ["fire", "axe"], "war_stomp": ["steel", "stomp"],
	"envenom": ["nature", "drop"], "cheap_shot": ["steel", "fist"], "shadowstep": ["shadow", "boot"], "fan_of_knives": ["steel", "fan"],
	"lunge": ["steel", "sword"], "flourish": ["arcane", "swirl"], "riposte_step": ["steel", "back"], "blade_dance": ["blood", "crossed"],
	"crippling_arrow": ["nature", "arrow"], "arrow_rain": ["steel", "rain"], "disengage": ["nature", "back"], "piercing_shot": ["fire", "arrow"],
	"frost_nova": ["frost", "snow"], "arcane_missiles": ["arcane", "bolts"], "blink": ["arcane", "back"], "fireball": ["fire", "flame"],
	"mind_spike": ["arcane", "eye"], "mending_circle": ["holy", "cross"], "still_mind": ["frost", "lotus"], "thought_lance": ["frost", "lance"],
	"radiance": ["holy", "sun"], "holy_ward": ["frost", "shield"], "holy_smite": ["holy", "bolt"], "prayer_of_healing": ["holy", "halo"],
	"bone_rot": ["nature", "skull"], "grave_chill": ["frost", "skull"], "soul_siphon": ["shadow", "swirl"], "grave_step": ["shadow", "back"],
	"entangle": ["nature", "vine"], "regrowth": ["nature", "leaf"], "thornlash": ["nature", "whip"], "wildstride": ["nature", "paw"],
	"corruption": ["shadow", "orb"], "shadow_burst": ["shadow", "burst"], "drain_life": ["blood", "swirl"], "hellstep": ["fire", "back"],
	"palm_strike": ["holy", "palm"], "inner_calm": ["frost", "lotus"], "flying_kick": ["fire", "kick"], "sweeping_kick": ["steel", "kick"],
	"discord": ["shadow", "note"], "battle_song": ["fire", "note"], "sharp_note": ["arcane", "note"], "soothing_verse": ["nature", "note"],
	"second_wind": ["holy", "wind"], "sprint": ["frost", "boot"], "potion": ["blood", "flask"],
	"weapon": ["steel", "sword"], "armour": ["steel", "chest"], "gold": ["holy", "coin"], "oil": ["fire", "flask"],
	"goods": ["nature", "sack"], "room": ["holy", "bed"], "job": ["holy", "scroll"], "unknown": ["steel", "eye"],
	"slot_ring": ["holy", "band"], "slot_amulet": ["arcane", "amulet"], "slot_cloak": ["shadow", "cloak"],
	"slot_boots": ["nature", "boot"], "slot_gloves": ["steel", "palm"], "slot_hat": ["blood", "hat"],
	"slot_banner": ["blood", "flag"], "slot_pet": ["nature", "paw"], "slot_title": ["holy", "scroll"], "slot_dye": ["arcane", "drop"],
	"class_knight": ["steel", "shield"], "class_warden": ["nature", "tower"], "class_paladin": ["holy", "hammer"],
	"class_barbarian": ["blood", "axe"], "class_rogue": ["shadow", "drop"], "class_duelist": ["steel", "crossed"],
	"class_ranger": ["nature", "arrow"], "class_mage": ["frost", "flame"], "class_sage": ["arcane", "eye"],
	"class_cleric": ["holy", "sun"], "class_necromancer": ["shadow", "skull"], "class_druid": ["nature", "leaf"],
	"class_warlock": ["shadow", "orb"], "class_monk": ["holy", "palm"], "class_bard": ["arcane", "note"]}

var id := "unknown"
var dim := false

func _init(id_ := "unknown", size_ := 64.0) -> void:
	id = id_
	custom_minimum_size = Vector2(size_, size_)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_id(id_: String) -> void:
	if id_ != id:
		id = id_
		queue_redraw()

static func school_of(id_: String) -> String:
	return String((MAP.get(id_, MAP["unknown"]) as Array)[0])

var _s := 32.0
var _c := Vector2.ZERO
var _ink := Color(1.0, 0.96, 0.86)

func _p(x: float, y: float) -> Vector2:
	return _c + Vector2(x, y) * _s

func _pts(a: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, a.size(), 2):
		out.append(_p(a[i], a[i + 1]))
	return out

func _poly(a: Array, col := Color(0, 0, 0, 0)) -> void:
	var c := _ink if col.a == 0.0 else col
	var pts := _pts(a)
	draw_colored_polygon(pts, c)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.08, 0.04, 0.02, 0.9), maxf(1.0, _s * 0.07), true)

func _line(a: Array, w := 0.14, col := Color(0, 0, 0, 0)) -> void:
	var c := _ink if col.a == 0.0 else col
	var pts := _pts(a)
	draw_polyline(pts, Color(0.08, 0.04, 0.02, 0.85), _s * (w + 0.09), true)
	draw_polyline(pts, c, _s * w, true)

func _disc(x: float, y: float, r: float, col := Color(0, 0, 0, 0)) -> void:
	draw_circle(_p(x, y), _s * (r + 0.05), Color(0.08, 0.04, 0.02, 0.9))
	draw_circle(_p(x, y), _s * r, _ink if col.a == 0.0 else col)

func _arc(x: float, y: float, r: float, from: float, to: float, w := 0.13) -> void:
	draw_arc(_p(x, y), _s * r, from, to, 24, Color(0.08, 0.04, 0.02, 0.85), _s * (w + 0.09), true)
	draw_arc(_p(x, y), _s * r, from, to, 24, _ink, _s * w, true)

func _star(n: int, r0: float, r1: float, turn := 0.0, col := Color(0, 0, 0, 0)) -> void:
	var a: Array = []
	for i in n * 2:
		var ang := turn + PI * i / n
		var r := r0 if i % 2 == 0 else r1
		a.append(sin(ang) * r)
		a.append(-cos(ang) * r)
	_poly(a, col)

func _draw() -> void:
	var m: Array = MAP.get(id, MAP["unknown"])
	var sc: Array = SCHOOL[m[0]]
	var w := size.x
	var h := size.y
	# the field: lit from the middle, darker at the rim
	draw_rect(Rect2(Vector2.ZERO, size), sc[1])
	_c = size * 0.5
	var half := minf(w, h) * 0.5
	for i in 6:
		var k := float(i) / 6.0
		draw_circle(_c + Vector2(0, -half * 0.12 * k), half * (1.18 - k * 0.95), (sc[1] as Color).lerp(sc[0], k + 0.17))
	_s = half * 0.82
	var shade: Color = (sc[0] as Color).lightened(0.55)
	_glyph(String(m[1]), shade)
	draw_rect(Rect2(Vector2.ZERO, Vector2(w, h * 0.38)), Color(1, 1, 1, 0.07))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.55), false, 2.0)
	if dim:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.03, 0.65))

func _glyph(g: String, shade: Color) -> void:
	match g:
		"shield":
			_poly([-0.7, -0.7, 0.7, -0.7, 0.66, 0.1, 0.0, 0.85, -0.66, 0.1])
			_poly([-0.1, -0.55, 0.1, -0.55, 0.1, 0.55, -0.1, 0.55], shade)
			_poly([-0.5, -0.25, 0.5, -0.25, 0.5, -0.05, -0.5, -0.05], shade)
		"tower":
			_poly([-0.6, -0.75, -0.3, -0.75, -0.3, -0.5, -0.1, -0.5, -0.1, -0.75, 0.1, -0.75, 0.1, -0.5, 0.3, -0.5, 0.3, -0.75, 0.6, -0.75, 0.5, 0.75, -0.5, 0.75])
			_poly([-0.18, 0.75, -0.18, 0.2, 0.0, 0.02, 0.18, 0.2, 0.18, 0.75], shade)
		"horn":
			_poly([-0.75, 0.15, 0.25, -0.35, 0.75, -0.7, 0.8, 0.55, 0.25, 0.3, -0.7, 0.4])
			_arc(0.55, -0.05, 0.5, -0.7, 0.7, 0.08)
		"boot":
			_poly([-0.25, -0.75, 0.3, -0.75, 0.28, 0.15, 0.75, 0.35, 0.78, 0.7, -0.35, 0.7, -0.3, 0.1])
			_line([-0.85, -0.3, -0.45, -0.3], 0.1)
			_line([-0.9, 0.05, -0.5, 0.05], 0.1)
			_line([-0.8, 0.4, -0.55, 0.4], 0.1)
		"sweep":
			_arc(0.0, 0.25, 0.75, PI * 1.1, PI * 1.9, 0.2)
			_arc(0.0, 0.4, 0.45, PI * 1.15, PI * 1.85, 0.1)
			_poly([0.55, -0.2, 0.9, 0.2, 0.45, 0.2])
		"thorns":
			_line([-0.75, 0.7, -0.2, 0.2, 0.1, -0.3, 0.7, -0.7], 0.16)
			for t in [[-0.5, 0.48, -0.75, 0.2], [-0.1, 0.05, 0.3, 0.2], [0.15, -0.36, -0.2, -0.55], [0.45, -0.55, 0.7, -0.3]]:
				_line(t, 0.09)
		"quake":
			_line([-0.8, 0.35, -0.35, 0.35, -0.15, -0.05, 0.1, 0.55, 0.3, 0.35, 0.8, 0.35], 0.15)
			_poly([-0.5, -0.1, -0.3, -0.6, -0.1, -0.15], shade)
			_poly([0.15, -0.15, 0.45, -0.75, 0.62, -0.2])
		"ring":
			_arc(0.0, 0.15, 0.7, 0.0, TAU, 0.11)
			_star(4, 0.55, 0.16, 0.0)
		"hammer":
			_line([-0.55, 0.7, 0.2, -0.15], 0.2, shade)
			_poly([-0.15, -0.55, 0.3, -0.85, 0.8, -0.2, 0.35, 0.1])
		"hand", "palm":
			_poly([-0.4, 0.8, -0.45, 0.1, -0.35, -0.45, -0.22, -0.45, -0.18, 0.0, -0.12, -0.72, 0.04, -0.72, 0.07, -0.02, 0.15, -0.66, 0.3, -0.64, 0.3, 0.02, 0.42, -0.42, 0.56, -0.38, 0.5, 0.35, 0.3, 0.8])
			if g == "palm":
				_arc(0.0, 0.0, 0.95, -0.7, 0.7, 0.07)
		"axe":
			_line([-0.6, 0.75, 0.4, -0.45], 0.18, shade)
			_poly([0.0, -0.55, 0.35, -0.85, 0.8, -0.5, 0.85, 0.05, 0.55, 0.15, 0.38, -0.3])
		"stomp":
			_poly([-0.3, -0.75, 0.25, -0.75, 0.25, 0.0, 0.6, 0.2, 0.6, 0.4, -0.35, 0.4])
			_line([-0.85, 0.65, -0.4, 0.55], 0.1)
			_line([0.85, 0.65, 0.4, 0.55], 0.1)
			_line([0.0, 0.6, 0.0, 0.85], 0.1)
		"drop":
			_poly([0.0, -0.85, 0.45, -0.1, 0.52, 0.25, 0.4, 0.58, 0.0, 0.78, -0.4, 0.58, -0.52, 0.25, -0.45, -0.1])
			_disc(-0.18, 0.25, 0.14, shade)
		"fist":
			_poly([-0.55, -0.35, -0.3, -0.6, 0.5, -0.6, 0.65, -0.35, 0.65, 0.3, 0.3, 0.6, 0.3, 0.8, -0.3, 0.8, -0.3, 0.5, -0.55, 0.2])
			_line([-0.2, -0.55, -0.2, -0.1], 0.07, shade)
			_line([0.08, -0.55, 0.08, -0.1], 0.07, shade)
			_line([0.36, -0.55, 0.36, -0.1], 0.07, shade)
		"fan":
			for a in [-0.75, 0.0, 0.75]:
				var d := Vector2(sin(a), -cos(a))
				var n := Vector2(-d.y, d.x) * 0.13
				var b := Vector2(0, 0.6)
				_poly([b.x + n.x, b.y + n.y, b.x + d.x * 1.35, b.y + d.y * 1.35, b.x - n.x, b.y - n.y])
			_disc(0.0, 0.62, 0.18, shade)
		"sword":
			_poly([0.55, -0.85, 0.82, -0.82, 0.85, -0.55, -0.1, 0.38, -0.38, 0.1])
			_line([-0.6, -0.02, 0.02, 0.6], 0.14, shade)
			_line([-0.35, 0.35, -0.7, 0.7], 0.16, shade)
		"crossed":
			_line([-0.7, -0.7, 0.7, 0.7], 0.17)
			_line([0.7, -0.7, -0.7, 0.7], 0.17)
			_line([0.3, 0.72, 0.72, 0.3], 0.12, shade)
			_line([-0.3, 0.72, -0.72, 0.3], 0.12, shade)
		"swirl":
			_arc(0.0, 0.0, 0.72, -0.4, PI * 1.25, 0.15)
			_arc(0.0, 0.0, 0.42, PI * 0.7, PI * 2.2, 0.13)
			_disc(0.0, 0.0, 0.13)
		"back":
			_poly([-0.85, 0.0, -0.25, -0.55, -0.25, -0.22, 0.25, -0.22, 0.25, 0.22, -0.25, 0.22, -0.25, 0.55])
			_line([0.45, -0.3, 0.8, -0.3], 0.1, shade)
			_line([0.4, 0.0, 0.88, 0.0], 0.1, shade)
			_line([0.45, 0.3, 0.8, 0.3], 0.1, shade)
		"arrow":
			_line([-0.75, 0.75, 0.4, -0.4], 0.12, shade)
			_poly([0.8, -0.8, 0.62, -0.18, 0.18, -0.62])
			_line([-0.75, 0.75, -0.75, 0.38], 0.09)
			_line([-0.75, 0.75, -0.38, 0.75], 0.09)
		"rain":
			for x in [-0.5, 0.05, 0.6]:
				_line([x + 0.15, -0.75, x - 0.1, 0.3], 0.09, shade)
				_poly([x - 0.18, 0.75, x - 0.28, 0.25, x + 0.08, 0.3])
		"snow":
			for i in 3:
				var a := PI * i / 3.0
				var d := Vector2(sin(a), -cos(a))
				_line([-d.x * 0.82, -d.y * 0.82, d.x * 0.82, d.y * 0.82], 0.11)
				for sgn in [-1.0, 1.0]:
					var at: Vector2 = d * 0.52 * sgn
					_line([at.x - d.y * 0.22 + d.x * 0.18 * sgn, at.y + d.x * 0.22 + d.y * 0.18 * sgn, at.x, at.y,
						at.x + d.y * 0.22 + d.x * 0.18 * sgn, at.y - d.x * 0.22 + d.y * 0.18 * sgn], 0.08)
		"bolts":
			for o in [[-0.45, 0.35], [0.05, -0.05], [0.5, 0.4]]:
				_line([o[0] - 0.35, o[1] - 0.6, o[0], o[1]], 0.09, shade)
				_disc(o[0], o[1], 0.2)
		"flame":
			_poly([0.05, -0.9, 0.3, -0.35, 0.55, -0.45, 0.65, 0.25, 0.4, 0.68, 0.0, 0.82, -0.45, 0.65, -0.62, 0.2, -0.45, -0.3, -0.25, 0.0, -0.2, -0.45])
			_poly([0.02, -0.15, 0.3, 0.3, 0.18, 0.6, -0.12, 0.62, -0.28, 0.32], Color(1.0, 0.82, 0.2))
		"eye":
			_poly([-0.88, 0.0, -0.45, -0.45, 0.0, -0.58, 0.45, -0.45, 0.88, 0.0, 0.45, 0.45, 0.0, 0.58, -0.45, 0.45])
			_disc(0.0, 0.0, 0.3, Color(0.2, 0.05, 0.3))
			_disc(-0.09, -0.09, 0.09)
		"cross":
			_poly([-0.24, -0.75, 0.24, -0.75, 0.24, -0.24, 0.75, -0.24, 0.75, 0.24, 0.24, 0.24, 0.24, 0.75, -0.24, 0.75, -0.24, 0.24, -0.75, 0.24, -0.75, -0.24, -0.24, -0.24])
		"lotus":
			_poly([0.0, -0.72, 0.25, -0.2, 0.0, 0.45, -0.25, -0.2])
			_poly([-0.75, -0.3, -0.3, -0.1, -0.02, 0.48, -0.55, 0.3], shade)
			_poly([0.75, -0.3, 0.3, -0.1, 0.02, 0.48, 0.55, 0.3], shade)
			_line([-0.65, 0.65, 0.65, 0.65], 0.1)
		"lance":
			_poly([0.85, -0.85, 0.35, 0.05, -0.05, -0.35])
			_line([-0.8, 0.8, 0.2, -0.2], 0.15, shade)
			_arc(0.45, -0.45, 0.55, -0.4, 1.2, 0.06)
		"sun":
			_star(8, 0.92, 0.45, 0.0)
			_disc(0.0, 0.0, 0.33, Color(1.0, 0.86, 0.35))
		"bolt":
			_poly([0.2, -0.9, -0.45, 0.1, -0.02, 0.1, -0.22, 0.9, 0.5, -0.2, 0.06, -0.2, 0.45, -0.9])
		"halo":
			_arc(0.0, -0.45, 0.45, 0.0, TAU, 0.11)
			_poly([-0.14, 0.05, 0.14, 0.05, 0.14, 0.32, 0.45, 0.32, 0.45, 0.56, 0.14, 0.56, 0.14, 0.85, -0.14, 0.85, -0.14, 0.56, -0.45, 0.56, -0.45, 0.32, -0.14, 0.32])
		"skull":
			_poly([-0.62, -0.25, -0.45, -0.66, 0.0, -0.82, 0.45, -0.66, 0.62, -0.25, 0.55, 0.2, 0.3, 0.3, 0.3, 0.62, -0.3, 0.62, -0.3, 0.3, -0.55, 0.2])
			_disc(-0.25, -0.12, 0.16, Color(0.1, 0.05, 0.1))
			_disc(0.25, -0.12, 0.16, Color(0.1, 0.05, 0.1))
			_line([-0.1, 0.42, -0.1, 0.62], 0.05, Color(0.1, 0.05, 0.1))
			_line([0.1, 0.42, 0.1, 0.62], 0.05, Color(0.1, 0.05, 0.1))
		"vine":
			_arc(-0.25, 0.3, 0.5, PI * 0.5, PI * 1.85, 0.13)
			_arc(0.25, -0.3, 0.5, -PI * 0.5, PI * 0.85, 0.13)
			_poly([-0.55, -0.55, -0.15, -0.7, -0.1, -0.3], shade)
			_poly([0.55, 0.55, 0.15, 0.7, 0.1, 0.3], shade)
		"leaf":
			_poly([0.75, -0.75, 0.62, 0.15, 0.2, 0.6, -0.4, 0.62, -0.55, 0.1, -0.2, -0.45])
			_line([-0.8, 0.82, 0.55, -0.55], 0.09, Color(0.1, 0.3, 0.08))
		"whip":
			_line([-0.8, 0.75, -0.45, 0.45], 0.2, shade)
			_line([-0.45, 0.45, 0.0, 0.4, 0.3, 0.05, -0.1, -0.35, 0.15, -0.7, 0.75, -0.65], 0.11)
		"paw":
			_poly([-0.45, 0.35, -0.2, 0.0, 0.2, 0.0, 0.45, 0.35, 0.35, 0.68, 0.0, 0.55, -0.35, 0.68])
			_disc(-0.56, -0.12, 0.19)
			_disc(-0.2, -0.48, 0.2)
			_disc(0.22, -0.48, 0.2)
			_disc(0.58, -0.12, 0.19)
		"orb":
			_disc(0.0, 0.0, 0.56, Color(0.55, 0.9, 0.35))
			_disc(0.0, 0.0, 0.3, Color(0.2, 0.05, 0.25))
			for a in [0.6, 2.7, 4.6]:
				_line([sin(a) * 0.55, -cos(a) * 0.55, sin(a) * 0.9, -cos(a) * 0.9], 0.09)
		"burst":
			_star(7, 0.95, 0.3, 0.2)
			_disc(0.0, 0.0, 0.2, Color(0.25, 0.05, 0.35))
		"kick":
			_line([-0.5, -0.75, -0.2, -0.1, 0.4, 0.15], 0.3)
			_poly([0.3, -0.05, 0.85, 0.1, 0.8, 0.45, 0.3, 0.42])
			_arc(0.2, 0.1, 0.75, PI * 0.25, PI * 0.8, 0.07)
		"note":
			_disc(-0.4, 0.5, 0.24)
			_disc(0.42, 0.3, 0.24)
			_line([-0.18, 0.5, -0.18, -0.6], 0.1)
			_line([0.64, 0.3, 0.64, -0.8], 0.1)
			_poly([-0.22, -0.68, 0.68, -0.88, 0.68, -0.58, -0.22, -0.38])
		"wind":
			_line([-0.8, -0.35, 0.3, -0.35], 0.12)
			_arc(0.3, -0.55, 0.2, -PI, PI * 0.5, 0.12)
			_line([-0.8, 0.02, 0.55, 0.02], 0.12)
			_line([-0.6, 0.4, 0.2, 0.4], 0.12)
			_arc(0.2, 0.6, 0.2, -PI * 0.5, PI, 0.12)
		"flask":
			_poly([-0.2, -0.75, 0.2, -0.75, 0.2, -0.3, 0.58, 0.3, 0.52, 0.66, 0.3, 0.8, -0.3, 0.8, -0.52, 0.66, -0.58, 0.3, -0.2, -0.3])
			_poly([-0.46, 0.25, 0.46, 0.25, 0.46, 0.6, 0.27, 0.7, -0.27, 0.7, -0.46, 0.6], shade)
			_poly([-0.26, -0.9, 0.26, -0.9, 0.26, -0.72, -0.26, -0.72], Color(0.6, 0.45, 0.25))
		"chest":
			_poly([-0.75, -0.6, -0.35, -0.75, 0.0, -0.55, 0.35, -0.75, 0.75, -0.6, 0.6, -0.15, 0.45, -0.2, 0.42, 0.75, -0.42, 0.75, -0.45, -0.2, -0.6, -0.15])
			_line([0.0, -0.4, 0.0, 0.65], 0.08, shade)
		"coin":
			_disc(0.0, 0.0, 0.7, Color(1.0, 0.8, 0.28))
			_arc(0.0, 0.0, 0.48, 0.0, TAU, 0.08)
			_star(4, 0.3, 0.1, 0.0, Color(0.55, 0.36, 0.05))
		"sack":
			_poly([-0.3, -0.45, -0.45, -0.8, 0.0, -0.65, 0.45, -0.8, 0.3, -0.45, 0.68, 0.2, 0.6, 0.65, 0.35, 0.8, -0.35, 0.8, -0.6, 0.65, -0.68, 0.2])
			_line([-0.34, -0.42, 0.34, -0.42], 0.11, shade)
		"bed":
			_line([-0.8, -0.5, -0.8, 0.7], 0.15)
			_poly([-0.7, 0.05, 0.8, 0.05, 0.8, 0.4, -0.7, 0.4])
			_disc(-0.45, -0.15, 0.18, shade)
			_line([0.76, 0.3, 0.76, 0.7], 0.13)
		"band":
			_arc(0.0, 0.18, 0.52, 0.0, TAU, 0.18)
			_poly([-0.24, -0.45, 0.0, -0.85, 0.24, -0.45, 0.0, -0.25], shade)
		"amulet":
			_line([-0.6, -0.8, 0.0, 0.05, 0.6, -0.8], 0.08)
			_disc(0.0, 0.35, 0.4, Color(1.0, 0.8, 0.3))
			_poly([0.0, 0.12, 0.2, 0.35, 0.0, 0.6, -0.2, 0.35], shade)
		"cloak":
			_poly([-0.3, -0.7, 0.3, -0.7, 0.5, -0.3, 0.75, 0.8, 0.3, 0.62, 0.0, 0.82, -0.3, 0.62, -0.75, 0.8, -0.5, -0.3])
			_line([0.0, -0.45, 0.0, 0.6], 0.07, shade)
		"hat":
			_poly([-0.5, 0.2, -0.3, -0.55, 0.15, -0.75, 0.4, -0.4, 0.5, 0.2])
			_poly([-0.9, 0.2, 0.9, 0.2, 0.75, 0.48, -0.75, 0.48], shade)
		"flag":
			_line([-0.55, -0.85, -0.55, 0.85], 0.13)
			_poly([-0.45, -0.75, 0.75, -0.6, 0.4, -0.25, 0.75, 0.15, -0.45, 0.05], shade)
		"scroll":
			_poly([-0.5, -0.65, 0.55, -0.65, 0.55, 0.65, -0.5, 0.65], Color(0.95, 0.88, 0.68))
			for y in [-0.3, 0.0, 0.3]:
				_line([-0.3, y, 0.35, y], 0.07, Color(0.35, 0.22, 0.1))
			_line([-0.62, -0.68, 0.66, -0.68], 0.17, shade)
			_line([-0.62, 0.68, 0.66, 0.68], 0.17, shade)
		_:
			_star(5, 0.8, 0.35, 0.0)
