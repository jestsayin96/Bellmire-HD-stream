class_name Daily
extends Node
## System 22: daily check-in, streak tracker, gold reward.

var town: Node

func setup(t: Node) -> void:
    town = t
    print("DAILY on: System 22 (daily check-in, streak tracker)")

func _roster() -> Roster:
    return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
    var r := _roster()
    if r == null:
        return {}
    return r.get_hero(user_id)

func checkin(user_id: String) -> String:
    var r := _roster()
    if r == null:
        return ""
    var h := _hero(user_id)
    if h.is_empty():
        return ""
    # UTC calendar day
    var utc := Time.get_datetime_dict_from_system(true)
    var today := "%04d-%02d-%02d" % [utc.year, utc.month, utc.day]
    var last: String = String(h.get("daily_last", ""))
    if last == today:
        return "Already checked in today. Come back tomorrow!"
    # Streak: +1 if last was yesterday, else reset to 1
    var streak: int = h.get("daily_streak", 0)
    if last == _yesterday(utc):
        streak += 1
    else:
        streak = 1
    h["daily_streak"] = streak
    h["daily_total"] = int(h.get("daily_total", 0)) + 1
    if streak > int(h.get("daily_best", 0)):
        h["daily_best"] = streak
    h["daily_last"] = today
    var res := roll_reward(r, h, streak, uid_rng)
    r.changed.emit(user_id)
    return "Checked in! Day %d streak. You rolled %d on d100 - %s" % [streak, int(res["roll"]), String(res["text"])]

var uid_rng := RandomNumberGenerator.new()

## B-06: the daily d100 against a streak-scaled loot table. Days 1-3 common, 4-9 uncommon, 10+ rare.
## Public so the selftest can pin the roll. Returns {roll, text}; the reward is already applied to `h`.
func roll_reward(r: Roster, h: Dictionary, streak: int, rng: RandomNumberGenerator, forced := 0) -> Dictionary:
    var roll := forced if forced > 0 else rng.randi_range(1, 100)
    var tier := 0 if streak <= 3 else (1 if streak <= 9 else 2)
    var text := ""
    var gold_lo: int = [5, 15, 50][tier]
    var gold_hi: int = [15, 40, 150][tier]
    var gold_cut: int = [40, 40, 35][tier]
    if roll <= gold_cut:
        var g := rng.randi_range(gold_lo, gold_hi)
        h["gold"] = int(h.get("gold", 0)) + g
        return {"roll": roll, "text": "%d gold." % g}
    if roll <= [70, 65, 60][tier]:
        # a draught (rare days: two)
        var keys: Array = []
        var ps: Dictionary = Roster.potions().get("potions", {})
        for k in ps:
            if int(ps[k].get("tier", 1)) <= maxi(1, Roster.town_tier) and (tier > 0 or int(ps[k].get("tier", 1)) <= 2):
                keys.append(String(k))
        if keys.is_empty():
            keys = ["mending"]
        var n := 2 if tier == 2 else 1
        var pk: String = keys[rng.randi() % keys.size()]
        r.add_brew(h, pk, n)
        var pn := String(Roster.potion(pk).get("name", "Mending draught")) if pk != "mending" else "Mending draught"
        return {"roll": roll, "text": "%s%s." % ["" if n == 1 else "2 x ", pn]}
    if roll <= [90, 85, 80][tier]:
        # a shelf good: cheap on common days, pricier higher up
        var ss: Dictionary = Economy.items_data().get("shop_stock", {})
        var pool: Array = []
        for k2 in ss:
            if not (ss[k2] is Dictionary):
                continue
            var c := int((ss[k2] as Dictionary).get("cost", 0))
            var lo: int = [1, 10, 40][tier]
            var hi: int = [8, 40, 120][tier]
            if c >= lo and c <= hi and int((ss[k2] as Dictionary).get("tier", 1)) <= maxi(1, Roster.town_tier):
                pool.append(String(k2))
        if not pool.is_empty():
            var gk: String = pool[rng.randi() % pool.size()]
            if not h.has("goods"):
                h["goods"] = {}
            h["goods"][gk] = int((h["goods"] as Dictionary).get(gk, 0)) + 1
            return {"roll": roll, "text": "%s." % String(ss[gk]["name"])}
    if roll <= [100, 100, 95][tier]:
        h["oil"] = int(h.get("oil", 0)) + (1 if tier == 0 else 2)
        return {"roll": roll, "text": "%d flask%s of lamp oil." % [1 if tier == 0 else 2, "" if tier == 0 else "s"]}
    # 96-100 on rare days: a piece of steel or a keepsake
    var top := mini(Roster.forged_max(Roster.WEAPONS), Roster.town_tier)
    if int(h.get("weapon", 0)) < top:
        h["weapon"] = int(h.get("weapon", 0)) + 1
        r._stamp(h)
        return {"roll": roll, "text": "a better blade - %s." % r.weapon_name(h)}
    var gg := rng.randi_range(120, 200)
    h["gold"] = int(h.get("gold", 0)) + gg
    return {"roll": roll, "text": "%d gold - a purse from an old patron." % gg}

static func _yesterday(utc: Dictionary) -> String:
    var y: int = utc.year
    var m: int = utc.month
    var d: int = utc.day - 1
    if d < 1:
        m -= 1
        if m < 1:
            m = 12
            y -= 1
        d = _days_in_month(y, m)
    return "%04d-%02d-%02d" % [y, m, d]

static func _days_in_month(y: int, m: int) -> int:
    match m:
        1, 3, 5, 7, 8, 10, 12:
            return 31
        4, 6, 9, 11:
            return 30
        2:
            if y % 4 == 0 and (y % 100 != 0 or y % 400 == 0):
                return 29
            return 28
    return 30
