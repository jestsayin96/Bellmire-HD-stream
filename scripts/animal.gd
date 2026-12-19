class_name Animal
extends Node3D
## A grazing / wandering animal. Wanders between random points inside its
## area (a rect: centre, forward, side, half-width, half-depth), pauses to
## idle, never leaves. Ducks float at a fixed height and paddle slowly.
## Animation names differ per file (Walk, Walk_001, clip...), so they are found
## by prefix. "proc:hen" / "proc:cat" are built from simple shapes here and
## animated by hand (no CC0 hen or cat model in the packs we use).
## Targets inside a building's footprint (town.solid_at) are never picked, so
## nothing wanders through a house or ends up on top of one.

var model := ""
var scale_f := 1.0
var town: Node3D
var centre := Vector3.ZERO
var fwd := Vector3(0, 0, 1)
var side := Vector3(1, 0, 0)
var hw := 5.0
var hd := 5.0
var speed := 1.0
var float_y := INF            # set for ducks: ride the water surface
var yaw_off := 0.0            # models that face -Z get PI
var kind := ""
var edge := false             # a sheepdog: walks the edge of its flock's pen
var body_r := 0.3             # D16a: room it takes in town.crowd_push (D91: measured per model)
var _proc := ""
var _parts := {}
var _moving := false
var _tt := 0.0
var _peck := 0.0
var _ap: AnimationPlayer
var _walk := ""
var _idle := ""
var _target := Vector3.ZERO
var _wait := 0.0
var _rng := RandomNumberGenerator.new()
## D17c: the beasts graze (head down in the grass, chewing - the CC0 farm pack
## has no eating clip, so the neck is bent over the clip by a SkeletonModifier3D)
## and FLEE: a raider within FLEE_R sends a beast running for the far side of
## its own pen or field (Run, else the walk played fast) for a few seconds.
const FLEE_R := 14.0
static var graze_on := true
static var flee_on := true
static var flees := 0
var _run := ""
var _graze: Graze = null
var _flee_t := 0.0
var _scan_t := 0.0
## D42: the beasts have voices. Sfx defines dog/cat/horse/pig calls but nothing
## ever played them - the ambient sampler in daylight.gd keys off the roaming
## director camera and the animals are penned, so the census read horse_neigh
## (and the dog voices) at zero. Each animal gives its own species call now and
## then: raid-gated, 3D-attenuated so far ones fade, never the whole yard at once.
const VOICE := {"Pug": "dog_bark", "Corgi": "dog_bark", "Cat": "cat_meow",
    "Horse": "horse_neigh", "Foal": "horse_whinny", "Pig": "boar_grunt",
    "Wolf": "wolf_howl"}    # S309: dormant voice file wired
static var voice_on := true
static var voices := {}          # kind sounded -> count (tests)
var _voice_t := -1.0
## D20c: herds drift and cluster, dogs follow, the sheepdog works its flock.
var herd: HerdMind = null         # cow/sheep/pig/horse: graze near the herd's drifting centre
var follow := false               # a town dog: trots after whoever is nearest
var _heel := preload("res://scripts/heel.gd").new()
var pet_of: Node3D = null         # B1: a hero's familiar - follows that one body, keeps close, hides when they do
var orbit := false                # the sheepdog: circles its flock's centre
const COHERE := 3.2               # how far a herd beast strays from the herd centre
const LEASH := 4.0                # how close a following dog keeps
static var follows := 0           # (tests) times a town dog took up after someone
var _follow_t := 0.0
var _follow: Node3D = null

class Graze extends SkeletonModifier3D:
    var neck := -1
    var head := -1
    var axis := Vector3.RIGHT
    var amount := 0.0
    var target := 0.0
    var t := 0.0
    func _process_modification() -> void:
        var sk := get_skeleton()
        if sk == null or neck < 0:
            return
        var dt := get_process_delta_time()
        amount = move_toward(amount, target, dt * 0.8)
        if amount <= 0.001:
            return
        t += dt
        var e := amount * amount * (3.0 - 2.0 * amount)
        sk.set_bone_pose_rotation(neck, sk.get_bone_pose_rotation(neck) * Quaternion(axis, -1.0 * e))
        if head >= 0:
            var chew := sin(t * 5.5) * 0.10 * e
            sk.set_bone_pose_rotation(head, sk.get_bone_pose_rotation(head) * Quaternion(axis, -0.35 * e + chew))

