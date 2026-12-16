extends SceneTree
## every cosmetic the shop sells, put on a realistic hero: does its node appear? Then (windowed) a
## line-up screenshot of bought looks against the calling's own.
var Body: GDScript
var G: GDScript
var R: GDScript

func _initialize() -> void:
    _run()

func _dress(cls: String, h: Dictionary, female := false, parent: Node3D = null) -> Node3D:
    var b: Node3D = Body.hero(cls, female, 1)
    var host := Node3D.new()
    (parent if parent else root).add_child(host)
    host.add_child(b)
    G._dressing = h
    G.rank_trim(b, int(h.get("rank", 0)))
    return b

func _sk(b: Node3D) -> Skeleton3D:
    return G.skeleton(b)

func _h(cls: String, extra := {}) -> Dictionary:
    var h := {"class": cls, "name": "Test", "armour": 0, "weapon": 3, "cos": {}, "acc": {}}
    h.merge(extra, true)
    return h

func _run() -> void:
    await process_frame
    Body = load("res://scripts/universal_body.gd")
    G = load("res://scripts/gear.gd")
    R = load("res://scripts/roster.gd")
    var data: Dictionary = R.items()
    var bad: Array = []
    var done := {}
    var b := _dress("rogue", _h("rogue"))
    var host := b.get_parent()
    for key: String in data["cosmetics"]:
        var kind := String(data["cosmetics"][key]["kind"])
        G._dressing = _h("rogue", {"cos": {kind: key}})
        G.rank_trim(b, 0)
        await process_frame
        var ok := false
        match kind:
            "hat": ok = _sk(b).get_node_or_null("eq_hat") != null and _any_mesh(_sk(b).get_node("eq_hat"))
            "banner": ok = _sk(b).get_node_or_null("eq_banner") != null
            "title": ok = b.get_node_or_null("eq_title") != null
            "pet": ok = host.get_children().any(func(c): return c.get_script() != null and String(c.get_script().resource_path).ends_with("hero_pet.gd") and not c.is_queued_for_deletion())
        done[kind] = int(done.get(kind, 0)) + 1
        if not ok:
            bad.append(key)
    for key: String in data["accessories"]:
        var slot := String(data["accessories"][key]["slot"])
        G._dressing = _h("rogue", {"acc": {slot: key}})
        G.rank_trim(b, 0)
        await process_frame
        var node: String = {"ring": "eq_ring", "amulet": "eq_amulet", "gloves": "eq_glove_l", "boots": "eq_cboot_l", "cloak": "eq_cloak"}[slot]
        var ok := false
        if slot == "gloves" or slot == "boots":      # fitted overlays on the body's own mesh
            var tag := "eq_ov_acc_glove" if slot == "gloves" else "eq_ov_acc_cuff"
            ok = _sk(b).get_children().any(func(c): return String(c.name).begins_with(tag))
        else:
            ok = _sk(b).get_node_or_null(node) != null and _any_mesh(_sk(b).get_node(node))
        if slot == "cloak":
            ok = ok and _part(b, "Cape") != null and _part(b, "Cape").visible
        done[slot] = int(done.get(slot, 0)) + 1
        if not ok:
            bad.append(key)
    for key: String in data["dyes"]:
        G._dressing = _h("knight", {"cos": {"dye": key}})
        G.rank_trim(b, 0)
        done["dye"] = int(done.get("dye", 0)) + 1
    for t in 6:
        G._dressing = _h("rogue", {"armour": t})
        G.rank_trim(b, t)
        done["armour tier"] = int(done.get("armour tier", 0)) + 1
    print("[COS] checked ", done)
    print("[COS] missing ", bad.size(), " ", bad.slice(0, 30))
    host.free()
    if DisplayServer.get_name() != "headless":
        await _shots()
    quit()

func _any_mesh(n: Node) -> bool:
    return n.find_children("*", "MeshInstance3D", true, false).any(func(m): return (m as MeshInstance3D).mesh != null)

func _part(b: Node3D, name: String) -> MeshInstance3D:
    for m in b.find_children("*", "MeshInstance3D", true, false):
        if String(m.get_meta("part", "")) == name:
            return m
    return null

func _shots() -> void:
    root.size = Vector2i(1920, 1080)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.35, 0.38, 0.36)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.8, 0.82, 0.9)
    e.ambient_light_energy = 0.55
    env.environment = e
    root.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-42, 28, 0)
    root.add_child(sun)
    var cam := Camera3D.new()
    root.add_child(cam)
    cam.fov = 30.0
    cam.make_current()
    var classes := ["knight", "rogue", "mage", "barbarian", "ranger", "monk"]
    var looks := [
        {},
        {"armour": 3, "rank": 3},
        {"cos": {"hat": "wide_hat", "banner": "banner_blue"}, "acc": {"cloak": "guild_cloak"}},
        {"cos": {"hat": "plumed_helm", "dye": "red"}, "rank": 6, "armour": 5},
        {"cos": {"hat": "mire_hood", "title": "title_lamplighter", "pet": "pet_corgi"}, "acc": {"boots": "road_boots", "gloves": "smith_gloves", "amulet": "hearth_amulet", "ring": "nightwatch_ring"}},
    ]
    for li in looks.size():
        var row := Node3D.new()
        root.add_child(row)
        for k in classes.size():
            var b := _dress(classes[k], _h(classes[k], looks[li]), k % 2 == 1, row)
            (b.get_parent() as Node3D).position = Vector3((k - 2.5) * 2.0, 0, 0)
            var ap: AnimationPlayer = b.get_node("AnimationPlayer")
            ap.play("Idle")
        for side in [["front", Vector3(0, 4.2, 15.5)], ["back", Vector3(0, 4.2, -15.5)]]:
            cam.position = side[1]
            cam.look_at(Vector3(0, 1.3, 0), Vector3.UP)
            for i in 40:
                await process_frame
            await RenderingServer.frame_post_draw
            var img := root.get_texture().get_image()
            img.crop(1920, 1080)
            img = img.get_region(Rect2i(160, 250, 1600, 560))
            img.save_png(ProjectSettings.globalize_path("res://renders/heroes/cos_%d_%s.png" % [li, side[0]]))
        row.free()
