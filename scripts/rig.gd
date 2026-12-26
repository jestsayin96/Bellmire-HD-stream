class_name Rig

const LOOPING := ["Idle", "Idle_C", "Arguing", "Carrying", "Digging", "Dig", "Chopping", "Chop", "Hammering", "Hammer", "Pickaxing", "Pickaxe", "Sawing", "Fishing_Reeling", "Fishing_Tug", "Fishing_Struggling", "Idle_B", "Idle_Combat", "Running_A", "Running_B", "Running_C",
    "Walking_A", "Walking_B", "Walking_C", "Walking_D_Skeletons", "2H_Melee_Idle",
    "Spellcasting", "Blocking", "Unarmed_Idle", "Lie_Idle", "Sit_Floor_Idle", "Sit_Chair_Idle", "Fishing_Idle",
    "Chopping", "Digging", "Hammering", "Pickaxing", "Sawing", "Lockpicking", "Working_A", "Working_B", "Working_C",
    # Quaternius creatures
    "Bat_Flying", "Slime_Idle", "Slime_Walk", "Skeleton_Idle", "Skeleton_Running",
    "Dragon_Flying"]

static func find(n: Node) -> AnimationPlayer:
    var st: Array = [n]
    while st.size() > 0:
        var c: Node = st.pop_back()
        if c is AnimationPlayer:
            return c
        for g in c.get_children():
            st.append(g)
    return null

## D17a: NO T-POSE. A body whose AnimationPlayer has nothing playing stands in
## whatever pose its last clip left it in - or the bind T-pose if the clip it was
## asked for was never there. So: a missing clip falls back to the model's own
## idle (logged once per clip name), and every one-shot (an attack, a cheer, a
## hit, a cast) is queued back into the loop the body was in before it (walk,
## idle, the saddle); a death settles into its held _Pose clip. `fallback =
## false` gives the old behaviour (tools/_d17a_test.gd --old).
static var fallback := true
## D17d: TRANSITIONS. A body that falls stays down: Rig.play of a Death_*
## marks the player fallen, and from then on only another death or an explicit
## Rig.revive (a knocked-out hero coming round) moves it - the gait (Rig.drive),
## a shove that "takes steps", an idle or a flinch asked of a corpse used to
## stand it straight back up out of its held _Pose. Turns ease (Townsfolk,
## TURN_RATE). `smooth = false` = the before figure (tools/_d17d_test.gd --old).
static var smooth := true
static var dead_held := 0       # plays refused on a fallen body
static var revived := 0
static var misses := 0          # distinct clip names asked for and missing
static var fell_back := 0       # plays that went to the idle instead
static var chained := 0         # one-shots given a clip to return to
static var plays := {}          # clip name -> times a NEW clip was started (D28 census)
static var _missed := {}

const IDLES := ["Idle", "Unarmed_Idle", "Idle_B", "2H_Melee_Idle", "Skeleton_Idle",
    "Slime_Idle", "Bat_Flying", "Dragon_Flying"]

static func loops(nm: String) -> bool:
    return nm in LOOPING or nm.ends_with("_Pose") or nm.ends_with("_Idle")

## S136 (System 12, S110c-3): Quaternius UACP bodies name their clips "CharacterArmature|CharacterArmature|Walk".
## Strip the armature prefix and add each clip again under the KayKit name the town already asks for, so every
## Rig.play() caller works unchanged. Called ONLY by townsfolk.gd for a uacp body, never from prep(): Quaternius
## monsters in the delve share the "|" naming and must not grow KayKit-named clips; a clip with no KayKit twin keeps its bare name and anything the body lacks
## falls back to its idle through play()'s own fallback. KayKit bodies have no "|" names and are untouched.
const UACP_CLIPS := {"Idle": "Idle", "Walk": "Walking_A", "Walk_Carry": "Walking_C", "SitDown": "Sit_Chair_Down",
        "StandUp": "Sit_Chair_StandUp", "Victory": "Cheer", "PickUp": "PickUp", "Punch": "Unarmed_Melee_Attack_Punch_A",
        "RecieveHit": "Hit_A", "Defeat": "Death_A", "Shoot_OneHanded": "Use_Item"}

