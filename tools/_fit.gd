extends SceneTree
## Fit check: every class, man and woman, dressed exactly as HeroBody.refresh dresses them, seen
## front, side, back and top. FIT_SET = kit (weapon, shield, armour tier, rank sash), cos (a sample of
## every cosmetic slot on top), walk / attack (side and top, mid-clip), tiers (one class per row, the
## six armour tiers). Sheets: renders/fit/<FIT_TAG>_<set>_<sex>_<n>.png
var Body: GDScript
var G: GDScript
var R: GDScript
var roster
var cam: Camera3D
const CELL := Vector2i(300, 360)

func _initialize() -> void:
    _run()

func dress(cls: String, female: bool, extra := {}) -> Node3D:
    var b: Node3D = Body.hero(cls, female, 1)
    root.add_child(b)
    var h := {"class": cls, "name": "Fit", "weapon": 2, "armour": 2, "cos": {}, "acc": {}}
    h.merge(extra, true)
    if String(h.get("species", "human")) == "":
        h["species"] = "human"
    var adv := func(f: String) -> String: return f if f == "" or f.begins_with("res://") else String(G.ADV) + f
    var look: Dictionary = roster.weapon_look(h)
    var held: Node3D = G.equip(b, adv.call(roster.weapon_mesh(h)), "handslot.r", "weapon", float(look["scale"]), float(look["glow"]))
    G.tint_piece(held, look.get("piece", {}))
    G.deco_piece(held, look.get("piece", {}))
    var off: String = adv.call(roster.offhand_mesh(h))
    G.equip(b, off, roster.offhand_bone(h), "offhand", G.offhand_scale(off))
    G.rank_trim(b, int(h.get("rank", 3)))
    return b

func cell(b: Node3D, view: String) -> Image:
    if view.begins_with("close"):
        # chest for the amulet, the left hand for ring and glove, the head for the peoples
        var sk: Skeleton3D = G.skeleton(b)
        var k := int(view.substr(5))
        var bone := "spine_03" if k == 0 else ("hand_l" if k == 1 else "Head")
        b.rotation.y = -0.35
        await process_frame
        var at: Vector3 = (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin + Vector3(0, 0.05, 0)
        cam.size = 0.75 if k != 1 else 0.45
        cam.position = at + Vector3(0, 0.3, 4)
        cam.look_at(at, Vector3.UP)
        for i in 8:
            await process_frame
        await RenderingServer.frame_post_draw
        var shot := root.get_texture().get_image()
        shot.convert(Image.FORMAT_RGB8)
        return shot.get_region(Rect2i((shot.get_width() - CELL.x) / 2, (shot.get_height() - CELL.y) / 2, CELL.x, CELL.y))
    b.rotation.y = {"front": 0.0, "side": PI * 0.5, "back": PI, "top": 0.0}[view]
    if view == "top":
        cam.size = 2.9
        cam.position = Vector3(0, 8, 0.001)
        cam.look_at(Vector3.ZERO, Vector3(0, 0, -1))
    else:
        cam.size = 3.4
        cam.position = Vector3(0, 1.5, 8)
        cam.look_at(Vector3(0, 1.35, 0), Vector3.UP)
    for i in 3:
        await process_frame
    await RenderingServer.frame_post_draw
    var img := root.get_texture().get_image()
    img.convert(Image.FORMAT_RGB8)
    return img.get_region(Rect2i((img.get_width() - CELL.x) / 2, (img.get_height() - CELL.y) / 2, CELL.x, CELL.y))

func _run() -> void:
    await process_frame
    Body = load("res://scripts/universal_body.gd")
    G = load("res://scripts/gear.gd")
    R = load("res://scripts/roster.gd")
    roster = R.new()
    root.size = Vector2i(640, 360)
    var env := WorldEnvironment.new()
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color(0.42, 0.44, 0.46)
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color(0.85, 0.87, 0.95)
    e.ambient_light_energy = 0.6
    env.environment = e
    root.add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-45, 30, 0)
    root.add_child(sun)
    cam = Camera3D.new()
    cam.projection = Camera3D.PROJECTION_ORTHOGONAL
    root.add_child(cam)
    cam.make_current()
    var tag := OS.get_environment("FIT_TAG")
    var set_name := OS.get_environment("FIT_SET")
    var only := OS.get_environment("FIT_CLASSES")
    var classes: Array = only.split(",") if only != "" else (R.CLASSES.keys() as Array)
    var cos := {"cos": {"hat": "wide_hat", "banner": "banner_blue", "dye": "red"},
            "acc": {"cloak": "guild_cloak", "amulet": "hearth_amulet", "ring": "nightwatch_ring", "gloves": "smith_gloves", "boots": "road_boots"}}
    var views: Array = ["front", "side", "back", "top"]
    var clips: Array = []
    if set_name == "walk":
        views = ["front", "side", "back", "top"]
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://renders/fit"))
    var per := 5
    for female in [false, true]:
        for page in ceili(classes.size() / float(per)):
            var rows: Array = classes.slice(page * per, page * per + per)
            var ncol := 6 if set_name == "tiers" else (5 if set_name == "close" else views.size())
            var sheet := Image.create(CELL.x * ncol, CELL.y * rows.size(), false, Image.FORMAT_RGB8)
            for r in rows.size():
                var cls := String(rows[r])
                for c in ncol:
                    var b: Node3D
                    if set_name == "tiers":
                        b = dress(cls, female, {"armour": c, "rank": 0})
                    elif set_name == "close":
                        b = dress(cls, female, [{"acc": {"amulet": "hearth_amulet"}}, {"acc": {"ring": "nightwatch_ring", "gloves": "smith_gloves"}},
                                {"species": "elf"}, {"species": "orc"}, {"species": "dwarf"}][c])
                    else:
                        b = dress(cls, female, cos if set_name == "cos" else {})
                    var ap: AnimationPlayer = b.get_node("AnimationPlayer")
                    var clip := "Idle"
                    var at := 0.5
                    if set_name == "walk":
                        clip = "Walking_A"
                        at = 0.35
                    elif set_name == "attack":
                        clip = {"ranger": "2H_Ranged_Shoot", "mage": "Spellcast_Shoot", "sage": "Spellcast_Raise", "cleric": "Spellcast_Raise",
                                "necromancer": "Spellcast_Long", "warlock": "Spellcast_Shoot", "druid": "Spellcast_Raise"}.get(cls, "1H_Melee_Attack_Chop")
                        at = 0.55
                    elif set_name == "crouch":
                        clip = "Sit_Floor_Idle"
                    ap.play(clip)
                    ap.seek(at, true)
                    ap.pause()
                    var img := await cell(b, "front" if set_name == "tiers" else ("close%d" % c if set_name == "close" else views[c]))
                    sheet.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(c * CELL.x, r * CELL.y))
                    b.free()
            sheet.save_png(ProjectSettings.globalize_path("res://renders/fit/%s_%s_%s_%d.png" % [tag, set_name, "f" if female else "m", page]))
    print("[FIT] done ", set_name, " ", classes.size())
    quit()