## D20c: one mind per herd - a centre that drifts slowly across the pen so the
## whole herd grazes its way along together, not each beast on its own patch.
class HerdMind extends RefCounted:
    var centre := Vector3.ZERO
    var fwd := Vector3(0, 0, 1)
    var side := Vector3(1, 0, 0)
    var hw := 5.0
    var hd := 5.0
    var drift := Vector3.ZERO
    var _to := Vector3.ZERO
    var _t := 0.0
    var moved := 0.0
    var rng := RandomNumberGenerator.new()
    func start() -> void:
        rng.randomize()
        drift = centre
        _to = centre
    func _newspot() -> Vector3:
        return centre + side * rng.randf_range(-hw * 0.7, hw * 0.7) + fwd * rng.randf_range(-hd * 0.7, hd * 0.7)
    func tick(delta: float) -> void:
        _t -= delta
        if _t <= 0.0 or drift.distance_to(_to) < 1.0:
            _t = rng.randf_range(6.0, 14.0)
            _to = _newspot()
        var step: Vector3 = drift.move_toward(_to, delta * 0.6)   # a slow amble
        moved += drift.distance_to(step)
        drift = step

func grazing() -> bool:
    if _proc == "hen":
        return not _moving and _peck < 0.0
    return _graze != null and _graze.target > 0.5 and not _moving

func fleeing() -> bool:
    return _flee_t > 0.0

func _ready() -> void:
    _rng.randomize()
    if model.begins_with("proc:"):
        _proc = model.substr(5)
        body_r = 0.15                       # a hen, a cat
        var pm := _build_hen() if _proc == "hen" else _build_cat()
        pm.scale = Vector3.ONE * scale_f
        add_child(pm)
        _walk = "walk"
        _idle = "idle"
        _tt = _rng.randf() * 10.0
        _wait = _rng.randf_range(0.0, 6.0)
        return
    var ps: PackedScene = load(model)
    if ps == null:
        return
    var m: Node3D = ps.instantiate()
    if ps.resource_path.ends_with("Dragon.glb"):
        preload("res://scripts/creature_paint.gd").drake(m)
    m.scale = Vector3.ONE * scale_f
    m.rotation.y = yaw_off
    add_child(m)
    body_r = _measure_r(m)
    var st: Array = [m]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is AnimationPlayer:
            _ap = c
            # D23: posed on the physics tick it moves on, not every render frame
            _ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
        for g in c.get_children():
            st.append(g)
    if _ap:
        for a in _ap.get_animation_list():
            var s := String(a)
            if s.begins_with("Walk") and not s.begins_with("WalkSlow") and _walk == "":
                _walk = s
            if s.begins_with("WalkSlow"):
                _walk = s                     # grazing pace reads better
            # S106 trap (1): the LAST Idle-prefixed clip used to win, so a UAA file
            # ending Idle_HitReact2 looped a flinch as the rest pose. Exact "Idle"
            # wins outright; otherwise the FIRST Idle-prefixed clip that is not a
            # hit-react.
            if s == "Idle":
                _idle = s
            elif s.begins_with("Idle") and _idle == "" and s.find("HitReact") < 0:
                _idle = s
            # S106 trap (2): UAA has no "Run" - its fast gait is "Gallop".
            if s == "Run":
                _run = s
            elif s == "Gallop" and _run == "":
                _run = s
            if s == "clip":
                _walk = s
                _idle = s
        # Mr E 17 Dec: the corgi and duck files hold ONE long clip with a roll-over in the middle (from ~2.8 s the
        # beast lies on its side or back); only the standing part is looped
        if kind == "Drake":      # the pack's dragon comes out bone-white: an ember hatchling
            for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
                for sf in mi.mesh.get_surface_count():
                    var src := mi.get_active_material(sf) as BaseMaterial3D
                    if src:
                        var dm := src.duplicate() as BaseMaterial3D
                        dm.albedo_color = src.albedo_color * Color(0.95, 0.38, 0.22)
                        mi.set_surface_override_material(sf, dm)
        if _walk == "" and _idle == "" and _ap.has_animation("Dragon_Flying"):     # the baby dragon hovers
            _walk = "Dragon_Flying"
            _idle = "Dragon_Flying"
        if _walk == "clip" and _ap.has_animation("clip"):
            var an := _ap.get_animation("clip")
            an.length = minf(an.length, 2.4)
        for a in [_walk, _idle, _run]:
            if a != "" and _ap.has_animation(a):
                _ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
        # D17c: a neck to bend for grazing (the four-legged farm beasts)
        var sk: Skeleton3D = null
        var st2: Array = [m]
        while not st2.is_empty() and sk == null:
            var c2: Node = st2.pop_back()
            if c2 is Skeleton3D:
                sk = c2
            for g2 in c2.get_children():
                st2.append(g2)
        if graze_on and sk != null and sk.find_bone("Neck") >= 0 \
                and kind in ["Cow", "Horse", "Foal", "Sheep", "Llama", "Pig"]:
            _graze = Graze.new()
            _graze.neck = sk.find_bone("Neck")
            _graze.head = sk.find_bone("Head")
            sk.add_child(_graze)
        _play(_idle)
        _ap.seek(_rng.randf() * 1.5, true)
    _wait = _rng.randf_range(0.0, 6.0)

