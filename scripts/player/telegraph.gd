extends Node3D
## A warning on the ground: a red ring where a heavy blow will land, filling up until it does. Step out of it.

const WIND := 1.1           # s from the warning to the blow
const R := 2.6

var _t := 0.0
var _fill: MeshInstance3D

static func at(parent: Node, where: Vector3) -> Node3D:
	var n: Node3D = load("res://scripts/player/telegraph.gd").new()
	parent.add_child(n)
	n.global_position = where + Vector3(0, 0.12, 0)
	return n

func _ready() -> void:
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = R - 0.14
	tm.outer_radius = R
	tm.rings = 48
	tm.ring_segments = 4
	ring.mesh = tm
	ring.material_override = _paint(0.95)
	ring.scale.y = 0.15
	add_child(ring)
	_fill = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = R
	cm.bottom_radius = R
	cm.height = 0.02
	cm.radial_segments = 48
	_fill.mesh = cm
	_fill.material_override = _paint(0.35)
	_fill.scale = Vector3(0.05, 1.0, 0.05)
	add_child(_fill)
	for m in [ring, _fill]:
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _paint(a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.18, 0.1, a)
	return m

func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / WIND, 0.05, 1.0)
	_fill.scale = Vector3(k, 1.0, k)
	if _t > WIND + 0.15:
		queue_free()
