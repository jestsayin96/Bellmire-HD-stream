class_name HeroBody
extends Townsfolk
## A viewer's hero walking Bellmire. Same KayKit body as the old game for the
## class (Roster.CLASSES model), gear at the bought tier (Gear.dress_hero with
## the old FAMILIES mesh + size/glow), guild rank worn as a sash
## (Lore.standing -> rank_of), name tag in the rank's colour. Walks errands set
## by chat: the forge/armoury, the docks, or the Delvers' Road to the scar.

var user_id := ""
var roster: Roster
var errand := ""
var _route_done: Callable
## SV-207-H: last raider centroid we mustered toward. Trigger a route
## refresh when the centroid has moved more than 15 m from this value, so
## heroes track the mob instead of a stale spot.
var _last_muster_centroid := Vector3.ZERO
## SV-208-C: fallback refresh timer. Forces a muster re-path every 2 s even
## if nothing else triggers, so a hero stuck on a failed path recovers.
var _muster_refresh_t := 0.0
## SV-208-C: per-raid [MUSTER-CMD] dedup. Compared against raids
## ._bits_summon_started_at so each new raid gets exactly one print per hero.
var _last_muster_cmd_raid_at := -1.0

func setup(r: Roster, uid: String) -> void:
    roster = r
    user_id = uid
    var h := r.get_hero(uid)
    var cls: Dictionary = Roster.CLASSES[h["class"]]
    model = String(cls["model"])
    person_name = String(h["name"])
    role = "hero"
    tint = Color(1, 1, 1)
    speed = float(cls["spd"]) * 1.5        # FIX-SPEED: ~2.5-3 m/s, inside the jog bands; 2.0x glided

func refresh() -> void:
    if _mdl == null or roster == null:
        return
    var h := roster.get_hero(user_id)
    var look := roster.weapon_look(h)
    var held := Gear.equip(_mdl, _adv(roster.weapon_mesh(h)), "handslot.r", "weapon", float(look["scale"]), float(look["glow"]))
    # D94: the named piece's own stuff (ember, cold-white, scar, dragontooth...) on top of the tier
    Gear.tint_piece(held, look.get("piece", {}))
    # D94b: and its own furniture (wrap, ribbons, stone, collars), so siblings sharing a mesh differ
    Gear.deco_piece(held, look.get("piece", {}))
    # rarity reads on the item itself: the named piece's own, else its tier's
    var piece: Dictionary = look.get("piece", {})
    preload("res://scripts/rarity.gd").dress(held, preload("res://scripts/rarity.gd").of_piece(piece, int(h.get("weapon", 0))))
    var off := _adv(roster.offhand_mesh(h))
    Gear.equip(_mdl, off, roster.offhand_bone(h), "offhand", Gear.offhand_scale(off))
    # the roster's own RANKS table (same guild roll as data/ranks.json)
    Gear.rank_trim(_mdl, Roster.RANKS.find(roster.rank_row(h)))

func _adv(f: String) -> String:
    if f == "":
        return ""
    return f if f.begins_with("res://") else Gear.ADV + f

var driven := false         # playable mode: a person moves this body, none of the hero's own thinking runs
var npc := false            # a town adventurer, not a viewer's hero
var fallen := false         # this body died; a re-rolled hero gets a new one