## D91: a 0.3 for every creature from a hen to a cow was wrong both ways. The
## room an animal takes is measured off its own model, scaled as it stands:
## the mean of its half-length and half-width (a cow is long and narrow, so a
## circle the size of its half-length would shove folk a body-length off its
## flank), kept between a hen's 0.12 and 0.75.
func _measure_r(m: Node3D) -> float:
    var box := AABB()
    var first := true
    var inv := global_transform.affine_inverse()
    var st: Array = [m]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var ab: AABB = (inv * (c as MeshInstance3D).global_transform) * (c as MeshInstance3D).get_aabb()
            box = ab if first else box.merge(ab)
            first = false
        for g in c.get_children():
            st.append(g)
    if first:
        return body_r
    return clampf((box.size.x + box.size.z) * 0.25, 0.12, 0.75)

func _play(a: String) -> void:
    _moving = a == _walk or (a == _run and a != "")
    if _graze != null and _moving:
        _graze.target = 0.0
    if _ap and _ap.speed_scale != 1.0 and not (_flee_t > 0.0 and _run == ""):
        _ap.speed_scale = 1.0
    if _ap and a != "" and _ap.current_animation != a:
        _ap.play(a, 0.25)

func _pick() -> Vector3:
    for i in range(10):
        var p: Vector3
        if orbit and herd != null:
            var ang := _rng.randf() * TAU
            var rr := maxf(hw, hd) * _rng.randf_range(0.7, 1.0)
            p = _clamp_pen(herd.drift + side * (cos(ang) * rr) + fwd * (sin(ang) * rr))
        elif herd != null:
            p = _clamp_pen(herd.drift + side * _rng.randf_range(-COHERE, COHERE) + fwd * _rng.randf_range(-COHERE, COHERE))
        elif edge:
            var u := _rng.randf_range(-1.0, 1.0)
            var sg := 1.0 if _rng.randf() < 0.5 else -1.0
            if _rng.randf() < 0.5:
                p = centre + side * (hw * u) + fwd * (hd * sg)
            else:
                p = centre + side * (hw * sg) + fwd * (hd * u)
        else:
            p = centre + side * _rng.randf_range(-hw, hw) + fwd * _rng.randf_range(-hd, hd)
        if _open(p):
            return p
    return Vector3.ZERO

## D91c: may town's late settle set this beast down at p? A beast on its own ground (pen,
## paddock, field - within half a metre of its rect) stays on it; one already off it (a dog
## at heel, a cat about town) only has to stay out of the solids, which town checks.
func on_ground_ok(p: Vector3) -> bool:
    var m := 0.5
    var cur := global_position - centre
    if absf(cur.dot(side)) > hw + m or absf(cur.dot(fwd)) > hd + m:
        return true
    var q := p - centre
    return absf(q.dot(side)) <= hw + m and absf(q.dot(fwd)) <= hd + m

