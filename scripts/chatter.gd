extends Node
## Small talk. Neighbours who stand or walk near each other swap short lines in
## speech bubbles, in the voice of a personality drawn from their name (stable per
## person) and a nod to their trade. Only near the camera, only a couple of
## conversations at once, so the town talks without turning into noise.

const MAX_TALKS := 2
const TALK_R := 7.0
const GAP := [7.0, 14.0]

const MOODS := ["gruff", "cheerful", "gossip", "nervous", "dreamy"]
const QUIRKS := ["counter", "rain_hater", "boaster", "snacker", "collector", "worrier"]
const POOL := "chat_bubbles"         # data/lore_lines.json: hub and lore add lines there

var town: Node3D
var rng := RandomNumberGenerator.new()
var _t := 8.0
var _talks: Array = []        # [{a, b, step, t, len, rel}]
var spoken := 0
var _lists: Dictionary = {}   # likes_things / dislikes_things

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 13579

## Who someone is, worked out from their name alone: the same every boot, nothing saved.
static func personality(nm: String) -> Dictionary:
    var h: int = absi(hash(nm))
    return {"mood": MOODS[h % MOODS.size()], "quirk": QUIRKS[(h / 7) % QUIRKS.size()], "like": (h / 53) % 12, "dislike": (h / 701) % 12}

## "friend", "rival" or "" - the same pair always feels the same way about each other
static func relation(a: String, b: String) -> String:
    var k: int = absi(hash(a + "|" + b if a < b else b + "|" + a)) % 9
    return "friend" if k < 2 else ("rival" if k == 2 else "")

func mood_of(p: Townsfolk) -> String:
    return String(personality(p.person_name)["mood"])

func _list(key: String, i: int) -> String:
    if not _lists.has(key):
        var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
        var j = JSON.parse_string(f.get_as_text()) if f != null else null
        _lists[key] = ((j as Dictionary).get(POOL, {}) as Dictionary).get(key, []) if j is Dictionary else []
    var a: Array = _lists[key]
    return String(a[i % a.size()]) if not a.is_empty() else ""

func _pick(key: String, other: String = "", extra: Dictionary = {}) -> String:
    var tk := {"o": other}
    tk.merge(extra)
    return LorePool.pick(POOL, key, tk, "Hm.")

## something that really happened, short enough to repeat over a fence
func _news() -> String:
    var feed: Array = town.get("feed")
    var c: Array = []
    for i in range(feed.size() - 1, maxi(-1, feed.size() - 30), -1):
        var l := String(feed[i])
        if l.length() <= 80 and not l.begins_with("'") and not l.contains("\"") and not l.contains("!"):
            c.append(l)
    return String(c[rng.randi() % c.size()]) if not c.is_empty() else ""

## a stray on the road, the Harbinger about, or a wyrm on the square, close enough to see
func _danger(p: Node3D) -> bool:
    var at := p.global_position
    var dg = town.get("dragon_event")
    if dg != null and bool(dg.get("active")) and is_instance_valid(dg.get("dragon")) and (dg.get("dragon") as Node3D).global_position.distance_to(at) < 60.0:
        return true
    var st = town.get("strays_node")
    if st != null:
        for e in st.get("_live"):
            if is_instance_valid(e["node"]) and (e["node"] as Node3D).global_position.distance_to(at) < 30.0:
                return true
    var hb = town.get("harbinger_node")
    if hb != null and is_instance_valid(hb.get("who")) and hb.get("who") != p and String(hb.get("_state")) != "jailed" \
            and (hb.get("who") as Node3D).global_position.distance_to(at) < 14.0:
        return true
    return false

