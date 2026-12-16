extends SceneTree
## watch the live town for a while: who holds their hands up, in which clip; which clips play at all
var _t: Node3D

func _initialize() -> void:
    _t = (load("res://Town.tscn") as PackedScene).instantiate()
    root.add_child(_t)
    _run()

func _run() -> void:
    for i in 400:
        await process_frame
    var up := {}
    var clips := {}
    var total := 0
    for tick in 90:
        var t0 := Time.get_ticks_msec()
        while Time.get_ticks_msec() - t0 < 700:
            await process_frame
        for n: Node in _t.find_children("*", "Node3D", true, false):
            if n.get("person_name") == null or n.get("_mdl") == null or n.get("_anim") == null:
                continue
            var ap: AnimationPlayer = n.get("_anim")
            var sks := (n.get("_mdl") as Node).find_children("*", "Skeleton3D", true, false)
            if sks.is_empty():
                continue
            var sk: Skeleton3D = sks[0]
            var y := {}
            for b: String in ["upperarm.l", "upperarm.r", "handslot.l", "handslot.r", "hand.l", "hand.r"]:
                var i := sk.find_bone(b)
                if i >= 0:
                    y[b] = sk.get_bone_global_pose(i).origin.y
            var hl: float = y.get("handslot.l", y.get("hand.l", 0.0))
            var hr: float = y.get("handslot.r", y.get("hand.r", 0.0))
            total += 1
            var c := String(ap.assigned_animation)
            clips[c] = int(clips.get(c, 0)) + 1
            if y.has("upperarm.l") and hl > float(y["upperarm.l"]) + 0.15 and hr > float(y["upperarm.r"]) + 0.15:
                var k := "%s clip=%s playing=%s role=%s" % [String(n.get_script().get_global_name()), c, ap.is_playing(), n.get("role")]
                up[k] = int(up.get(k, 0)) + 1
    print("[POSE] samples=", total, " clips=", clips)
    var keys := up.keys()
    keys.sort_custom(func(a, b): return up[a] > up[b])
    for k: String in keys.slice(0, 20):
        print("[HANDSUP] ", up[k], "  ", k)
    var hist: Dictionary = load("res://scripts/rig.gd").get("_missed")
    print("[MISSED] ", hist.keys())
    quit()