## keep a point inside this animal's pen/field rect
func _clamp_pen(p: Vector3) -> Vector3:
    var dx := clampf((p - centre).dot(side), -hw, hw)
    var dz := clampf((p - centre).dot(fwd), -hd, hd)
    return centre + side * dx + fwd * dz

func _blocked(p: Vector3) -> bool:
    return town.has_method("solid_at") and not (town.call("solid_at", p, 0.15) as Array).is_empty()

## true when p and the straight walk to it stay out of every building
func _open(p: Vector3) -> bool:
    if float_y != INF or town == null or not town.has_method("solid_at"):
        return true
    var a := global_position
    for f in [1.0, 0.75, 0.5, 0.25]:
        var q := a.lerp(p, float(f))
        if not (town.call("solid_at", q, 0.35) as Array).is_empty():
            return false
    return true

func _ground(p: Vector3) -> float:
    if float_y != INF:
        return float_y + sin(Time.get_ticks_msec() * 0.002 + p.x) * 0.03
    return float(town.call("height_at", p.x, p.z))

## D23: the same far/unseen LOD as the townsfolk (town._lod_pass): past 0 the
## beast thinks, moves and is posed every 2nd/4th/8th physics tick with the summed
## time, so nobody walks slower - 3 is "no drawing camera can see it".
const LOD_TICKS := [1, 2, 4, 8]
var lod := 0
var _lod_n := 0
var _lod_acc := 0.0

func set_lod(l: int) -> void:
    if l == lod:
        return
    lod = l
    _lod_n = 0
    _lod_acc = 0.0
    if _ap:
        _ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL if l > 0 \
                else AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS

func _physics_process(delta: float) -> void:
    if lod > 0:
        _lod_acc += delta
        _lod_n += 1
        if _lod_n < LOD_TICKS[lod]:
            return
        _lod_n = 0
        delta = _lod_acc
        _lod_acc = 0.0
        if _ap and visible:
            _ap.advance(delta)
    if _proc != "":
        _anim(delta)
    if town == null:
        return
    if voice_on:
        _voice(delta)
    # D16c: a wagon rolling up shoves a grazing beast aside too
    if float_y == INF and town.has_method("off_wagons"):
        var wq: Vector3 = town.call("off_wagons", global_position, self)
        if wq != global_position:
            wq.y = _ground(wq)
            global_position = wq
    _flee_scan(delta)
    if follow and _flee_t <= 0.0:
        _follow_scan(delta)
    if _target == Vector3.ZERO:
        _wait -= delta
        if _wait <= 0.0:
            _target = _pick()
            if _target == Vector3.ZERO:
                _wait = _rng.randf_range(1.0, 3.0)
        else:
            _play(_idle)
        return
    var to := _target - global_position
    to.y = 0.0
    if to.length() < 0.4:
        _target = Vector3.ZERO
        _wait = _rng.randf_range(3.0, 12.0)
        if _proc == "cat":
            _wait = _rng.randf_range(8.0, 30.0)     # cats nap
        _flee_t = 0.0
        _play(_idle)
        # D17c: most stops are a mouthful of grass (longer, head down)
        if _graze != null and _rng.randf() < 0.65:
            _graze.target = 1.0
            _wait += _rng.randf_range(4.0, 10.0)
        return
    var d := to.normalized()
    var spd := speed * (3.0 if _flee_t > 0.0 else 1.0)
    if pet_of != null and is_instance_valid(pet_of):
        spd *= clampf(global_position.distance_to(pet_of.global_position) / 2.5, 1.0, 4.5)     # B1: a pet keeps up with a running hero
    var p := global_position + d * minf(spd * delta, to.length())    # never past the mark
    if float_y == INF and town.has_method("crowd_push"):
        # D16a: room for folk and each other, and step round whoever is ahead
        p += ((town.call("crowd_push", self, d) as Vector3) * delta).limit_length(spd * delta * 0.9)
    if float_y == INF and _blocked(p) and not _blocked(global_position) and pet_of == null:
        _target = Vector3.ZERO                  # a stall or a wall in the way: stop, pick again
        _wait = _rng.randf_range(0.5, 2.0)
        _play(_idle)
        return
    if float_y == INF and town.has_method("off_wagons"):
        p = town.call("off_wagons", p, self)     # D16c: never under a wagon
    p.y = _ground(p)
    global_position = p
    rotation.y = lerp_angle(rotation.y, atan2(d.x, d.z), delta * (8.0 if _flee_t > 0.0 else 4.0))
    if _flee_t > 0.0 and _run != "":
        _play(_run)
    else:
        _play(_walk)
        if _flee_t > 0.0 and _ap:
            _ap.speed_scale = 2.2                  # no run clip: the walk, fast