func _ready() -> void:
    super._ready()
    if _mdl:
        Gear.strip_props(_mdl)
        refresh()
    add_to_group("viewer_heroes")
    # the town's own adventurers: a bold silver name (viewers' heroes are gold), no ring.
    # Mr. E's rule: ONLY adventurers, notables, and shopkeepers get a floating name,
    # and when they do it is big and bold so it reads from the stream cam.
    # SV-210-E: single canonical label format "{display_name} the {class}".
    # Mr E's retest screenshot showed "JestSayin96 / Sayin96 / Duelist"
    # rendering 3 lines overlapping - the old "\n" split made a 2-line
    # label that layered badly over townsfolk's own 1-line _tag on
    # close zoom, and glow()'s outline fade smeared the top line further.
    # One-line "X the Y" reads clean at all pane sizes and is what the
    # directive specifies.  Still iterates get_children() with `c != _shout`
    # so a shout label (lazily created by Townsfolk) is never styled over.
    if npc:
        for c in get_children():
            if c is Label3D and c != _shout:
                var lb: Label3D = c
                lb.visibility_range_end = 0.0
                # FX-4: FX-3 only hid the viewer branch; the town's own adventurers (npc) are the
                # ones in the market screenshots. No floating names for them either.
                lb.visible = Townsfolk.show_names
                lb.modulate = Color(0.90, 0.92, 0.98)
                lb.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
                lb.outline_size = 16
                lb.font_size = 72
                lb.pixel_size = 0.011
                lb.position.y = 2.7
                var hh := roster.get_hero(user_id)
                var hh_cls := String(hh.get("class", "")).capitalize()
                lb.text = clamp_name(person_name) if hh_cls == "" else "%s the %s" % [clamp_name(person_name), hh_cls]
        return
    # viewers' heroes are what the stream watches: a BOLD gold name always shown,
    # their class under it, and a soft ring of light at their feet.
    # SV-210-E: explicitly skip _shout when styling the main name tag so
    # we don't rewrite a lazy shout label's text to the hero name.
    for c in get_children():
        if c is Label3D and c != _shout:
            var lb: Label3D = c
            lb.visibility_range_end = 0.0
            # FX-3 (Mr E): viewer heroes get NO floating nameplate - the DIRECTOR/BITS/SUBS/POINTS
            # panes say who is being watched. The node stays (eq_title follows it, the layout pass
            # skips hidden labels); KEY_N (Townsfolk.show_names) still forces them on for dev.
            lb.visible = Townsfolk.show_names
            lb.modulate = Color(1.0, 0.84, 0.35)
            lb.outline_modulate = Color(0.0, 0.0, 0.0, 1.0)
            lb.outline_size = 18
            lb.font_size = 80
            lb.pixel_size = 0.012
            lb.position.y = 2.7
            var h := roster.get_hero(user_id)
            var h_cls := String(h.get("class", "")).capitalize()
            lb.text = clamp_name(person_name) if h_cls == "" else "%s the %s" % [clamp_name(person_name), h_cls]
    if get_node_or_null("SelectRing") == null:
        add_child(Townsfolk.make_ring(0.68, Color(1.0, 0.82, 0.3)))

## walk somewhere along the streets; call `then` on arrival
func go(dest: Vector3, why: String, then: Callable = Callable()) -> void:
    if driven:
        return
    errand = why
    stay = false
    if inside:                  # sent out from indoors: step out, or the walk is made unseen
        inside = false
        visible = true
    stops = []
    _route = town.call("route", global_position, dest)
    _enter_at = Vector3.ZERO
    _wait = 99999.0
    _idle_t = 99999.0          # no idle wander while on an errand
    _route_done = then

## idle wander: heroes with no errand stroll near where they stand, so they
## look alive instead of standing statue-still on the square.
var _idle_t := 0.0             # seconds until next idle stroll
var _idle_home := Vector3.ZERO # the spot they were first placed (wander centre)

