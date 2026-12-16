# Toon Grass by Francisco Cidade | fcidade.itch.io. CC0, see LICENSE.txt.
@tool
@icon("res://assets/toon_grass/toon_grass.svg")
class_name ToonGrass
extends Node3D
## A field of stylized grass blades around the camera (or any node you pick). One MultiMesh draws
## every blade in a
## single draw call. The grid slides with the target in whole cells and the shader decides each
## blade from its cell,
## so the grass stays put on the ground and the field never shows an edge.
##
## Drop it in a scene, give it a material (toon_grass_material.tres or your own copy) and run. The
## look lives in the
## material; this node only lays the blades out.

## The look of the grass. Several ToonGrass nodes can share one material.
@export var material: ShaderMaterial:
	set(v):
		material = v
		_apply_material()
## The field centres on this node. Empty uses the current camera.
@export var follow: Node3D

@export_group("Field")
## Metres from the centre to the edge of the field. Blades thin out over `fade_width` before it.
@export_range(1.0, 200.0, 0.5) var radius := 18.0:
	set(v):
		radius = v
		_rebuild()
## Metres over which blades drop out at the edge, one by one.
@export_range(0.0, 40.0, 0.1) var fade_width := 4.0:
	set(v):
		fade_width = v
		_push_instance()
## Distance between blades in metres. Halving it makes four times as many blades. See `blade_count`.
@export_range(0.02, 2.0, 0.005) var spacing := 0.1:
	set(v):
		spacing = v
		_rebuild()

## Vertical span (metres, relative to this node) that the field's culling box covers. The free version
## assumed flat ground; Bellmire HD grows blades on terrain, so the town sets this tall.
@export var height_range := Vector2(-2.0, 6.0):
	set(v):
		height_range = v
		_rebuild()

@export_group("Blade mesh")
## Rows of each blade. More rows bend more smoothly.
@export_range(1, 8) var segments := 4:
	set(v):
		segments = v
		_rebuild()
## How the blade narrows: 1 is a straight triangle, lower stays wide longer and closes near the tip.
@export_range(0.2, 2.0) var taper := 0.7:
	set(v):
		taper = v
		_rebuild()
## Grass casts shadows. Costs a second pass over every blade; off by default.
@export var cast_shadows := false:
	set(v):
		cast_shadows = v
		_apply_material()

## Blades the field draws with the current settings.
var blade_count: int:
	get:
		return _blades.multimesh.instance_count if _blades and _blades.multimesh else 0

var _blades: MultiMeshInstance3D


func _ready() -> void:
	_blades = MultiMeshInstance3D.new()
	_blades.name = "Blades"
	add_child(_blades, false, Node.INTERNAL_MODE_FRONT)
	_blades.top_level = true
	_apply_material()
	_rebuild()
	_follow_target()


func _process(_delta: float) -> void:
	_follow_target()


## Centres the grid on the target, in whole cells so no blade moves on the ground.
func _follow_target() -> void:
	if not _blades:
		return
	var c := global_position
	var target := follow
	if target == null and not Engine.is_editor_hint():
		target = get_viewport().get_camera_3d()
	if target:
		c = target.global_position
	_blades.global_position = Vector3(
		GrassMath.snap_cell(c.x, spacing), global_position.y, GrassMath.snap_cell(c.z, spacing)
	)
	_blades.set_instance_shader_parameter(&"field_center", Vector2(c.x, c.z))


func _apply_material() -> void:
	if not _blades:
		return
	_blades.material_override = material
	_blades.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if cast_shadows
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)


func _push_instance() -> void:
	if not _blades:
		return
	_blades.set_instance_shader_parameter(&"spacing", spacing)
	_blades.set_instance_shader_parameter(&"radius_outer", radius)
	_blades.set_instance_shader_parameter(&"fade_width", fade_width)


## Lays the blades out again. Called by the settings that change how many there are.
func _rebuild() -> void:
	if not _blades:
		return
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, GrassMath.blade_arrays(segments, taper))
	# one cell of margin: the grid snaps to whole cells while the fade follows the exact centre
	var roots := GrassMath.disc_roots(radius + spacing, spacing)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = roots.size()
	if roots.size() > 0:
		mm.buffer = GrassMath.roots_buffer(roots)
	_blades.multimesh = mm
	# blades bend and lean, so the box is a little taller than the tallest blade
	_blades.custom_aabb = AABB(
		Vector3(-radius - 2.0, height_range.x, -radius - 2.0),
		Vector3(2.0 * radius + 4.0, height_range.y - height_range.x + 6.0, 2.0 * radius + 4.0)
	)
	_push_instance()