## D17c: a raider near - off to the far side of its own ground from it
func _flee_scan(delta: float) -> void:
    if _flee_t > 0.0:
        _flee_t -= delta
    _scan_t -= delta
    if _scan_t > 0.0 or not flee_on or float_y != INF:
        return
    _scan_t = 0.5
    var rd = town.get("raids")
    if rd == null:
        return
    var rs = rd.get("raiders")
    if not (rs is Array) or (rs as Array).is_empty():
        return
    var me := global_position
    var near := Vector3.INF
    var nd := FLEE_R
    for r in rs:
        var n = (r as Dictionary).get("node")
        if n == null or not is_instance_valid(n):
            continue
        var q: Vector3 = (n as Node3D).global_position
        var d := Vector2(q.x - me.x, q.z - me.z).length()
        if d < nd:
            nd = d
            near = q
    if near == Vector3.INF:
        return
    if _flee_t > 0.8:
        return                                     # already running
    var best := Vector3.ZERO
    var bd := -1.0
    for i in 8:
        var c := _pick()
        if c == Vector3.ZERO:
            continue
        var dc := Vector2(c.x - near.x, c.z - near.z).length()
        if dc > bd:
            bd = dc
            best = c
    if best == Vector3.ZERO:
        return
    _target = best
    _flee_t = 3.5
    _wait = 0.0
    if _graze != null:
        _graze.target = 0.0
    flees += 1

## D42: this animal's own voice, now and then. Far ones are emitted too but fade
## on Sfx's 3D attenuation, so whatever the camera is near is what is heard.
func _voice(delta: float) -> void:
    var vk := String(VOICE.get(kind, ""))
    if vk == "":
        return
    if _voice_t < 0.0:
        _voice_t = _rng.randf_range(3.0, 16.0)        # stagger the first calls
    _voice_t -= delta / maxf(Engine.time_scale, 0.001)
    if _voice_t > 0.0:
        return
    _voice_t = _rng.randf_range(7.0, 16.0)
    var r = town.get("raids")
    if r and not (r.raiders as Array).is_empty():
        return                                         # quiet under a raid
    if _flee_t > 0.0 and vk == "dog_bark":
        vk = "dog_whine"                               # a frightened dog whines
    elif vk == "dog_bark" and _rng.randf() < 0.25:
        vk = "dog_whine"
    voices[vk] = int(voices.get(vk, 0)) + 1
    Sfx.at(vk, global_position + Vector3(0, 0.5, 0), -11.0)