## the line `speaker` gives at this step of a talk with `listener`
func line_for(speaker: Townsfolk, listener: Townsfolk, step: int, rel: String) -> String:
    var other := listener.person_name.get_slice(" ", 0)
    if speaker is HeroBody:                    # a viewer's hero: a few words in the class voice, never as the viewer
        var h: Dictionary = (speaker as HeroBody).roster.get_hero((speaker as HeroBody).user_id)
        return _pick("hero_" + String(h.get("class", "knight")))
    var who := personality(speaker.person_name)
    var mood := String(who["mood"])
    if mood == "nervous" and _danger(speaker):
        return _pick("danger")
    if step == 0:
        if rel != "":
            return _pick(rel + "_open", other)
        if mood == "gossip":
            var n := _news()
            if n != "":
                return _pick("news", other, {"news": n})
        return _pick(mood + "_open", other)
    if rel != "" and step == 1:
        return _pick(rel + "_reply", other)
    var roll := rng.randf()
    var role := String(speaker.role)
    if roll < 0.28:
        var t := LorePool.pick("npc_smalltalk", role, {}, "")
        if t != "" and rng.randf() < 0.5:
            return t
        t = LorePool.pick(POOL, "trade_" + role, {}, "")
        if t != "":
            return t
    if roll < 0.42:
        return _pick("quirk_" + String(who["quirk"]))
    if roll < 0.50:
        var l := _pick("likes", "", {"l": _list("likes_things", int(who["like"]))})
        return l.left(1).to_upper() + l.substr(1)
    if roll < 0.57:
        var d := _pick("dislikes", "", {"d": _list("dislikes_things", int(who["dislike"]))})
        return d.left(1).to_upper() + d.substr(1)
    return _pick(mood + "_reply", other)

func _ok(p) -> bool:
    return is_instance_valid(p) and p is Townsfolk and (p as Townsfolk).visible and (p as Townsfolk).lod <= 1 \
        and not (p as Townsfolk).inside and (p as Townsfolk).shout_lines.is_empty() and not (p as Townsfolk)._dead_body

func _busy(p) -> bool:
    for tk in _talks:
        if tk["a"] == p or tk["b"] == p:
            return true
    return false

func _process(delta: float) -> void:
    if town == null:
        return
    for tk in _talks.duplicate():
        tk["t"] -= delta
        if tk["t"] > 0.0:
            continue
        var a = tk["a"]
        var b = tk["b"]
        if not _ok(a) or not _ok(b) or (a as Node3D).global_position.distance_to((b as Node3D).global_position) > TALK_R * 1.6:
            _talks.erase(tk)
            continue
        var step: int = tk["step"]
        var speaker: Townsfolk = a if step % 2 == 0 else b
        var listener: Townsfolk = b if step % 2 == 0 else a
        speaker.say_once(line_for(speaker, listener, step, String(tk["rel"])))
        spoken += 1
        tk["step"] = step + 1
        tk["t"] = rng.randf_range(3.4, 4.6)          # one bubble is read before the answer lands
        if tk["step"] >= int(tk["len"]):
            _talks.erase(tk)
    _t -= delta
    if _t > 0.0 or _talks.size() >= MAX_TALKS or bool(town.call("is_raid_on")):
        return
    _t = rng.randf_range(GAP[0], GAP[1])
    var pool: Array = []
    for p in town.get("people"):
        if _ok(p) and not _busy(p) and not (p as Townsfolk).is_in_group("no_chat"):
            pool.append(p)
    if pool.size() < 2:
        return
    # a random townsperson (heroes answer, they do not start it), then the nearest one free, friends and rivals first
    var starters := pool.filter(func(p): return not (p is HeroBody))
    if starters.is_empty():
        return
    var a2: Townsfolk = starters[rng.randi() % starters.size()]
    var best: Townsfolk = null
    var bd := TALK_R
    for q in pool:
        if q == a2:
            continue
        var d: float = (q as Node3D).global_position.distance_to(a2.global_position)
        if d < TALK_R and relation(a2.person_name, (q as Townsfolk).person_name) != "":
            d *= 0.5
        if d < bd:
            bd = d
            best = q
    if best == null:
        return
    _talks.append({"a": a2, "b": best, "step": 0, "t": 0.2, "len": rng.randi_range(2, 4),
        "rel": "" if best is HeroBody else relation(a2.person_name, best.person_name)})
