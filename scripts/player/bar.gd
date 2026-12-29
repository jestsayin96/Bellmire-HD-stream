extends Control
## A bar in an iron channel: the fill slides to its value, a pale ghost of what was lost trails after it, and a
## gloss sits on top. Redraws only while something is moving.

const UI := preload("res://scripts/player/ui.gd")

var col := Color(0.3, 0.74, 0.3)
var notches := 0
var _target := 1.0
var _shown := 1.0
var _ghost := 1.0
var _hold := 0.0
var _flash := 0.0

func _init(fill := Color(0.3, 0.74, 0.3), size_ := Vector2(280, 22)) -> void:
	col = fill
	custom_minimum_size = size_
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_value(v: float, at_once := false) -> void:
	v = clampf(v, 0.0, 1.0)
	if is_equal_approx(v, _target) and not at_once:
		return
	if v < _target:
		_hold = 0.35
		_flash = 1.0
	_target = v
	if at_once or UI.fx() == "off":
		_shown = v
		_ghost = v
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	_shown = move_toward(_shown, _target, delta * 2.6)
	_hold -= delta
	_flash = maxf(0.0, _flash - delta * 4.0)
	if _ghost < _shown:
		_ghost = _shown
	elif _hold <= 0.0:
		_ghost = move_toward(_ghost, _shown, delta * 0.7)
	queue_redraw()
	if is_equal_approx(_shown, _target) and is_equal_approx(_ghost, _shown) and _flash <= 0.0:
		set_process(false)

func _draw() -> void:
	draw_style_box(UI.box("bar"), Rect2(Vector2.ZERO, size))
	var r := Rect2(Vector2(3, 3), size - Vector2(6, 6))
	if _ghost > _shown:
		draw_rect(Rect2(r.position, Vector2(r.size.x * _ghost, r.size.y)), Color(1.0, 0.82, 0.45, 0.8))
	var w := r.size.x * _shown
	if w > 0.5:
		draw_rect(Rect2(r.position, Vector2(w, r.size.y)), col.lightened(_flash * 0.5))
		draw_rect(Rect2(r.position, Vector2(w, r.size.y * 0.42)), Color(1, 1, 1, 0.20))
		draw_rect(Rect2(r.position + Vector2(0, r.size.y * 0.72), Vector2(w, r.size.y * 0.28)), Color(0, 0, 0, 0.28))
		draw_rect(Rect2(r.position + Vector2(maxf(0.0, w - 2.0), 0), Vector2(2, r.size.y)), Color(1, 1, 1, 0.5))
	for i in range(1, notches):
		draw_rect(Rect2(r.position + Vector2(r.size.x * i / notches, 0), Vector2(1, r.size.y)), Color(0, 0, 0, 0.55))