static func alias_prefixed(ap: AnimationPlayer) -> int:
    if ap == null or ap.has_meta("rig_aliased"):
        return 0
    ap.set_meta("rig_aliased", true)
    var lib: AnimationLibrary = ap.get_animation_library("") if ap.has_animation_library("") else null
    if lib == null:
        return 0
    var n := 0
    for nm in lib.get_animation_list():
        var s := String(nm)
        if not s.contains("|"):
            continue
        var bare := s.get_slice("|", s.get_slice_count("|") - 1)
        var to := String(UACP_CLIPS.get(bare, bare))
        if not lib.has_animation(to):
            lib.add_animation(to, lib.get_animation(nm))
            n += 1
    ## the gait driver asks for run/alt-walk names directly (Rig.drive); UACP ships one Walk, so those ride it
    if n > 0 and lib.has_animation("Walking_A"):
        for g in ["Walking_B", "Running_A", "Running_B"]:
            if not lib.has_animation(g):
                lib.add_animation(g, lib.get_animation("Walking_A"))
                n += 1
    return n

## Mr E 16 Dec: the trade clips JOB_ANIMS asks for ship with the newer KayKit rig only; the townsfolk's
## bodies have 41 different bones, so they stood idle at their work. Each missing name gets a copy of the
## nearest thing these bodies can do. A copy, because prep() sets looping by name.
const JOB_STANDINS := {"Hammering": "1H_Melee_Attack_Chop", "Hammer": "1H_Melee_Attack_Chop",
        "Chopping": "2H_Melee_Attack_Chop", "Chop": "2H_Melee_Attack_Chop", "Pickaxing": "2H_Melee_Attack_Chop",
        "Pickaxe": "2H_Melee_Attack_Chop", "Digging": "2H_Melee_Attack_Slice", "Dig": "2H_Melee_Attack_Slice",
        "Sawing": "1H_Melee_Attack_Slice_Horizontal", "Working_A": "Interact", "Working_B": "Use_Item",
        "Working_C": "PickUp", "Work_B": "Use_Item", "Work_C": "PickUp", "Holding_A": "Interact",
        "Holding_B": "Use_Item", "Holding_C": "Use_Item"}

static func alias_jobs(ap: AnimationPlayer) -> void:
    if ap == null or not ap.has_animation_library(""):
        return
    var lib := ap.get_animation_library("")      # shared by every body from the same file: filled once
    for nm: String in JOB_STANDINS:
        if not lib.has_animation(nm) and lib.has_animation(JOB_STANDINS[nm]):
            lib.add_animation(nm, lib.get_animation(JOB_STANDINS[nm]).duplicate())

static func prep(ap: AnimationPlayer) -> void:
    if ap == null:
        return
    for nm in ap.get_animation_list():
        var a: Animation = ap.get_animation(nm)
        if a == null:
            continue
        var lp: bool = loops(String(nm)) if fallback else nm in LOOPING
        a.loop_mode = Animation.LOOP_LINEAR if lp else Animation.LOOP_NONE
    # Mr E 16 Dec: the hero rigs (kaykit_adv2) ship a Running_B that is a full run, not the pack's 2.1 m/s
    # jog - played as one, jogging heroes' feet covered ~1.6x the ground. The tell is the cycle length:
    # their two runs are the same 0.8 s, the pack's jog is 1.07 s.
    if ap.has_animation("Running_A") and ap.has_animation("Running_B") \
            and absf(ap.get_animation("Running_A").length - ap.get_animation("Running_B").length) < 0.05:
        ap.set_meta("rig_jog_mps", float(GAIT_MPS["Running_A"]))
    # a queued return (attack -> walk) blends instead of snapping
    if fallback:
        ap.playback_default_blend_time = 0.2