func _physics_process(delta: float) -> void:
    if driven:
        return
    # SV-205-I / SV-207-H: force-RTB during a bits_summon raid.
    # SV-205-I set every hero's muster destination to centroid - 10 m (same
    # coord for all heroes) and only refreshed when errand != "muster", so
    # they stacked at one spot and never updated when the mob moved - live
    # retest's "MUSTER timed out dists=[209, 278, 278, 204, 205, ...]" came
    # from here. SV-207 rebuild:
    #   * per-hero random offset (-6..+6 m x/z), seeded from user_id so the
    #     same hero always lands in the same relative slot (no stacking)
    #   * refresh when the centroid has moved >15 m from last snapshot OR
    #     when errand != "muster" (still catches delve/work/scout overrides)
    #   * ALWAYS overrides delve-queue / work / scout / errand, never
    #     leaves a hero on their old errand while the town burns
    # Mr E 15 Dec: nothing pulls a hero out of the dungeon (delve floors sit far below the valley)
    if not npc and town != null and global_position.y > -100.0:
        var raids_node = town.get("raids")
        if raids_node != null and bool(raids_node.get("_bits_summon_active")) \
                and raids_node.has_method("_raider_centroid"):
            var c: Vector3 = raids_node.call("_raider_centroid")
            if c != Vector3.ZERO:
                var to_c := Vector3(c.x - global_position.x, 0.0, c.z - global_position.z)
                # SV-208-C: broader pivot gate. SV-207 §H gated refresh on
                # (errand != "muster") OR (centroid moved > 15 m). Live
                # retest showed only 2 of 8 heroes bound to raiders - the
                # 15 m threshold never fires for a stationary Jestiny, and
                # heroes that got stuck in a failed path kept errand =
                # "muster" with an empty route forever. New gate fires when
                # the hero is > 30 m from the centroid AND any of:
                #   * errand != "muster" (first pivot from work/scout/delve)
                #   * _route.is_empty() (previous path finished or failed)
                #   * centroid moved > 15 m (Jestiny or the host shifted)
                #   * _muster_refresh_t <= 0 (fallback: force re-path every
                #     2 s to recover from a stuck route)
                var moved := _last_muster_centroid == Vector3.ZERO \
                        or Vector2(c.x - _last_muster_centroid.x, c.z - _last_muster_centroid.z).length() > 15.0
                _muster_refresh_t = maxf(0.0, _muster_refresh_t - delta)
                var _needs_refresh := errand != "muster" \
                        or _route.is_empty() \
                        or moved \
                        or _muster_refresh_t <= 0.0
                if to_c.length() > 30.0 and _needs_refresh:
                    _last_muster_centroid = c
                    _muster_refresh_t = 2.0
                    # SV-207-H: uid-seeded rng gives this hero a fixed slot
                    # around the centroid - -6..+6 m in both x and z, which
                    # makes a ~12 m square around the mob where 8 heroes fit
                    # without stacking. Stop 10 m shy on the approach line
                    # so SV-204-2's 180 m raider target-search still sweeps
                    # them up as they arrive.
                    var seed_i := user_id.hash() if user_id != "" else randi()
                    var rng := RandomNumberGenerator.new()
                    rng.seed = int(seed_i)
                    var offx := rng.randf_range(-6.0, 6.0)
                    var offz := rng.randf_range(-6.0, 6.0)
                    var approach := c - to_c.normalized() * 10.0
                    var dest := approach + Vector3(offx, 0.0, offz)
                    dest.y = float(town.call("height_at", dest.x, dest.z))
                    # SV-210-G: muster destination validation. Mr E's retest
                    # showed a hero clipping INSIDE a building roof - the
                    # centroid - 10 m + random offset landed inside a
                    # footprint. Use town's is_inside_building helper (new
                    # in SV-210) to detect, then keep_walkable to nudge the
                    # point out via the existing solid_at machinery. If
                    # that still fails (two overlapping rects), fall back
                    # to a 15 m pullback along the approach line.
                    var _orig_dest := dest
                    var _nudged := false
                    if town.has_method("is_inside_building") and bool(town.call("is_inside_building", dest)):
                        if town.has_method("keep_walkable"):
                            dest = town.call("keep_walkable", dest)
                            _nudged = true
                        if bool(town.call("is_inside_building", dest)):
                            # Fallback: 15 m pullback along the approach line,
                            # which usually lands in open street further from
                            # the mob than the default 10 m but still close
                            # enough for the 180 m target search to grab us.
                            var _back := c - to_c.normalized() * 15.0
                            dest = Vector3(_back.x + offx, 0.0, _back.z + offz)
                            dest.y = float(town.call("height_at", dest.x, dest.z))
                            _nudged = true
                        if _nudged:
                            print("[MUSTER-DEST] ", person_name, " nudged from=(",
                                    "%.0f" % _orig_dest.x, ",", "%.0f" % _orig_dest.z,
                                    ") to=(", "%.0f" % dest.x, ",", "%.0f" % dest.z, ")")
                    # SV-208-C: [MUSTER-CMD] instrumentation. Fires once per
                    # hero per raid (keyed on _last_muster_cmd_raid_at) so
                    # Mr E can confirm all 8 heroes receive the pivot. If
                    # the log shows < 6 prints, this gate is still dark.
                    var _raid_t := float(raids_node.get("_bits_summon_started_at"))
                    if _last_muster_cmd_raid_at != _raid_t:
                        _last_muster_cmd_raid_at = _raid_t
                        print("[MUSTER-CMD] hero=", person_name,
                                " uid=", user_id,
                                " from=", errand,
                                " to=(", "%.0f" % dest.x, ",", "%.0f" % dest.z, ")",
                                " centroid_dist=", "%.0f" % to_c.length(), "m")
                    go(dest, "muster")
    var had := not _route.is_empty()
    super._physics_process(delta)
    if had and _route.is_empty() and (not npc or errand != ""):
        stay = true
        errand = ""
        # an errand parks the idle clock for a day; arrived, it runs again (heroes sat indoors 14 minutes)
        if _idle_t > 600.0:
            _idle_t = randf_range(25.0, 60.0)
        if _route_done.is_valid():
            var cb := _route_done
            _route_done = Callable()
            cb.call()
    # idle wander: no errand, posted, route empty -> stroll nearby
    if stay and errand == "" and _route.is_empty() and town != null:
        _idle_t -= delta
        if _idle_t <= 0.0:
            if inside:          # out of the door first, or the stroll is walked unseen
                inside = false
                visible = true
            _idle_wander()
    # D63.4: a hero in town during a festival is IN it - joins the crowd (via the
    # idle wander, centred on the square) and toasts, cheers and dances there
    if stay and errand == "" and _route.is_empty() and _in_festival():
        # a hero across town does not wait out a whole idle beat to go and join it
        if not npc and _idle_t > 0.6 and _fest_c() != Vector3.ZERO \
                and Vector2(global_position.x - _fest_c().x, global_position.z - _fest_c().z).length() > 14.0:
            _idle_t = 0.5
        _hfest_t -= delta
        if _hfest_t <= 0.0:
            _hfest_t = randf_range(3.0, 7.0)
            var near: bool = Vector2(global_position.x - _fest_c().x, global_position.z - _fest_c().z).length() < 14.0
            if near and _anim != null:
                Rig.play(_anim, HERO_FEST[randi() % HERO_FEST.size()])
                fest_acts += 1