## D20c: a town dog trots after whoever is nearest, keeping a short leash, and
## picks someone new when it loses them (they go indoors, or walk out of range).
func _follow_scan(delta: float) -> void:
    if pet_of != null:
        if not is_instance_valid(pet_of):
            queue_free()
            return
        visible = pet_of.visible and pet_of.global_position.y > -50.0
        _follow = pet_of
        var fp0: Vector3 = pet_of.global_position
        # at heel: beside the hero's right leg, a little forward - not wherever it happened to stop
        var by: float = pet_of.rotation.y
        var heel := fp0 + Vector3(-cos(by), 0.0, sin(by)) * 1.35 + Vector3(sin(by), 0.0, cos(by)) * 0.25
        var want: Vector3 = _heel.aim(town, global_position, fp0, heel, delta) if float_y == INF else heel
        if want == Vector3.INF or global_position.distance_to(fp0) > 25.0:
            global_position = Vector3(fp0.x, fp0.y if float_y == INF else global_position.y, fp0.z)   # left behind: catch up
            _target = Vector3.ZERO
            return
        var off := Vector2(global_position.x - heel.x, global_position.z - heel.z).length()
        var resting: bool = bool(pet_of.get("_sat")) and global_position.distance_to(fp0) < 3.0
        if off > 0.55 and not resting:
            _target = want
            _wait = 0.0
        else:
            _target = Vector3.ZERO
            rotation.y = by + yaw_off          # stood at heel (or lying up while the hero sits)
            _wait = 1.0
        return
    _follow_t -= delta
    if is_instance_valid(_follow) and _follow.visible and not bool(_follow.get("inside")) \
            and global_position.distance_to(_follow.global_position) < 26.0:
        pass
    else:
        _follow = null
    if _follow == null and _follow_t <= 0.0:
        _follow_t = _rng.randf_range(1.5, 4.0)
        _acquire_follow()
    if _follow == null:
        return
    var fp: Vector3 = _follow.global_position
    var away := global_position - fp
    away.y = 0.0
    if away.length() < 0.01:
        away = Vector3(1, 0, 0)
    if global_position.distance_to(fp) > LEASH + 0.8:
        var want := fp + away.normalized() * LEASH
        if _target == Vector3.ZERO or Vector2(_target.x - want.x, _target.z - want.z).length() > 2.0:
            _target = want
            _wait = 0.0

func _acquire_follow() -> void:
    if town == null:
        return
    var pl = town.get("people")
    if not (pl is Array):
        return
    var best: Node3D = null
    var bd := 22.0
    for v in pl:
        if not is_instance_valid(v) or not v.visible or bool(v.get("inside")):
            continue
        var d := global_position.distance_to((v as Node3D).global_position)
        if d < bd:
            bd = d
            best = v
    _follow = best
    if best != null:
        follows += 1

