extends Node
## Small talk. Neighbours who stand or walk near each other swap short lines in
## speech bubbles, in the voice of a personality drawn from their name (stable per
## person) and a nod to their trade. Only near the camera, only a couple of
## conversations at once, so the town talks without turning into noise.

const MAX_TALKS := 2
const TALK_R := 7.0
const GAP := [7.0, 14.0]

const OPENERS := {
    "gruff": ["Hmph. Another day.", "Watch where you walk.", "Prices are robbery.", "Don't stand in the road."],
    "cheerful": ["Fine morning, {o}!", "Bellmire thrives, {o}!", "Good to see you, {o}!", "Can you smell the baking?"],
    "gossip": ["Did you hear, {o}?", "I heard the guild is hiring.", "They say someone's been playing pranks.", "Something odd in the Shadow Guild lately."],
    "nervous": ["Did you hear that noise?", "Something crawled out of the scar again...", "I lock my door twice now.", "Is it safe out here?"],
    "dreamy": ["The clouds look like dragons.", "I dreamt of the sea.", "Someday I'll see the mountains.", "Do you hear the river singing?"],
}
const REPLIES := {
    "gruff": ["Aye.", "Not my problem.", "Hmph.", "Keep walking."],
    "cheerful": ["Ha! Indeed!", "Lovely, isn't it!", "Well said, {o}!", "Come by the market later!"],
    "gossip": ["No! Tell me more.", "I heard worse.", "Don't tell a soul.", "Shocking, truly."],
    "nervous": ["Oh dear.", "Please don't say that.", "I should go home.", "The guards will handle it."],
    "dreamy": ["How lovely.", "Mm, perhaps.", "I was thinking the same.", "Is that so?"],
}
const TRADE := {
    "farmer": ["The barley's coming in nicely.", "Rain would help the fields."],
    "miner": ["Ore's heavy this week.", "The deep seams are loud tonight."],
    "smith": ["Iron wants hammering, not talking.", "Bring me steel and I'll bring you a blade."],
    "baker": ["Bread's still warm!", "Flour's dear since the mill moved."],
    "lumberjack": ["Another tree down, another plank.", "The Ashwood is thick this year."],
    "guard": ["Quiet watch so far.", "Move along, citizen."],
    "healer": ["Mind your health.", "A tonic cures most things."],
    "fisher": ["Trout are biting.", "The river's generous today."],
    "merchant": ["Fair prices, fair deals!", "Coin makes the town turn."],
    "innkeeper": ["Rooms available - bunk, room, suite or loft.", "The ale's cold, the beds warm."],
}
const MOODS := ["gruff", "cheerful", "gossip", "nervous", "dreamy"]

var town: Node3D
var rng := RandomNumberGenerator.new()
var _t := 8.0
var _talks: Array = []        # [{a, b, step, t}]
var spoken := 0

func setup(t: Node3D) -> void:
    town = t
    rng.seed = 13579

func mood_of(p: Townsfolk) -> String:
    return MOODS[abs(hash(p.person_name)) % MOODS.size()]

func _line(pool: Array, other: String) -> String:
    return String(pool[rng.randi() % pool.size()]).replace("{o}", other)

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
        var mood := mood_of(speaker)
        var line := ""
        if step == 0:
            line = _line(OPENERS[mood], listener.person_name.get_slice(" ", 0))
        elif step == 1 and rng.randf() < 0.5 and (TRADE.has(String(speaker.role)) or LorePool.pick("npc_smalltalk", String(speaker.role), {}, "") != ""):
            line = LorePool.pick("npc_smalltalk", String(speaker.role), {}, "")
            if line == "":
                line = _line(TRADE[String(speaker.role)], "")
        else:
            line = _line(REPLIES[mood], listener.person_name.get_slice(" ", 0))
        speaker.say_once(line)
        spoken += 1
        tk["step"] = step + 1
        tk["t"] = rng.randf_range(2.6, 4.2)
        if tk["step"] >= rng.randi_range(3, 5):
            _talks.erase(tk)
    _t -= delta
    if _t > 0.0 or _talks.size() >= MAX_TALKS:
        return
    _t = rng.randf_range(GAP[0], GAP[1])
    var pool: Array = []
    for p in town.get("people"):
        if _ok(p) and not _busy(p) and not (p as Townsfolk).is_in_group("no_chat"):
            pool.append(p)
    if pool.size() < 2:
        return
    # a random body, then its nearest free neighbour within talking range
    var a2: Townsfolk = pool[rng.randi() % pool.size()]
    var best: Townsfolk = null
    var bd := TALK_R
    for q in pool:
        if q == a2:
            continue
        var d: float = (q as Node3D).global_position.distance_to(a2.global_position)
        if d < bd:
            bd = d
            best = q
    if best == null:
        return
    _talks.append({"a": a2, "b": best, "step": 0, "t": 0.2})
