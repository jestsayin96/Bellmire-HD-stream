extends "res://fx/shared/beam_stop.gd"
## beam_stop.gd for a beam that keeps its node's scale. Scale the node to make the beam thicker;
## its length still comes from `target`. (beam.gd rebuilds the node's basis every frame, which drops a scale.)
## Uniform scale only: it reads the X scale, in the world (a scaled parent counts too). While the beam aims,
## reading `scale` back gives (s, s, 1): the length axis stays 1. What flies along the beam at a speed of its own
## (a "fill" layer's dust) gets the scale from scale_follow.gd.


func _aim() -> void:
	var thick := maxf(absf(global_basis.get_scale().x), 0.001)  # never flat: Godot 4.4 prints an error every frame for a beam at scale 0
	super()
	var aimed := global_basis.orthonormalized()
	global_basis = Basis(aimed.x * thick, aimed.y * thick, aimed.z)  # thicker, not longer: the layers set their own length
