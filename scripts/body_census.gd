extends RefCounted
## A startup debug line: who is standing in town, and on which body. Counts every person by role and
## model type (Universal, KayKit, other), and lists each KayKit one with what it is doing and where.
## Also lists any KayKit character that is not part of a person.

static func _kaykit_scene(n: Node) -> bool:
    var f := n.scene_file_path
    return f.contains("Characters/gltf/") or f.contains("kaykit_adv2/")

static func run(town: Node) -> void:
    var tree := town.get_tree()
    var people: Array = []
    for n: Node in town.find_children("*", "Node3D", true, false):
        if n.get("person_name") != null and n.get("_mdl") != null:
            people.append(n)
    var was := {}
    for p: Node3D in people:
        was[p] = p.global_position
    await tree.create_timer(1.5, true, false, true).timeout
    var by := {}
    var chibi: Array = []
    for p: Node3D in people:
        if not is_instance_valid(p):
            continue
        var mdl := p.get("_mdl") as Node
        if mdl == null:
            continue
        var kind := "universal" if mdl.has_meta("universal") else ("kaykit" if _kaykit_scene(mdl) else "other")
        var cls := String(p.get_script().get_global_name()) if p.get_script() else ""
        var role := String(p.get("role"))
        if cls == "Cavalry":
            role = "cavalry"
        var key := "%s/%s" % [role, kind]
        by[key] = int(by.get(key, 0)) + 1
        if kind != "kaykit":
            continue
        var doing := "mounted" if cls == "Cavalry" else ("walking" if Vector2(p.global_position.x - was[p].x, p.global_position.z - was[p].z).length() > 0.25
                else ("working" if bool(p.get("stay")) or bool(p.get("_at_job")) else "standing"))
        chibi.append("role=%s class=%s doing=%s at=(%d, %d) name=%s model=%s%s%s" % [role, cls if cls != "" else "Townsfolk", doing,
                roundi(p.global_position.x), roundi(p.global_position.z), String(p.get("person_name")), String(p.get("model")).get_file(),
                " notable" if String(p.get("notable_title")) != "" else "", "" if p.is_visible_in_tree() else " hidden"])
    var keys := by.keys()
    keys.sort()
    var line: Array = []
    for k: String in keys:
        line.append("%s=%d" % [k, by[k]])
    var count := func(kind: String) -> int:
        var t := 0
        for k: String in by:
            if k.ends_with("/" + kind):
                t += int(by[k])
        return t
    print("[BODIES] total=", people.size(), " universal=", count.call("universal"), " kaykit=", count.call("kaykit"),
            " cavalry_kaykit=", int(by.get("cavalry/kaykit", 0)), " other=", count.call("other"))
    print("[BODIES] by role: ", " ".join(line))
    for c: String in chibi:
        print("[BODIES] kaykit ", c)
    var stray: Array = []
    for n: Node in town.find_children("*", "Node3D", true, false):
        if not _kaykit_scene(n):
            continue
        var a := n.get_parent()
        while a != null and a.get("person_name") == null:
            a = a.get_parent()
        if a == null:
            var q := (n as Node3D).global_position
            var owner_node := n.get_parent()
            var who := String(owner_node.get_script().get_global_name()) if owner_node.get_script() else owner_node.get_class()
            var d = owner_node.get("def")
            if d is Dictionary:
                who += " '%s' family=%s" % [d.get("name", "?"), d.get("family", "?")]
            stray.append("%s [%s] at=(%d, %d)" % [n.scene_file_path.get_file(), who, roundi(q.x), roundi(q.z)])
    print("[BODIES] kaykit not part of a person: ", stray.size(), " ", stray)
