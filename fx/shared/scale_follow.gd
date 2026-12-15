extends Node
## Put this node FIRST under an effect (a scene that uses fx.gd or one of its family). The effect's world-space
## particle layers and its lights then follow the effect's scale, as its local layers already do.
##
## Why it is needed: Godot gives a world-space CPUParticles3D its node's scale for where particles start and
## how fast they fly, but not for their size or for the forces on them, and a light keeps its range and its
## brightness. This node multiplies those by the effect's scale, at the start and whenever the scale changes
## (a light gets brighter with the scale, so a surface twice as far away is lit the same).
##
## Two more things get the scale here, because nothing else can hand it to them:
## - A particle layer's animation offset, on local layers too. A shader that moves its particles by metres needs the
##   effect's scale as a number: give its layer an animation offset of 1 and the shader reads the scale as
##   INSTANCE_CUSTOM.z (time_shard.gdshader). The offset in the scene is multiplied; a layer without one keeps 0.
## - On a beam, the lengths along it (beam_scale.gd scales a beam across, not along): the start speed of a layer
##   with metadata/beam = "fill" (its spread narrows to match, so its drift across the beam stays in proportion),
##   and a layer with metadata/beam = "end" is stretched along the beam, so what it does at the far end keeps its shape.
##
## Good to know:
## - It reads the effect's scale in the world, so a scaled parent counts too. Uniform scale only: it reads X.
## - Set the scale before add_child() or play(), or right after add_child() in the same frame. A later change
##   is followed from the next frame; particles that are already flying keep the spread and speed they started with.
## - An effect at scale 1 is left alone and costs next to nothing. The first time its scale is something else, this
##   node reads the values of the effect's direct children (CPUParticles3D, OmniLight3D, SpotLight3D) and from then
##   on works them out from those: a value you set on one of them later is replaced at the next change of scale.
##   metadata/keep_size = true on a layer or a light leaves that one alone.
## - A change of scale under a thousandth is not followed (a parent that trembles costs nothing).

const LENGTHS: Array[NodePath] = [
	^"scale_amount_min", ^"scale_amount_max", ^"gravity", ^"linear_accel_min", ^"linear_accel_max",
	^"radial_accel_min", ^"radial_accel_max", ^"tangential_accel_min", ^"tangential_accel_max",
	^"damping_min", ^"damping_max",
]

var _layers: Array[CPUParticles3D] = []  # the layers whose particles start differently at another scale
var _at_one: Array = []  # [node, property, its value at scale 1]: times the scale
var _spreads: Array = []  # [a beam's "fill" layer, its spread at scale 1]: divided by the scale
var _ends: Array = []  # [a beam's "end" layer, its basis at scale 1]: times the scale along the beam
var _lights: Array = []  # [light, its colour at scale 1, its attenuation]
var _read := false  # _at_one and the lists after it are filled
var _scale := 1.0


func _ready() -> void:  # runs before the effect's own _ready(), so the first particles already have the right size
	_follow()
	_first.call_deferred()


func _process(_delta: float) -> void:
	_follow()


func _first() -> void:  # the end of the frame the effect entered the tree in
	if _follow():  # scaled right after add_child(): the particles of this frame started at the old scale
		for layer in _layers:
			if is_instance_valid(layer) and layer.emitting:
				layer.restart()


func _follow() -> bool:
	var now := absf(get_parent().global_basis.get_scale().x)  # a mirrored effect has a negative scale
	if absf(now - _scale) <= 0.001 * _scale:
		return false
	_scale = now
	if not _read:
		_read_scene()
	for entry in _at_one:
		if is_instance_valid(entry[0]):  # a game may free a layer it does not want
			entry[0].set_indexed(entry[1], entry[2] * now)
	for entry in _spreads:  # across the beam the node's scale already carries the speed (an effect shrunk to nothing: no 0 / 0)
		if is_instance_valid(entry[0]):
			entry[0].spread = minf(entry[1] / maxf(now, 0.001), 180.0)
	for entry in _ends:  # with the beam's own (s, s, 1) that makes the layer the same size in every direction
		if is_instance_valid(entry[0]):
			entry[0].basis = Basis.from_scale(Vector3(1, 1, maxf(now, 0.001))) * entry[1]  # never flat: Godot 4.4 prints an error for every such node
	for entry in _lights:  # Godot's light falls off with distance ^ -attenuation; the colour carries the factor, in linear light
		if is_instance_valid(entry[0]):
			var lit: Color = entry[1].srgb_to_linear() * pow(now, entry[2])
			entry[0].light_color = Color(lit.r, lit.g, lit.b).linear_to_srgb()
	return true


func _read_scene() -> void:  # once, and only for an effect that is scaled: nothing has been written yet, so these are the scene's values
	_read = true
	for layer in get_parent().get_children():
		if layer.get_meta(&"keep_size", false):
			continue
		if layer is CPUParticles3D:
			var follows: Array[NodePath] = [^"anim_offset_min", ^"anim_offset_max"]
			var beam: String = layer.get_meta(&"beam", "")
			if not layer.local_coords:
				follows.append_array(LENGTHS)
			if beam == "fill":
				follows.append_array([^"initial_velocity_min", ^"initial_velocity_max"])
				_spreads.append([layer, layer.spread])
			elif beam == "end":
				_ends.append([layer, layer.basis])
			if not layer.local_coords or beam in ["fill", "end"]:
				_layers.append(layer)
			for property in follows:
				_at_one.append([layer, property, layer.get_indexed(property)])
		elif layer is OmniLight3D:
			_at_one.append([layer, ^"omni_range", layer.omni_range])
			_lights.append([layer, layer.light_color, layer.omni_attenuation])
		elif layer is SpotLight3D:
			_at_one.append([layer, ^"spot_range", layer.spot_range])
			_lights.append([layer, layer.light_color, layer.spot_attenuation])
