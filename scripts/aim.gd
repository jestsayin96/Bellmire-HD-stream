extends Node3D
## Holds a crossbow, bow or staff the way it is carried, whatever the hand is doing: the hand gives
## the place, the body gives the heading. `aim` is the weapon's rotation in the hero's own space
## (+Z forward, +Y up). While `anim` plays a clip named in `loose` it follows the hand again.

var face: Node3D
var anim: AnimationPlayer
var held: Node3D
var aim := Vector3.ZERO          # degrees
var in_hand := Vector3.ZERO      # the hand-held rotation, for the loose clips
var loose: Array = ["Death"]

func _process(_delta: float) -> void:
    var p := get_parent() as Node3D
    if p == null or held == null or not is_instance_valid(held) or not is_visible_in_tree():
        return
    var clip := String(anim.current_animation) if anim != null else ""
    if loose.any(func(w): return clip.contains(w)):
        transform = Transform3D.IDENTITY
        held.rotation_degrees = in_hand
        return
    var at := p.global_transform
    var fwd := (face if face != null else p).global_transform.basis.z
    global_transform = Transform3D(Basis(Vector3.UP, atan2(fwd.x, fwd.z)).scaled(at.basis.get_scale()), at.origin)
    held.rotation_degrees = aim