## ------------------------------------------------ hand-built hen and cat
func _m(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.9
    return m

func _part(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scl := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = mesh
    mi.material_override = mat
    mi.position = pos
    mi.scale = scl
    mi.rotation = rot
    parent.add_child(mi)
    return mi

func _pivot(parent: Node3D, key: String, pos: Vector3) -> Node3D:
    var n := Node3D.new()
    n.position = pos
    parent.add_child(n)
    _parts[key] = n
    return n

func _sphere(r: float) -> SphereMesh:
    var m := SphereMesh.new()
    m.radius = r
    m.height = r * 2.0
    m.radial_segments = 12
    m.rings = 6
    return m

func _cyl(top: float, bot: float, h: float) -> CylinderMesh:
    var m := CylinderMesh.new()
    m.top_radius = top
    m.bottom_radius = bot
    m.height = h
    m.radial_segments = 8
    return m

## a hen, about 0.45 m tall, facing +Z
func _build_hen() -> Node3D:
    var cols := [Color(0.92, 0.9, 0.84), Color(0.55, 0.32, 0.16), Color(0.16, 0.15, 0.14), Color(0.85, 0.64, 0.38)]
    var feather: Color = cols[_rng.randi_range(0, cols.size() - 1)]
    var fm := _m(feather)
    var dk := _m(feather.darkened(0.3))
    var red := _m(Color(0.78, 0.1, 0.08))
    var yel := _m(Color(0.93, 0.62, 0.15))
    var root := Node3D.new()
    var body := _pivot(root, "body", Vector3(0, 0, 0))
    _part(body, _sphere(0.15), fm, Vector3(0, 0.27, 0), Vector3(0.9, 0.85, 1.25))
    _part(body, BoxMesh.new(), dk, Vector3(0, 0.39, -0.17), Vector3(0.12, 0.17, 0.06), Vector3(-0.5, 0, 0))
    _part(body, _sphere(0.06), dk, Vector3(0.12, 0.28, -0.01), Vector3(0.4, 0.9, 1.6))
    _part(body, _sphere(0.06), dk, Vector3(-0.12, 0.28, -0.01), Vector3(0.4, 0.9, 1.6))
    var head := _pivot(body, "head", Vector3(0, 0.34, 0.13))
    _part(head, _sphere(0.065), fm, Vector3(0, 0.08, 0.04))
    _part(head, BoxMesh.new(), red, Vector3(0, 0.16, 0.04), Vector3(0.025, 0.06, 0.08))
    _part(head, _cyl(0.0, 0.022, 0.06), yel, Vector3(0, 0.075, 0.12), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    _part(head, _sphere(0.018), red, Vector3(0, 0.035, 0.09))
    for sx in [-1.0, 1.0]:
        var leg := _pivot(root, "leg" + ("L" if sx < 0.0 else "R"), Vector3(0.05 * float(sx), 0.17, 0.0))
        _part(leg, _cyl(0.011, 0.011, 0.17), yel, Vector3(0, -0.085, 0))
        _part(leg, BoxMesh.new(), yel, Vector3(0, -0.168, 0.025), Vector3(0.04, 0.008, 0.07))
    return root

## a cat, about 0.32 m tall, facing +Z
func _build_cat() -> Node3D:
    var cols := [Color(0.85, 0.5, 0.2), Color(0.45, 0.45, 0.48), Color(0.08, 0.08, 0.09), Color(0.9, 0.85, 0.74), Color(0.5, 0.36, 0.24)]
    var fur: Color = cols[_rng.randi_range(0, cols.size() - 1)]
    var fm := _m(fur)
    var lt := _m(fur.lightened(0.35))
    var eye := _m(Color(0.55, 0.75, 0.2))
    var root := Node3D.new()
    var body := _pivot(root, "body", Vector3(0, 0, 0))
    var cap := CapsuleMesh.new()
    cap.radius = 0.075
    cap.height = 0.4
    _part(body, cap, fm, Vector3(0, 0.2, 0), Vector3.ONE, Vector3(PI * 0.5, 0, 0))
    var head := _pivot(body, "head", Vector3(0, 0.27, 0.19))
    _part(head, _sphere(0.075), fm, Vector3(0, 0.0, 0.0), Vector3(1.1, 0.95, 1.0))
    _part(head, _sphere(0.035), lt, Vector3(0, -0.025, 0.06))
    for sx in [-1.0, 1.0]:
        _part(head, _cyl(0.0, 0.03, 0.065), fm, Vector3(0.045 * float(sx), 0.075, -0.005))
        _part(head, _sphere(0.012), eye, Vector3(0.032 * float(sx), 0.015, 0.068))
    var tail := _pivot(body, "tail", Vector3(0, 0.23, -0.19))
    tail.rotation.x = -0.55
    _part(tail, _cyl(0.012, 0.017, 0.3), fm, Vector3(0, 0.15, 0))
    var i := 0
    for lz in [0.13, -0.13]:
        for sx in [-1.0, 1.0]:
            var leg := _pivot(root, "leg%d" % i, Vector3(0.045 * float(sx), 0.15, float(lz)))
            _part(leg, _cyl(0.018, 0.018, 0.15), fm, Vector3(0, -0.075, 0))
            i += 1
    return root

func _anim(delta: float) -> void:
    _tt += delta
    var body: Node3D = _parts.get("body")
    var head: Node3D = _parts.get("head")
    if _proc == "hen":
        var w := sin(_tt * 15.0)
        if _moving:
            (_parts["legL"] as Node3D).rotation.x = w * 0.6
            (_parts["legR"] as Node3D).rotation.x = -w * 0.6
            body.position.y = absf(w) * 0.02
            head.position.z = 0.13 + w * 0.02
            head.rotation.x = 0.0
        else:
            (_parts["legL"] as Node3D).rotation.x = 0.0
            (_parts["legR"] as Node3D).rotation.x = 0.0
            body.position.y = 0.0
            # peck at the ground now and then
            _peck -= delta
            if _peck <= -0.45:
                _peck = _rng.randf_range(0.8, 4.0)
            head.rotation.x = 1.1 if _peck < 0.0 else 0.0
    else:
        var tail: Node3D = _parts["tail"]
        tail.rotation.z = sin(_tt * 1.4) * 0.45
        var w := sin(_tt * 11.0)
        for k in range(4):
            var leg: Node3D = _parts["leg%d" % k]
            var ph := 1.0 if k == 0 or k == 3 else -1.0
            leg.rotation.x = w * 0.5 * ph if _moving else 0.0
        # a resting cat settles low, head up
        body.position.y = 0.0 if _moving else -0.06
        head.rotation.x = 0.0 if _moving else -0.15