## the model's own resting loop (cached on the player)
static func idle_of(ap: AnimationPlayer) -> String:
    if ap.has_meta("rig_idle"):
        return String(ap.get_meta("rig_idle"))
    var pick := ""
    for nm in IDLES:
        if ap.has_animation(nm):
            pick = nm
            break
    if pick == "":
        for nm in ap.get_animation_list():
            var s := String(nm)
            if s != "RESET" and s != "T-Pose" and ap.get_animation(nm).loop_mode != Animation.LOOP_NONE:
                pick = s
                break
    if pick == "":
        for nm in ap.get_animation_list():
            var s := String(nm)
            if s != "RESET" and s != "T-Pose":
                pick = s
                break
    ap.set_meta("rig_idle", pick)
    return pick

## what a one-shot hands back to when it ends ("" = hold the last frame)
static func after(ap: AnimationPlayer, nm: String) -> String:
    if nm.begins_with("Death_"):
        var p := nm + "_Pose"
        return p if ap.has_animation(p) else ""
    var back := String(ap.get_meta("rig_loop", ""))
    if back == "" or not ap.has_animation(back):
        back = idle_of(ap)
    return back

## D17b: LOCOMOTION. The KayKit walks and runs are authored in place at a set
## ground speed (tools/_d17b_clipspeed.gd: the planted foot slides back under
## the hips at it). A body moving at any other speed in them skates - the old
## town walked everyone at 2.6 m/s in a 0.8 m/s walk. A body that asks for a
## walk or a run (Rig.play) is now handed a GAIT from how fast it really moves
## (Rig.drive, every frame): standing still -> its idle, slow -> the walk,
## brisk -> a jog, fast -> the run, each played at speed / the clip's own speed
## and crossfaded with hysteresis. `gait = false` = the old behaviour.
static var gait := true
static var gait_swaps := 0
## m/s each clip covers at speed_scale 1 (model scale 1, chibi KayKit legs)
const GAIT_MPS := {"Walking_A": 0.80, "Walking_B": 0.78, "Walking_C": 0.53,
    "Running_A": 3.3, "Running_B": 2.1}
const WALK_MAX := 2.1           # fastest the walk is played before it turns to a jog
const JOG_FROM := 3.4            # real m/s: under this it is a walk whatever the body's size
const STAND_V := 0.18           # under this (m/s, per model scale) the feet stop
const GAIT_BLEND := 0.3

static func is_gait(nm: String) -> bool:
    return GAIT_MPS.has(nm)

## the speed (per model scale) past which a jog breaks into a sprint
static func _sprint_at(ap: AnimationPlayer) -> float:
    if ap != null and ap.has_meta("rig_run_mps"):
        return float((ap.get_meta("rig_run_mps") as Dictionary)["Running_A"]) * 0.8
    return 2.9

