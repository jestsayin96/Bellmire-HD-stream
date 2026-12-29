extends Control
## A key cap or a controller button, centred on this node's position. A, B, X and Y take their usual colours.

const UI := preload("res://scripts/player/ui.gd")
const PAD_COL := {"A": Color(0.45, 0.85, 0.40), "B": Color(0.95, 0.40, 0.35), "X": Color(0.45, 0.65, 1.0), "Y": Color(0.98, 0.82, 0.30)}

var text := ""
var pad := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func show_key(t: String, on_pad: bool) -> void:
	if t != text or on_pad != pad:
		text = t
		pad = on_pad
		queue_redraw()

func _draw() -> void:
	if text == "":
		return
	var font := UI.bold_font()
	var fs := 16
	var wide := maxf(22.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 12.0)
	var r := Rect2(-wide * 0.5, -11.0, wide, 22.0)
	if pad and PAD_COL.has(text):
		draw_circle(Vector2.ZERO, 12.0, Color(0.05, 0.04, 0.03))
		draw_circle(Vector2.ZERO, 10.0, PAD_COL[text])
		draw_string(font, Vector2(-wide * 0.5, 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, Color(0.06, 0.04, 0.02))
		return
	draw_rect(r.grow(2.0), Color(0.04, 0.03, 0.02))
	draw_rect(r, Color(0.86, 0.80, 0.64) if not pad else Color(0.28, 0.26, 0.25))
	draw_rect(Rect2(r.position, Vector2(r.size.x, 7.0)), Color(1, 1, 1, 0.22))
	draw_string(font, Vector2(r.position.x, 6.0), text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs, UI.INK if not pad else UI.TEXT)
