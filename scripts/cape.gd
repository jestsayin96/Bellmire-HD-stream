extends Node
## Feeds assets/shaders/cape.gdshader: where the neck, back, hips and legs are this frame.

var sk: Skeleton3D
var cloak: MeshInstance3D
var robe: MeshInstance3D           # a skirt the cloak has to lie over, when it is showing
var deep := Vector3(0.11, 0.14, 0.14)      # how far behind the neck, chest and hip bones the back is
var _last := Vector3.INF
var _trail := 0.0
var _rest_chest := Basis.IDENTITY
var _rest_hip := Basis.IDENTITY
var _bones: Array = []

func _ready() -> void:
    for n in ["neck_01", "spine_02", "pelvis", "thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
        _bones.append(sk.find_bone(n))
    _rest_chest = sk.get_bone_global_rest(_bones[1]).basis.orthonormalized()
    _rest_hip = sk.get_bone_global_rest(_bones[2]).basis.orthonormalized()

func _process(delta: float) -> void:
    if cloak == null or not cloak.is_visible_in_tree():
        return
    var m := cloak.get_active_material(0) as ShaderMaterial
    if m == null:
        return
    var at: Array = []
    for b: int in _bones:
        at.append(sk.get_bone_global_pose(b).origin)
    var chest := sk.get_bone_global_pose(_bones[1]).basis.orthonormalized() * _rest_chest.inverse()
    var hip := sk.get_bone_global_pose(_bones[2]).basis.orthonormalized() * _rest_hip.inverse()
    var back := (chest * Vector3(0, 0, -1)).normalized()
    var flat := hip * Vector3(0, 0, -1)
    flat.y = 0.0
    flat = flat.normalized() if flat.length() > 0.2 else Vector3(0, 0, -1)
    var legs := PackedVector3Array()
    for side in [3, 6]:
        for seg in 2:
            for k in 5:
                legs.append((at[side + seg] as Vector3).lerp(at[side + seg + 1], k / 4.0))
    if delta > 0.0 and _last != Vector3.INF:
        _trail = lerpf(_trail, clampf(cloak.global_position.distance_to(_last) / delta * 0.045, 0.0, 0.28), minf(1.0, delta * 5.0))
    _last = cloak.global_position
    m.set_shader_parameter("top_at", (at[0] as Vector3) + back * deep.x + Vector3(0, -0.03, 0))
    m.set_shader_parameter("chest_at", (at[1] as Vector3) + back * deep.y)
    var skirted := robe != null and robe.visible
    m.set_shader_parameter("hip_at", (at[2] as Vector3) + back * (maxf(deep.z, 0.225) if skirted else deep.z))
    m.set_shader_parameter("slope", 0.27 if skirted else 0.14)
    m.set_shader_parameter("back_dir", back)
    m.set_shader_parameter("flat_back", flat)
    m.set_shader_parameter("legs", legs)
    m.set_shader_parameter("trail", _trail)