## the body moves at `v` m/s (measured), its model is scaled `k`
static func drive(ap: AnimationPlayer, v: float, k: float, delta: float) -> void:
    if ap == null or not gait:
        return
    if smooth and bool(ap.get_meta("rig_dead", false)):
        return
    var cur := String(ap.current_animation)
    if not bool(ap.get_meta("rig_move", false)):
        if ap.speed_scale != 1.0 and not is_gait(cur):
            ap.speed_scale = 1.0
        return
    var vn := v / maxf(k, 0.2)
    var g := String(ap.get_meta("rig_gait", "Walking_A"))
    var want := g
    if g == "stand":
        if vn > STAND_V * 1.8:
            want = "Walking_A"
    elif g == "Walking_A":
        if vn < STAND_V:
            want = "stand"
        elif vn > GAIT_MPS["Walking_A"] * WALK_MAX + 0.1 and v >= JOG_FROM:
            want = "Running_B"
    elif g == "Running_B":
        if vn < GAIT_MPS["Walking_A"] * WALK_MAX - 0.12 or v < JOG_FROM - 0.4:
            want = "Walking_A"
        elif vn > _sprint_at(ap):
            want = "Running_A"
    elif g == "Running_A":
        if vn < _sprint_at(ap) - 0.3:
            want = "Running_B"
    else:
        want = "Walking_A"
    # Mr E 16 Dec: a change of gait has to hold before it is taken (setting off is immediate)
    if want != g and g != "stand":
        var held := float(ap.get_meta("rig_want_t", 0.0)) + delta if String(ap.get_meta("rig_want", "")) == want else delta
        ap.set_meta("rig_want", want)
        ap.set_meta("rig_want_t", held)
        if held < (0.25 if want == "stand" else 0.5):
            want = g
    else:
        ap.set_meta("rig_want", "")
    var clip := idle_of(ap) if want == "stand" else want
    if want != g:
        ap.set_meta("rig_want", "")
        ap.set_meta("rig_gait", want)
        gait_swaps += 1
    # a one-shot (a swing, a cast) plays out at its own speed; its queued
    # return is the loop it came from, made current here once it is back
    if cur != "" and not loops(cur):
        if ap.speed_scale != 1.0:
            ap.speed_scale = 1.0
        return
    if cur != clip and clip != "":
        ap.set_meta("rig_loop", clip)
        # walk <-> run carries the stride phase over, so the legs do not jump back to the first frame
        var phase := -1.0
        if is_gait(cur) and is_gait(clip) and ap.current_animation_length > 0.0:
            phase = ap.current_animation_position / ap.current_animation_length
        ap.play(clip, GAIT_BLEND)
        if phase >= 0.0:
            ap.seek(phase * ap.current_animation_length, false)
    var sc := 1.0
    if want == "Walking_A":
        sc = clampf(vn / (GAIT_MPS["Walking_A"] * float(ap.get_meta("rig_walk_gain", 1.0))), 0.45, WALK_MAX)
    elif want == "Running_B" or want == "Running_A":
        # Mr E (14 Dec): heroes / folk now move ~2x faster; the old 1.5x cap let a body outrun its run clip
        # and glide between steps. Let the clip speed up to match the ground it covers.
        var mps := float(GAIT_MPS[want])
        if want == "Running_B":
            mps = float(ap.get_meta("rig_jog_mps", mps))
        if ap.has_meta("rig_run_mps"):
            mps = float((ap.get_meta("rig_run_mps") as Dictionary).get(want, mps))
        sc = clampf(vn / mps, 0.55, 2.6 if want == "Running_A" else 2.0)
    ap.speed_scale = lerpf(ap.speed_scale, sc, minf(delta * 8.0, 1.0))

## Mr E 14 Dec: crate vegetables (carrot tops, apples...) came out pale lavender, no colour.
## Those prop meshes keep their colour in the vertex colours (material MI_Trim_*_Vertex); make
## sure the material actually uses them. One shared fixed copy per original material.
static var _vcol_cache := {}
static func fix_vcol(root: Node) -> void:
    if root == null:
        return
    var st: Array = [root]
    while not st.is_empty():
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var mi: MeshInstance3D = c
            if mi.mesh != null:
                for i in range(mi.mesh.get_surface_count()):
                    var m := mi.get_active_material(i)
                    if m is StandardMaterial3D and String(m.resource_name).contains("Vertex") \
                            and not (m as StandardMaterial3D).vertex_color_use_as_albedo:
                        var k := m.get_instance_id()
                        if not _vcol_cache.has(k):
                            var d := (m as StandardMaterial3D).duplicate() as StandardMaterial3D
                            d.vertex_color_use_as_albedo = true
                            _vcol_cache[k] = d
                        mi.set_surface_override_material(i, _vcol_cache[k])
        for g in c.get_children():
            st.append(g)

