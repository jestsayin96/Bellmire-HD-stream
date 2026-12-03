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
    # Gold reward: base 10 + streak bonus (2 per streak day, capped at 50 bonus)
    var bonus := mini(streak * 2, 50)
    var gold: int = 10 + bonus
    h["daily_streak"] = streak
    h["daily_total"] = int(h.get("daily_total", 0)) + 1
    if streak > int(h.get("daily_best", 0)):
        h["daily_best"] = streak
    h["daily_last"] = today
    h["gold"] = int(h.get("gold", 0)) + gold
    r.changed.emit(user_id)
    return "Checked in! Day %d streak. +%d gold." % [streak, gold]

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
