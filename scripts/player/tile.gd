extends Button
## One square of gear: the icon, a rim in the colour of its rarity that glows more the rarer it is, a count.

const UI := preload("res://scripts/player/ui.gd")
const Icon := preload("res://scripts/player/icon.gd")

signal tipped(tile: Control, thing: Dictionary)

var thing: Dictionary

func _init(thing_: Dictionary, size_ := 82.0) -> void:
	thing = thing_
	custom_minimum_size = Vector2(size_, size_)
	theme = UI.theme()
	for s in ["normal", "disabled", "pressed"]:
		add_theme_stylebox_override(s, UI.box("slot"))
	add_theme_stylebox_override("hover", UI.box("slot_lit"))
	var icon_id := String(thing.get("icon", ""))
	var tier := int(thing.get("tier", -1))
	if icon_id != "":
		var ic: Control = Icon.new(icon_id, size_ - 14)
		ic.position = Vector2(7, 7)
		ic.size = Vector2(size_ - 14, size_ - 14)
		if tier < 0:
			ic.modulate = Color(0.45, 0.42, 0.40, 0.55)
		add_child(ic)
	if tier >= 0 and icon_id != "":
		var ring := Panel.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.add_theme_stylebox_override("panel", UI.ring(UI.RARITY[tier], 2, tier * 3))
		ring.size = Vector2(size_, size_)
		add_child(ring)
	if int(thing.get("count", 0)) > 1:
		var n := UI.label(self, str(int(thing["count"])), 20, Color.WHITE)
		n.position = Vector2(size_ - 46, size_ - 32)
		n.size = Vector2(38, 24)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UI.lively(self)
	mouse_entered.connect(func() -> void: tipped.emit(self, thing))
	focus_entered.connect(func() -> void: tipped.emit(self, thing))
	mouse_exited.connect(func() -> void: tipped.emit(self, {}))

func _get_drag_data(_at: Vector2) -> Variant:
	if not thing.has("key"):
		return null
	var ghost: Control = Icon.new(String(thing["icon"]), 56)
	ghost.size = Vector2(56, 56)
	set_drag_preview(ghost)
	return thing