## FX-2: per-request substitutes, tried in order, for clips some rigs (Worker_Male,
## Barbarian, ...) don't ship. Falls to the rig's idle only if none exist.
const SUBSTITUTES := {
    # round five: no body carries these four, so each fell back to standing idle
    "Throw": ["1H_Ranged_Shoot", "Spellcast_Shoot"],
    "Spellcast_Summon": ["Spellcast_Raise", "Spellcasting"],
    "Sit_Floor_Down": ["Sit_Floor_Idle", "Sit_Chair_Down"],
    "Jump_Start": ["Jump_Full_Short"],
    "Interact": ["Use_Item", "PickUp", "Cheer"],
    "Dual_Attack": ["1H_Melee_Attack_Slice_Diagonal"],
    "Death_C": ["Death_A"],
    "Idle_C": ["Idle"], "Arguing": ["Idle"], "Carrying": ["Walking_C", "Idle"], "Fishing_Idle": ["Idle"], "Fishing_Cast": ["Throw", "Interact"],
    "Fishing_Reeling": ["Interact"], "Hit_Heavy_L": ["Hit_A"], "Hit_Heavy_R": ["Hit_B", "Hit_A"],
    "Idle_B": ["Idle", "Unarmed_Idle"],
    "2H_Melee_Attack_Chop": ["2H_Melee_Attack_Slice", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Horizontal", "Use_Item", "PickUp"],
}

## which way a body goes down: struck from the front it falls back, from behind forward, and now and then it just crumples
static func death_clip(body: Node3D, from: Vector3) -> String:
    if randf() < 0.2:
        return "Death_C"
    var to := from - body.global_position
    return "Death_A" if body.global_transform.basis.z.dot(to) >= 0.0 else "Death_B"

static func play(ap: AnimationPlayer, nm: String, blend := 0.15) -> void:
    if ap == null:
        return
    if smooth:
        if nm.begins_with("Death_"):
            ap.set_meta("rig_dead", true)
            ap.set_meta("rig_move", false)
            if ap.speed_scale != 1.0:
                ap.speed_scale = 1.0
        elif bool(ap.get_meta("rig_dead", false)):
            dead_held += 1
            return
    if gait and loops(nm) or gait and is_gait(nm):
        # D17b: a body asking to walk/run is driven (Rig.drive); any other loop
        # (idle, a seat, a cast) stops that and plays at its own speed
        var mv := is_gait(nm)
        if mv != bool(ap.get_meta("rig_move", false)) or not ap.has_meta("rig_move"):
            ap.set_meta("rig_move", mv)
        if mv:
            if ap.has_meta("rig_gait"):
                var g := String(ap.get_meta("rig_gait"))
                nm = idle_of(ap) if g == "stand" else g
            else:
                ap.set_meta("rig_gait", "Walking_A")
                nm = "Walking_A" if ap.has_animation("Walking_A") else nm
        elif ap.speed_scale != 1.0:
            ap.speed_scale = 1.0
    elif gait and ap.speed_scale != 1.0:
        ap.speed_scale = 1.0
    if not ap.has_animation(nm) and fallback and SUBSTITUTES.has(nm):
        # FX-2: before collapsing to idle, try a real clip that does the same job on
        # this rig (never invented - only clips the AnimationPlayer actually has).
        for alt in SUBSTITUTES[nm]:
            if ap.has_animation(alt):
                nm = alt
                break
    if not ap.has_animation(nm):
        if not fallback:
            return
        if not _missed.has(nm):
            _missed[nm] = true
            misses += 1
            print("RIG: no clip '%s' on %s - playing its idle" % [nm, ap.get_parent().name if ap.get_parent() else "?"])
        fell_back += 1
        nm = idle_of(ap)
        if nm == "":
            return
    if loops(nm):
        if fallback:
            ap.set_meta("rig_loop", nm)
        if ap.current_animation == nm:
            return
        if fallback:
            ap.clear_queue()
        plays[nm] = int(plays.get(nm, 0)) + 1
        # Mr E 16 Dec: a walk broken off for a moment picks the stride up where it was, not at the first frame
        var cur := String(ap.current_animation)
        if is_gait(cur) and not is_gait(nm) and ap.current_animation_length > 0.0:
            ap.set_meta("rig_phase", ap.current_animation_position / ap.current_animation_length)
            ap.set_meta("rig_phase_at", Time.get_ticks_msec())
        ap.play(nm, blend)
        if is_gait(nm) and not is_gait(cur) and Time.get_ticks_msec() - int(ap.get_meta("rig_phase_at", -100000)) < 1500:
            ap.seek(float(ap.get_meta("rig_phase", 0.0)) * ap.current_animation_length, false)
        return
    plays[nm] = int(plays.get(nm, 0)) + 1
    ap.play(nm, blend)
    if fallback:
        ap.clear_queue()
        var nxt := after(ap, nm)
        if nxt != "" and nxt != nm:
            ap.queue(nxt)
            chained += 1

## a fallen body that really gets up (a green hero's knock-out) - back to its idle
static func revive(ap: AnimationPlayer) -> void:
    if ap == null:
        return
    if ap.has_meta("rig_dead"):
        ap.remove_meta("rig_dead")
        revived += 1
    play(ap, idle_of(ap), 0.4)

static func tint(n: Node, col: Color) -> void:
    var st: Array = [n]
    while st.size() > 0:
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var m: MeshInstance3D = c
            if m.mesh:
                for i in range(m.mesh.get_surface_count()):
                    var src: Material = m.get_active_material(i)
                    if src is StandardMaterial3D:
                        var d: StandardMaterial3D = src.duplicate()
                        d.albedo_color = col
                        m.set_surface_override_material(i, d)
        for g in c.get_children():
            st.append(g)


# ===========================================================================
# EQUIPMENT
# The KayKit rigs carry dedicated attachment bones - `handslot.r` and
# `handslot.l` - so a weapon mesh parented there follows the hand through every
# animation. This is what makes the gear economy visible: a viewer who buys a
# dragontooth blade should SEE it, not read a number.
# ===========================================================================
const EQUIP_DIR := "res://addons/kaykit_character_pack_adventures/Assets/gltf/"

static func skeleton(n: Node) -> Skeleton3D:
    var st: Array = [n]
    while st.size() > 0:
        var c: Node = st.pop_back()
        if c is Skeleton3D:
            return c
        for g in c.get_children():
            st.append(g)
    return null

# `slot` is our own name for the attachment so re-equipping replaces rather
# than stacking. `bone` is the rig's bone, normally handslot.r / handslot.l.
static func equip(model_root: Node, mesh: String, bone := "handslot.r",
                  slot := "weapon", scale := 1.0, glow := 0.0) -> Node3D:
    var sk := skeleton(model_root)
    if sk == null:
        return null
    var tag := "eq_" + slot
    var old := sk.get_node_or_null(NodePath(tag))
    if old:
        old.free()                       # free, not queue_free: we re-add now
    if mesh == "":
        return null
    if sk.find_bone(bone) < 0:
        return null
    var ps: PackedScene = load(EQUIP_DIR + mesh)
    if ps == null:
        return null
    var att := BoneAttachment3D.new()
    att.name = tag
    att.bone_name = bone
    sk.add_child(att)
    var m: Node3D = ps.instantiate()
    m.scale = Vector3(scale, scale, scale)
    att.add_child(m)
    if glow > 0.0:
        _ignite(m, glow)
    return m

# higher weapon tiers reuse the same geometry, so they separate themselves by
# burning: a runed blade smoulders, a dragontooth one is lit from within
static func _ignite(n: Node, amount: float) -> void:
    var st: Array = [n]
    while st.size() > 0:
        var c: Node = st.pop_back()
        if c is MeshInstance3D:
            var mi: MeshInstance3D = c
            if mi.mesh:
                for i in range(mi.mesh.get_surface_count()):
                    var src: Material = mi.get_active_material(i)
                    if src is StandardMaterial3D:
                        var dup: StandardMaterial3D = src.duplicate()
                        dup.emission_enabled = true
                        dup.emission = Color(1.0, 0.62, 0.22).lerp(
                            Color(0.65, 0.85, 1.0), clampf(amount - 0.5, 0.0, 1.0) * 0.7)
                        # 1.6 blew the blade out to a white blob with the glow
                        # post-pass on top. It should smoulder, not illuminate.
                        dup.emission_energy_multiplier = amount * 0.30
                        mi.set_surface_override_material(i, dup)
        for g in c.get_children():
            st.append(g)

static func unequip(model_root: Node, slot := "weapon") -> void:
    var sk := skeleton(model_root)
    if sk == null:
        return
    var old := sk.get_node_or_null(NodePath("eq_" + slot))
    if old:
        old.free()