const HERO_FEST := ["Cheer", "Use_Item", "Spellcast_Raise", "Jump_Full_Short", "Cheer"]
var _hfest_t := randf_range(1.0, 4.0)
static var fest_acts := 0       # tools/_d63_fest.gd
static var fest_joins := 0

func _in_festival() -> bool:
    return is_instance_valid(town) and town.has_method("is_festival") and bool(town.call("is_festival")) \
        and town.has_method("keep_walkable")

func _fest_c() -> Vector3:
    var fp = town.get("festival_at")
    return fp if fp is Vector3 else Vector3.ZERO

## a hero with somewhere to be runs; one idling about the town walks
func _step_v() -> float:
    var v := speed * pace * _flee_k
    if _flee_k <= 1.0 and errand == "" and (_route.is_empty() or global_position.distance_to(_route.back()) < 18.0):
        return minf(v, WALK_V)
    return maxf(v, RUN_V)

func _idle_wander() -> void:
    _idle_t = randf_range(8.0, 18.0)
    # idle wander is a TOWN behaviour (town.keep_walkable / route); a delving
    # hero's "town" is the Delve, which has neither - the delve drives its own
    # movement, so skip wander there instead of calling a method it lacks.
    if not is_instance_valid(town) or not town.has_method("keep_walkable"):
        return
    if _idle_home == Vector3.ZERO:
        _idle_home = global_position
    # pick a point 2-6 m from our home spot, on the navmesh
    var angle := randf() * TAU
    var dist := randf_range(2.0, 6.0)
    var centre := _idle_home
    if _in_festival() and _fest_c() != Vector3.ZERO and not npc:
        centre = _fest_c()                 # D63.4: the festival is where a hero idles now
        dist = randf_range(4.5, 10.0)
        if Vector2(global_position.x - centre.x, global_position.z - centre.z).length() > 14.0:
            fest_joins += 1
    # Mr E 15 Dec: heroes stood in the square all day. Now and then an idle hero takes itself off to another
    # corner of the town (the inn, the forge, the gate, the well, the quiet far end of the square) and lingers there,
    # so the crowd thins and the town looks lived in. Not during a festival, and not for the NPC bodies.
    if not npc and not _in_festival() and town.has_method("director_pos") and randf() < 0.3:
        var spots := ["inn", "forge", "well", "square", "square", "square", "gate"]
        var pick: String = spots[randi() % spots.size()]
        var base: Vector3 = town.call("director_pos", pick)
        var mkt: Vector3 = town.call("director_pos", "square")
        # only haunts within a short stroll of the square: no marches to the far gate
        if base != Vector3.ZERO and Vector2(base.x - mkt.x, base.z - mkt.z).length() < 75.0:
            var ang2 := randf() * TAU
            var off := 3.0 + randf() * 3.5
            var far := base + Vector3(cos(ang2), 0.0, sin(ang2)) * off
            far = town.call("keep_walkable", far) as Vector3
            var r2: Array = town.call("route", global_position, far)
            if not r2.is_empty():
                _idle_home = far            # hang about there: the next strolls centre on the new spot
                _idle_t = randf_range(20.0, 45.0)
                stay = false
                _route = r2
                _enter_at = Vector3.ZERO
                _route_done = Callable()
                return
    var dest := centre + Vector3(cos(angle), 0.0, sin(angle)) * dist
    dest = town.call("keep_walkable", dest) as Vector3
    var r: Array = town.call("route", global_position, dest)
    if r.is_empty():
        return   # nowhere to go; try again next tick
    stay = false
    _route = r
    _enter_at = Vector3.ZERO
    _route_done = Callable()

