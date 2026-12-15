extends "res://fx/shared/fx.gd"
## Beam effects (flame_stream, frost_beam, chain_lightning...). Plays like any looping effect
## and points itself at `target` every frame: keep the node at the caster's hand, set target
## (a global position) to whatever the beam hits, and call stop() to end it.
##
## Layers are authored for a 1 m beam from the origin along local -Z. metadata/beam on a layer:
##   "length"  its shader gets the beam length in `instance uniform float beam_length`
##   "fill"    particles spread along the beam: moved to its middle, emission box stretched over it
##   "flow"    particles fired from the origin along -Z: their speed is set so they reach the far end as they die
##   "end"     moved to the far end (splash, sparks where the beam hits)

@export var target := Vector3(0, 0, -4)


func _ready() -> void:
	_aim()
	super()


func _process(_delta: float) -> void:
	_aim()


func _aim() -> void:
	var d := target - global_position
	var length := d.length()
	if length < 0.01:
		return
	global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 * length else Vector3.BACK)
	for c in get_children():
		match c.get_meta("beam", ""):
			"length":
				c.set_instance_shader_parameter("beam_length", length)
				c.custom_aabb = AABB(Vector3(-1, -1, -length), Vector3(2, 2, length))  # the shader stretches the quad: keep it from being culled
			"fill":
				c.position = Vector3(0, 0, -length / 2)
				c.emission_box_extents.z = length / 2
			"flow":
				c.initial_velocity_min = length / c.lifetime
				c.initial_velocity_max = c.initial_velocity_min
			"end":
				c.position = Vector3(0, 0, -length)
