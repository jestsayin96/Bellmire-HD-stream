extends Node3D
## Keeps what it holds level while the hand it rides turns: a lantern hangs, a mug stays upright.
## `face` gives the heading (else the hand's own); while `anim` plays `tip_clip` it follows the hand
## again, at `tipped`, so a mug still tips to drink.

var face: Node3D
var anim: AnimationPlayer
var tip_clip := ""
var tipped := Transform3D.IDENTITY

func _process(_delta: float) -> void:
    var p := get_parent() as Node3D
    if p == null or not is_visible_in_tree():
        return
    if tip_clip != "" and anim != null and String(anim.current_animation) == tip_clip:
        transform = tipped
        return
    var at := p.global_transform
    var fwd := (face if face != null else p).global_transform.basis.z
    var yaw := atan2(fwd.x, fwd.z)
    global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(at.basis.get_scale()), at.origin)