## underground the camera sits close and a party packs into corridors:
## one small line per hero so the fight stays readable. Off again in town.
func compact(on: bool) -> void:
    _compact = on
    var hh := roster.get_hero(user_id) if roster else {}
    for c in get_children():
        if c is Label3D and c != _shout:
            var lb: Label3D = c
            lb.font_size = 40 if on else 72
            lb.outline_size = 10 if on else lb.outline_size
            lb.position.y = 2.3 if on else 2.7
            # SV-210-E: one-line "X the Y" to match _ready. In compact mode
            # (dungeon) the name alone is enough.
            var _cls := String(hh.get("class", "")).capitalize() if not hh.is_empty() else ""
            lb.text = clamp_name(person_name) if on or _cls == "" else "%s the %s" % [clamp_name(person_name), _cls]

## ---- crowding: when a party bunches up the Name/Class pairs piled into one
## unreadable block. In a crowd each hero shows just their name, lifted by
## their place in the group, so every name stays legible.
var _crowd_t := randf() * 0.25
var _crowded := false
var _compact := false

func _process(delta: float) -> void:
    _gait_step(delta)            # D17b (Townsfolk._process is overridden here)
    if not visible:
        return
    if is_inside_tree():
        HeroBody._layout_names(get_tree(), get_viewport().get_camera_3d())
    _crowd_t -= delta
    if _crowd_t > 0.0:
        return
    _crowd_t = 0.25
    var near: Array = []
    for o in get_tree().get_nodes_in_group("viewer_heroes"):
        if o == self or not (o as Node3D).visible:
            continue
        var d := Vector2(global_position.x - (o as Node3D).global_position.x, global_position.z - (o as Node3D).global_position.z).length()
        if d < 3.5:
            near.append(o)
    var crowded := not near.is_empty()
    var h := roster.get_hero(user_id) if roster else {}
    if fallen or (not h.is_empty() and not bool(h.get("alive", true))):
        # the fallen keep no name tag - the next hero they raise gets it
        for c in get_children():
            if c is Label3D:
                (c as Label3D).visible = false
        remove_from_group("viewer_heroes")
        return
    for c in get_children():
        if c is Label3D and c != _shout:
            var lb: Label3D = c
            lb.position.y = 2.3 if _compact else (2.6 if npc else 2.7)
            lb.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
            lb.no_depth_test = true          # a name is never lost behind a wall
            lb.render_priority = 11
            if not _compact:
                lb.font_size = (48 if crowded else 60) if npc else (56 if crowded else 72)
            # a crowd, or underground: the name alone, one line each
            # SV-210-E: single-line "X the Y" format when not crowded
            # (matches _ready + compact()).
            var _cls2 := String(h.get("class", "")).capitalize() if not h.is_empty() else ""
            var want := clamp_name(person_name) if (crowded or _compact or _cls2 == "") else "%s the %s" % [clamp_name(person_name), _cls2]
            if lb.text != want:
                lb.text = want
    _crowded = crowded

