extends Node3D
## Keeps what it holds level while the hand it rides turns: a lantern hangs, a mug stays upright.

func _process(_delta: float) -> void:
    var p := get_parent() as Node3D
    if p == null or not is_visible_in_tree():
        return
    var at := p.global_transform
    var fwd := at.basis.z
    var yaw := atan2(fwd.x, fwd.z)
    global_transform = Transform3D(Basis(Vector3.UP, yaw).scaled(at.basis.get_scale()), at.origin)