## FX-2: viewer display names are unbounded (a 40-char repeated-katakana name and
## a 60-char Mozart name spanned half the screen). Nameplates show at most
## NAME_MAX characters with an ellipsis; the full name stays in person_name for
## the unit frame / roster.
const NAME_MAX := 18
## FX-15 B: the one name-clamp helper every pane routes through. String.length() counts characters,
## not bytes, so Cyrillic / Japanese names count one each.
static func display_name(raw: String, max_chars := 20) -> String:
    if raw.length() <= max_chars:
        return raw
    return raw.substr(0, max_chars - 1) + "…"

## any run of non-space characters longer than max_chars (a viewer name inside a feed / card line) is clamped
static func clamp_tokens(text: String, max_chars := 24) -> String:
    var parts := text.split(" ", true)
    var changed := false
    for i in range(parts.size()):
        if parts[i].length() > max_chars:
            parts[i] = display_name(parts[i], max_chars)
            changed = true
    return " ".join(parts) if changed else text

static func clamp_name(s: String) -> String:
    if s.length() <= NAME_MAX:
        return s
    return s.substr(0, NAME_MAX - 1) + "…"

func _name_label() -> Label3D:
    for c in get_children():
        if c is Label3D and c != _shout:
            return c
    return null

static var _laid_frame := -1

## L18: a viewer's name glows for GLOW_S seconds after any chat command - brighter,
## a teal halo pulsing and fading out, a touch bigger. Returns the size factor.
const GLOW_S := 5.0
static func glow(lb: Label3D, ago: float) -> float:
    if not lb.has_meta("om0"):
        lb.set_meta("om0", lb.outline_modulate)
        lb.set_meta("mod0", lb.modulate)
        lb.set_meta("os0", lb.outline_size)
    if ago >= GLOW_S:
        if lb.has_meta("glowing"):
            lb.remove_meta("glowing")
            lb.outline_modulate = lb.get_meta("om0")
            lb.modulate = lb.get_meta("mod0")
            lb.outline_size = int(lb.get_meta("os0"))
        return 1.0
    lb.set_meta("glowing", true)
    # full for the first 3 s, then fading out over the last 2
    var fade := clampf((GLOW_S - ago) / 2.0, 0.0, 1.0)
    var pulse := 0.5 + 0.5 * sin(ago * 7.0)
    lb.modulate = (lb.get_meta("mod0") as Color).lerp(Color(1.0, 1.0, 0.92), 0.85 * fade)
    lb.outline_modulate = (lb.get_meta("om0") as Color).lerp(Color(0.25, 0.95, 0.90, 1.0), fade * (0.7 + 0.3 * pulse))
    lb.outline_size = int(lb.get_meta("os0")) + int(round(14.0 * fade * (0.6 + 0.4 * pulse)))
    return 1.0 + 0.2 * fade

## HD: every hero's name laid out ON SCREEN in one pass: lowest on screen
## first, each lifted just enough to clear the names already placed. Done per
## frame for all heroes together so neighbours never disagree.
static func _layout_names(tree: SceneTree, cam: Camera3D) -> void:
    var fr := Engine.get_process_frames()
    if fr == _laid_frame or cam == null:
        return
    _laid_frame = fr
    var quarter := Spotlight.mode == "grid"
    var items: Array = []
    for o in tree.get_nodes_in_group("viewer_heroes"):
        var hb := o as HeroBody
        if hb == null or not hb.visible or not hb.is_inside_tree():
            continue
        var lb := hb._name_label()
        if lb == null or not lb.visible:
            continue
        var anchor := hb.global_position + Vector3(0, lb.position.y, 0)
        # HD: up close a name grew to fill the screen; shrink it with nearness
        # (down to 40% when the camera is on top of it). L15 (laptop, stream
        # readability): and grow it with distance past 16 m, up to 3x, so a
        # name stays readable on a phone from the high stream camera.
        if not lb.has_meta("px0"):
            lb.set_meta("px0", lb.pixel_size)
        var cd := cam.global_position.distance_to(anchor)
        # L21: the heroes' names are laid out on the DIRECTOR's screen - the director pane copies
        # this camera, so the layout holds there; the lane panes never draw these tags (they
        # show their own hero's tag, HudDock / Spotlight). In the 2x2 the director pane is a
        # quarter of the screen: names half again bigger, and a name with no room is hidden.
        lb.pixel_size = float(lb.get_meta("px0")) * clampf(cd / 16.0, 0.4, 3.0) * (1.5 if quarter else 1.0)
        if not hb.npc:
            lb.pixel_size *= HeroBody.glow(lb, ChatCmd.since_cmd(hb.user_id))
        lb.transparency = 0.0
        if cam.is_position_behind(anchor):
            lb.offset.y = 0.0
            continue
        var sp := cam.unproject_position(anchor)
        var line_w := float(lb.font_size) * lb.pixel_size * 1.15
        var up := cam.unproject_position(anchor + cam.global_transform.basis.y * line_w)
        var lh := maxf(absf(sp.y - up.y), 4.0)
        var lines := lb.text.count("\n") + 1
        var longest := 0
        for part in lb.text.split("\n"):
            longest = maxi(longest, part.length())
        items.append([sp, lh, float(longest) * lh * 0.56 + lh * 0.4, float(lines) * lh, lb])
    items.sort_custom(func(a, b) -> bool: return (a[0] as Vector2).y > (b[0] as Vector2).y)
    var placed: Array = []          # [x centre, half w, top y, bottom y]
    for it in items:
        var sp: Vector2 = it[0]
        var lh: float = it[1]
        var hw: float = float(it[2]) * 0.5
        var bh: float = it[3]
        var lift := 0.0
        var tries := 0
        while tries < 40:
            var bot := sp.y - lift
            var top := bot - bh
            var hit := -1.0
            for q in placed:
                if absf(float(q[0]) - sp.x) < hw + float(q[1]) and top < float(q[3]) and bot > float(q[2]):
                    hit = maxf(hit, bot - float(q[2]))      # how far to rise to clear it
            if hit < 0.0:
                break
            lift += hit + lh * 0.12
            tries += 1
        var lbl: Label3D = it[4]
        if quarter and (tries >= 40 or lift > bh * 1.6):
            lbl.transparency = 1.0          # no room in a quarter pane: hidden, not stacked into a tower
            continue
        placed.append([sp.x, hw, sp.y - lift - bh, sp.y - lift])
        lbl.offset.y = lift / lh * float(lbl.font_size) * 1.15
