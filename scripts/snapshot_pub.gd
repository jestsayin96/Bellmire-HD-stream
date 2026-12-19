class_name SnapshotPublisher
extends Node
## W1a: the viewer hub's data. Every EVERY seconds (15) ONE row of the Supabase table public.snapshot
## (id = 1) is overwritten with a jsonb blob: the town, the guild roll, the fallen, every
## hero's sheet / inventory / gear and the command list (data/commands.json). One row,
## upserted - the table never grows and nothing has to be cleaned up.
##  - The SERVICE ROLE key lives in user://supabase.json  {"url": ..., "service_key": ...}
##    beside the Twitch tokens, NEVER in the repo. No file (or no key) = publish is off,
##    quietly; the game runs the same without it.
##  - Fire and forget: HTTPRequest on its own thread (use_threads), one request in flight
##    at most, the answer read from a signal. A frame never waits on the network, and a
##    failure only waits for the next beat.
##  - Supabase refuses a secret key from anything that looks like a browser ("Forbidden
##    use of secret API key in browser"), so the request carries User-Agent: BellmireHD/1.0.
## Starts in play only (town.gd), like TwitchEventSub. Tests drive build_payload() / publish().

signal published(code: int)

const KEY_FILE := "user://supabase.json"
const TABLE_PATH := "/rest/v1/snapshot?on_conflict=id"
const EVERY := 15.0                 # S168: 60 -> 15 s (team lead 23:58 row) - the hub's 15-30 s promise
const FIRST := 20.0                 # first beat after start: the roster and town are up
const TIMEOUT := 20.0
const USER_AGENT := "BellmireHD/1.0"
const ROLL_MAX := 50
const FALLEN_MAX := 50
## the Chronicle for the hub: the last CHRON_MAX lines of town.feed, newest first, each
## {t, s, at}. town.feed is append-only plain text, so the publisher keeps its own
## stamps: a line's "at" is when the publisher first saw it (scanned every second;
## lines already in the feed at start share the start time).
const CHRON_MAX := 50
# FX bug fix: prestige tier order used by the nested h.prestige object
# (hub paintPrestige expects an object with rank/rank_name/next_name).
const PRESTIGE_TIER_ORDER: Array[String] = ["newcomer", "proven", "veteran", "elite", "legend"]
const WHO_MAX := 4                  # D60: heroes named on one Chronicle row
const LINE_MAX := 200
const CHRON_TYPES := ["death", "raid", "loot", "delve", "town", "lore", "fight"]
## D57 - THE SATCHEL (hub H11). What the counter would pay a viewer for what their
## hero carries. The price curve is the counter's own, NOT a second opinion: the
## on-stream sell sheet (leaderboard_panel.gd Satchel.SELL_BACK) pays 0.4 of an
## item's buy cost, so the hub quotes the same number and the two can never disagree.
## `sell` is PER UNIT - the hub multiplies by qty itself.
const SELL_BACK := 0.4
## D59: v4 = the H20 sheet fields (initiative, speed, gear by slot, status, per-hero
## last_seen + events). Additive over v3. The hub's KNOWN_V took "4" in H23 (c19608c), so
## v4 ships. NEVER bump this past what web/app.js KNOWN_V accepts - the hub refuses an
## unknown number outright ("the page needs an update" instead of a town).
## H29.6: v5 = the shelves (shops[].stock), the caravan and the open orders, read from
## data/items.json (trade_stock / shop_stock / stock_retirement / caravan_manifests /
## trader_cargo). The hub's KNOWN_V took "5" in H29, so v5 ships. Additive over v4.
const PAYLOAD_V := 5
const SHELF_MAX := 60               # goods per shelf (the hub stops reading at 80)
const ORDERS_MAX := 40
const SATCHEL_MAX := 40             # the hub stops reading rows at 40
const NAME_MAX := 25                # W1a: every published name is capped here
## kind -> the hub's icon map (web/app.js SATCHEL_ICON). Only these words are sent;
## the kind SELECTS a whitelisted glyph on the hub and is never written into its DOM.
const SATCHEL_KINDS := ["weapon", "armour", "potion", "oil", "gold", "trinket", "loot", "gem"]

## first match wins, in this order (a delve's homecoming counts its gold and a trap's
## damage is the delve's, so those come before "loot" / "fight"; plain floor news after)
const CHRON_RULES := [
    # B-22: "the fallen" removed — too broad, matched townsfolk flavor lines on Day 1 and produced a false "1 death" lead
    ["death", ["is killed", "killed by", "cut down", "falls on floor", "fell on floor", "keeps them all", "no one comes home",
               "slain", "laid to rest", "is buried", "burial", "!reroll", "perishes"]],
    ["raid", ["raider", "bandit", "raid", "boil out of", "the gates hold", "is burning", "mounted watch",
              "rides out", "torch", "rebuilt", "rebuild", "breach", "the attack"]],
    ["town", ["town level", "bellmire grows", "grows into", "falls back to", "souls live", "begins  ", "begins -",
              " begins", "settles", "sworn into", "takes the oath", "rises as", "reaches level", "joins the guild",
              "guild place", "market hall", "stables", "bathhouse", "mage tower", "the wall"]],
    ["delve", ["come home", "comes home", "descend", "sets out for", "the dungeon mouth", "trap", "steps on",
               "perception", "wild magic", "scar answers", "hands back", "lamp"]],
    ["loot", ["gold", "forge", "loot", "hoard", "treasury", "coffer", "wages", "caravan", "buys", "sells",
              "finds a", "salvaged", "turns up", "commissions", "brew", "drinks", "armour", "a vial"]],
    ["fight", ["rolls a 20", "falls to", "damage", "save", "goes down", "claws back", "enraged", "reels",
               "is gone", "comes round", "senseless", "stands back up", "initiative", "strikes", "hits ",
               "misses", "swings", "wounds", "fight", "kills"]],
    ["delve", ["floor", "the dungeon", "the dark below", " oil", "flask", "the party"]],
    ["lore", ["somewhere", "something", "the scar", "sings", "preach", "chapel", "tavern", "hammer", "the bell", "a bell",
              "remember", "the valley", "legend", "whisper", "they say", "song", "story", "old ", "dark"]],
]

var town: Node                      # roster, economy
var key_file := KEY_FILE            # tests point this elsewhere
var enabled := false
var url := ""
var _key := ""
var _hb_bytes := 0
var dry := false                    # FX-19: test runs - build the payload, publish locally, send nothing
var _commands: Dictionary = {}
var _t := FIRST
var _busy := false
var _http: HTTPRequest = null
var last_code := 0
var last_note := ""
var sent := 0
var failed := 0
var last_bytes := 0
var last_build_ms := 0.0
var _warned := {}
var _chron: Array = []              # {t, s, at}, OLDEST first (the payload reverses it)
var _feed_seen := -1                # how many lines of town.feed are already stamped
var _scan_t := 0.0
static var _strip_re: RegEx = null

func setup(t: Node) -> void:
    town = t
    _commands = _load_commands()
    _load_key()
    if enabled:
        _load_mem()
    if not enabled:
        print("SNAPSHOT off: no service key in %s - the hub will not update" % key_file)
        return
    _http = HTTPRequest.new()
    _http.name = "SnapshotHTTP"
    _http.use_threads = true
    _http.timeout = TIMEOUT
    add_child(_http)
    _http.request_completed.connect(_on_done)
    print("SNAPSHOT on: %s every %d s" % [url, int(EVERY)])

func _load_key() -> void:
    enabled = false
    if not FileAccess.file_exists(key_file):
        return
    var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(key_file))
    if typeof(j) != TYPE_DICTIONARY:
        return
    url = String(j.get("url", "")).strip_edges().trim_suffix("/")
    _key = String(j.get("service_key", "")).strip_edges()
    enabled = url.begins_with("https://") and _key != ""

func _load_commands() -> Dictionary:
    var f := FileAccess.open("res://data/commands.json", FileAccess.READ)
    if f == null:
        return {}
    var j: Variant = JSON.parse_string(f.get_as_text())
    if typeof(j) != TYPE_DICTIONARY:
        return {}
    return {"order": j.get("order", []), "commands": j.get("commands", {})}

func _process(delta: float) -> void:
    if not enabled:
        return
    _scan_t -= delta
    if _scan_t <= 0.0:
        _scan_t = 1.0
        scan_feed()
    _hero_scan_t -= delta
    if _hero_scan_t <= 0.0:
        _hero_scan_t = 1.0
        scan_heroes()
    _t -= delta
    if _t <= 0.0:
        _t = EVERY
        publish()

# ---------------------------------------------------------------- the blob

## Everything the hub shows. Plain JSON types only. Twitch user ids are left out:
## the hub needs names, not ids.
func _stream_block() -> Dictionary:
    var es: Node = town.get_node_or_null("TwitchEventSub") if town else null
    if es == null:
        return {"live": false, "link": {"state": "off"}}
    var b := {"live": bool(es.get("stream_live")), "started_at": String(es.get("stream_started_at")),
            "title": String(es.get("stream_title")), "game": String(es.get("stream_game"))}
    if es.has_method("link_data"):
        b["link"] = es.link_data()      # FX-46: the hub header's Twitch link note
    return b

func build_payload() -> Dictionary:
    var t0 := Time.get_ticks_usec()
    var r: Roster = town.get("roster") if town else null
    var e: Economy = town.get("economy") if town else null
    var out := {
        "v": PAYLOAD_V,         # see PAYLOAD_V (v4 the H20 sheet, v3 the Satchel, v2 `parties`)
        "game": "Bellmire HD",
        "generated_at": Time.get_datetime_string_from_system(true) + "Z",
        "town": _town_block(e),
        "stream": _stream_block(),             # FX-6 D
        "guild_roll": [],
        "fallen": [],
        "heroes": [],
        "commands": _commands,
        "parties": _parties(),
        "chronicle": chronicle(),
        "rolls": _rolls(),
        "laws_in_effect": _laws_in_effect(),   # SV-180-F-C: live laws for the hub
        "shops": [],
        "caravan": _caravan_block(),
        "orders": _orders(),
        "bags": [],
    }
    # FX bug prep: paintPrestige's "This season" section reads last.payload.season
    # with {number, ended, ends}. Not published — section was always blank.
    # Emit it here so once FU fixes paintPrestige (reads last.season, not
    # last.payload.season), the section populates.
    var _sn_top: Node = town.get_node("Season") if town and town.has_node("Season") else null
    if _sn_top:
        var _tr: int = int(_sn_top.time_remaining())
        var _ends_str: String = ""
        if _tr > 86400:
            _ends_str = "%d days" % (_tr / 86400)
        elif _tr > 3600:
            _ends_str = "%d hours" % (_tr / 3600)
        elif _tr > 0:
            _ends_str = "%d minutes" % maxi(1, _tr / 60)
        out["season"] = {
            "number": _sn_top.current_season(),
            "ended": _tr <= 0,
            "ends": _ends_str,
        }
    else:
        out["season"] = {"number": 0, "ended": true, "ends": ""}
    # H29.6: the hub reads p.shops at the TOP of the payload (web/app.js renderShops); the
    # town block's copy stays for anything that already reads it there.
    out["shops"] = (out["town"] as Dictionary).get("shops", [])
    if r:
        out["guild_roll"] = r.leaderboard("standing", ROLL_MAX)
        var dead: Array = []
        for f: Dictionary in r.fallen.slice(0, FALLEN_MAX):
            dead.append({"name": f.get("name", "?"), "class": f.get("class", ""),
                "level": int(f.get("level", 1)), "deepest": int(f.get("deepest", 0)),
                "kills": int(f.get("kills", 0)), "killed_by": String(f.get("killed_by", "")),
                "day": int(f.get("day", 0)), "epitaph": String(f.get("epitaph", ""))})
        out["fallen"] = dead
        # S274: sweep expired bags before publishing.
        if town and town.has_node("Dropbag"):
            town.get_node("Dropbag").tick_for_snapshot()
        out["bags"] = bags_block(r)
        out["death_bags"] = death_bags_block(r)
        var sheets: Array = []
        scan_heroes()
        var delv := _delvers()
        for id: String in r.heroes:
            var h: Dictionary = r.heroes[id]
            if bool(h.get("alive", false)):
                sheets.append(_sheet(r, h, id, delv))
        sheets.sort_custom(func(a, b): return int(a["standing"]) > int(b["standing"]))
        out["heroes"] = sheets
        out["rank_feed"] = r.rank_feed()   # S167 System 43: by_key ladder feed for hub + HUD
    if town.get("supporters") != null:
        out["supporters"] = town.supporters.snapshot()
    out["quest_board"] = _quest_board_block()  # S220: quest board rotation
    out["quest_starters"] = _quest_starters_block()  # S220: quest starters
    out["errand_board"] = _errand_board_block()  # S273: errand board rotation
    out["bounty_board"] = _bounty_board_block()  # S281: bounty board rotation
    # FIX-MAP: landmark pins + live hero dots for the hub Map tab (same square as the F7 picture)
    var _ml: Node = town.get_node("MapLive") if town and town.has_node("MapLive") else null
    if _ml and _ml.has_method("snapshot_block"):
        out["map"] = _ml.snapshot_block()
    # S284: community boss rally snapshot
    var _rl: Node = town.get_node("Rally") if town and town.has_node("Rally") else null
    if _rl and _rl.has_method("snapshot_data"):
        out.merge(_rl.snapshot_data())
    else:
        out["rally_active"] = false
    # Mr E 15 Dec: the hub's Rally panel reads snapshot.town.rally_* (app.js), not the top level - so a live
    # rally showed "has not reported in yet" and nobody could join. Mirror the rally keys into the town block too.
    if out.get("town") is Dictionary:
        for _rk in ["rally_active", "rally_boss", "rally_hp", "rally_hp_max", "rally_time", "rally_participants", "rally_top", "rally_arena"]:
            if out.has(_rk):
                (out["town"] as Dictionary)[_rk] = out[_rk]
    # S285: spectator bets snapshot
    var _bt: Node = town.get_node("Bets") if town and town.has_node("Bets") else null
    if _bt and _bt.has_method("snapshot_data"):
        out.merge(_bt.snapshot_data())
    else:
        out["bet_round"] = false
    # S287: viewer shops snapshot
    var _vs: Node = town.get_node("ViewerShop") if town and town.has_node("ViewerShop") else null
    if _vs and _vs.has_method("snapshot_data"):
        out.merge(_vs.snapshot_data())
    else:
        out["shops_open"] = 0
        out["shops_listings"] = 0
    # S288 (additive): shadow hall global snapshot
    var _sh: Node = town.get_node("ShadowHall") if town and town.has_node("ShadowHall") else null
    if _sh and _sh.has_method("snapshot_data"):
        out.merge(_sh.snapshot_data())
    else:
        out["shadow_hall_members"] = 0
        out["shadow_duels_today"] = 0
    # FX-26: festival / rally / raid in one list for the hub Events tab (top-level key, like the other town feeds)
    if town and town.get("events_pub") != null and town.events_pub.has_method("snapshot_data"):
        out.merge(town.events_pub.snapshot_data())
    # FX-39: the Dice Table - stake limits, odds, last throws, who is at the table
    if town and town.get("dice_table") != null and town.dice_table.has_method("snapshot_data"):
        out.merge(town.dice_table.snapshot_data())
    # FX-45: how many hub requests are queued on the order desk, so the hub can warn when it backs up
    if town:
        var desk: Node = town.get_node_or_null("HubActions")
        if desk != null and desk.has_method("backlog_data"):
            out.merge(desk.backlog_data())
    # FX-37/38: town-wide top standing per guild and spend per category
    if town and town.get("reputation") != null and town.reputation.has_method("snapshot_data"):
        out.merge(town.reputation.snapshot_data())
    if town and town.get("gold_sinks") != null and town.gold_sinks.has_method("snapshot_data"):
        out.merge(town.gold_sinks.snapshot_data())
    if town and town.get("exchange") != null:       # B4: the counter, for the hub's Exchange panel
        out.merge(town.exchange.snapshot_data())
    last_build_ms = (Time.get_ticks_usec() - t0) / 1000.0
    return out

# ---------------------------------------------------------------- S220 the quest board

## S220 (additive): the quest board block for the hub. Rotates daily; only "exists" quests
## are posted. The hub reads quest_board.posted[], .board_lines, .hub_text, .categories.
func _quest_board_block() -> Dictionary:
    if not town:
        return {}
    town._qb_rotate()
    var posted: Array = []
    for q: Dictionary in town._qb_posted:
        posted.append({
            "id": String(q.get("id", "")),
            "title": String(q.get("title", "")),
            "note": String(q.get("note", "")),
            "category": String(q.get("category", "")),
            "rank": String(q.get("rank", "F")),
            "reward_band": int(q.get("reward_band", 0)),
        })
    var bl: Dictionary = town._qb_data.get("board_lines", {}) if not town._qb_data.is_empty() else {}
    var ht: Dictionary = town._qb_data.get("hub_text", {}) if not town._qb_data.is_empty() else {}
    var cats: Dictionary = town._qb_data.get("categories", {}) if not town._qb_data.is_empty() else {}
    return {
        "posted": posted,
        "board_lines": bl,
        "hub_text": ht,
        "categories": cats,
        "day": town._qb_day,
        "rank_cap": town._qb_rank_cap(int(town.economy.town_level) if town.economy else 1),
    }

## S220 (additive): quest starters for the hub. Filtered by town level.
func _quest_starters_block() -> Dictionary:
    if not town:
        return {}
    var lvl := int(town.economy.town_level) if town.economy else 1
    return {
        "available": town._qs_available(lvl),
        "town_level": lvl,
    }


# ---------------------------------------------------------------- S273 the errand board

## S273 (additive): the errand (jobs) board block for the hub.  Rotates daily.
## The hub reads errand_board.posted[], .hub_text.
func _errand_board_block() -> Dictionary:
    if not town or not town.has_node("Errand"):
        return {}
    var er: Node = town.get_node("Errand")
    var posted: Array = []
    for j: Dictionary in er.posted():
        posted.append({
            "id": String(j.get("id", "")),
            "title": String(j.get("title", "")),
            "giver": String(j.get("giver", "")),
            "kind": String(j.get("kind", "")),
            "desc": String(j.get("desc", "")),
            "offer": String(j.get("offer", "")),
            "pay_band": int(j.get("pay_band", 1)),
            "taken_by": clean_name(str(er.taken_by(j))),      # FX-21: "" = open, else who holds it
            "status": "taken" if str(er.taken_by(j)) != "" else "open",
        })
    # hub_errand_text from lore_lines.json (pre-staged C-342)
    # D-SV167: C-342 never shipped _text_dicts on town.gd. Use town.get() to
    # avoid "Invalid access" throw when the property is missing.
    var td = town.get("_text_dicts")
    var ll: Dictionary = td.get("hub_errand_text", {}) if td is Dictionary else {}
    return {
        "posted": posted,
        "hub_text": ll,
    }

# ---------------------------------------------------------------- S162 the corpse-run bags

const BAGS_MAX := 40

## S162 (additive): System 33's skull markers - every corpse-run bag still on a floor, for the
## hub's dungeon map (RULING sup-nov27-0209). The owner's LOGIN is never published, only the
## hero's name. owner_left_s counts down the owner-only hour (0 once it is finders keepers);
## left_s counts down to the despawn. `open` is true once anyone may take it. Expired bags are
## left out (roster.take_bags sweeps them). An empty array until a hero falls below.
static func bags_block(r: Roster, now := -1) -> Array:
    var t := now if now >= 0 else int(Time.get_unix_time_from_system())
    var out: Array = []
    for bag: Dictionary in r.bags:
        var age := t - int(bag.get("t", t))
        if age >= Roster.BAG_LIFE_S:
            continue
        out.append({"id": str(bag.get("id", "")), "owner": str(bag.get("owner", "")), "name": clean_name(str(bag.get("name", "?"))), "floor": int(bag.get("floor", 0)),
            "gold": int(bag.get("gold", 0)), "potions": int(bag.get("potions", 0)), "oil": int(bag.get("oil", 0)),
            "owner_left_s": maxi(0, Roster.BAG_OWNER_S - age), "left_s": maxi(0, Roster.BAG_LIFE_S - age),
            "open": age >= Roster.BAG_OWNER_S})
        if out.size() >= BAGS_MAX:
            break
    return out

## FX-17 #10: bags past the walk-over window that their owner may still reclaim with channel points
## (hub: "Reclaim Loot (N channel points)"). Additive: `death_bags` in the snapshot payload.
static func death_bags_block(r: Roster, now := -1) -> Array:
    var t := now if now >= 0 else int(Time.get_unix_time_from_system())
    var out: Array = []
    for bag: Dictionary in r.bags:
        if t >= int(bag.get("reclaim_until", 0)) or not r.reclaimable(bag, str(bag.get("owner", "")), t):
            continue
        out.append({"id": str(bag.get("id", "")), "owner_viewer_id": str(bag.get("owner", "")),
            "hero_name": clean_name(str(bag.get("name", "?"))), "floor": int(bag.get("floor", 0)),
            "contents": {"gold": int(bag.get("gold", 0)), "potions": int(bag.get("potions", 0)), "oil": int(bag.get("oil", 0))},
            "expires_in_s": maxi(0, int(bag.get("reclaim_until", 0)) - t), "cost": Roster.RECLAIM_COST_POINTS})
        if out.size() >= BAGS_MAX:
            break
    return out

# ---------------------------------------------------------------- T5 the viewer's roll

const ROLLS_MAX := 20
const ROLL_RESULT_MAX := 400
const ROLL_TIERS := ["crit", "good", "mixed", "bad", "fumble"]

## T5: the town's d20 rolls for the hub's die and roll board (H9/H27), newest first, in the
## contract web/app.js normalizeRolls reads: n (1-20), by, what, result, cost, tier, at.
## ADDITIVE - an empty array until a viewer rolls, and the hub shows its honest empty state.
## by/what/result/cost are W1a-cleaned (control chars stripped, capped); tier is only ever
## one of the five words the hub's TIER_ALIAS whitelists.
# ---------------------------------------------------------------- S281 the bounty board

## S281 (additive): the bounty board block for the hub. Rotates daily.
func _bounty_board_block() -> Array[Dictionary]:
    var _bn: Node = town.get_node("Bounty") if town and town.has_node("Bounty") else null
    if _bn == null:
        return []
    return _bn.board_snapshot()

## SV-180-F-C: mirror the live-law set from town.viewer_laws, which
## TwitchEventSub keeps in sync via _mirror_laws_to_town(). Stripped to just
## the fields the hub needs.
func _laws_in_effect() -> Array:
    var out: Array = []
    var src = town.get("viewer_laws") if town else null
    if typeof(src) != TYPE_ARRAY:
        return out
    for row in (src as Array):
        if typeof(row) != TYPE_DICTIONARY:
            continue
        var d: Dictionary = row
        out.append({
            "title":   clean_line(str(d.get("title", ""))),
            "tier":    clean_name(str(d.get("tier", ""))),
            "at_unix": float(d.get("at_unix", 0.0)),
        })
    return out

func _rolls() -> Array:
    var out: Array = []
    var src = town.get("viewer_rolls") if town else null
    if typeof(src) != TYPE_ARRAY:
        return out
    for r in (src as Array).slice(0, ROLLS_MAX):
        if typeof(r) != TYPE_DICTIONARY:
            continue
        var d: Dictionary = r
        var row := {"n": clampi(int(d.get("n", 0)), 1, 20),
            "by": clean_name(str(d.get("by", ""))),
            "what": clean_line(str(d.get("what", ""))),
            "result": clean_line(str(d.get("result", "")), ROLL_RESULT_MAX),   # the hub reads 400 - never cut a verdict
            "cost": clean_name(str(d.get("cost", ""))),
            "at": str(d.get("at", ""))}
        var t := str(d.get("tier", ""))
        if ROLL_TIERS.has(t):
            row["tier"] = t
        out.append(row)
    return out

# ---------------------------------------------------------------- the bands below (D46)

const PARTY_MAX := 8
const MEMBER_MAX := 8

## Every delving party right now, for the hub's "Bands below": its name, the floor it is on and
## each member {name, class, hp, max_hp, status}. Read-only and plain data - the hub renders every
## string as text. status is "fallen" at 0 hp, else the first running state's word, else "ok".
func _parties() -> Array:
    var out: Array = []
    if town == null:
        return out
    for c in town.get_children():
        if out.size() >= PARTY_MAX:
            break
        if not (c is Delve):
            continue
        var d: Delve = c
        if d.party.is_empty() or d.dun == null or not is_instance_valid(d.dun):
            continue
        var members: Array = []
        var lead := ""
        for m: Dictionary in d.party:
            if members.size() >= MEMBER_MAX:
                break
            var h: Dictionary = m.get("h", {})
            var hp := maxf(0.0, float(m.get("hp", 0.0)))
            var mx := maxf(1.0, float(m.get("max", 1.0)))
            var status := "ok"
            if hp <= 0.0:
                status = "fallen"
            else:
                var sts: Array = d.statuses(m)
                if not sts.is_empty():
                    status = String(sts[0][0]).to_lower().strip_edges().left(20)
            var nm := String(h.get("name", "?")).left(40)
            if lead == "" and hp > 0.0:
                lead = nm
            members.append({"name": nm, "class": String(h.get("class", "")).left(24),
                "hp": int(ceil(hp)), "max_hp": int(ceil(mx)), "status": status})
        var band := "The town's band" if d.npc_party else ("%s's band" % lead if lead != "" else "Delvers")
        out.append({"name": band, "floor": int(d.floor_no), "members": members})
    return out

# ---------------------------------------------------------------- the Chronicle

## stamp the feed lines not seen yet (town.feed only ever grows)
func scan_feed() -> void:
    var feed = town.get("feed") if town else null
    if typeof(feed) != TYPE_ARRAY:
        return
    var n: int = (feed as Array).size()
    if _feed_seen < 0 or n < _feed_seen:
        _feed_seen = maxi(0, n - CHRON_MAX)
    if n == _feed_seen:
        return
    var at := Time.get_datetime_string_from_system(true) + "Z"
    var tags = town.get("feed_tags")
    var e: Economy = town.get("economy")
    for i in range(maxi(_feed_seen, n - CHRON_MAX), n):
        var raw := str(feed[i])
        var line := clean_line(raw)
        if is_debug_line(line):
            continue                       # FX-18 J: a debug print must never reach the public Chronicle
        if line != "":
            var row := {"t": kind_of(line), "s": line, "at": at}
            _annotate(row, tags.get(raw, {}) if typeof(tags) == TYPE_DICTIONARY else {}, e)
            _chron.append(row)
    _feed_seen = n
    if _chron.size() > CHRON_MAX:
        _chron = _chron.slice(_chron.size() - CHRON_MAX)

## D60: a Chronicle row's `day`, `kind` and `who`, all ADDITIVE (a hub that does not know them
## renders the row exactly as before). `day` is the town's own day (economy.day): the day the
## raiser stamped when it tagged the line, else the day the publisher first saw it (scanned
## once a second, so the same day bar a line raised in the last second before midnight).
## `kind` and `who` come ONLY from a raiser's tag (town.tag_feed) - a line nobody tagged has
## neither, so the hub keeps its honest fallback (`t` and its name match). `who` is the hero
## names the hub shows, W1a-cleaned and capped like every other published name.
func _annotate(row: Dictionary, tag: Dictionary, e: Economy) -> void:
    if tag.has("day"):
        row["day"] = int(tag["day"])
    elif e != null:
        row["day"] = int(e.day)
    var k := String(tag.get("kind", "")).to_lower().strip_edges()
    if k != "" and k.length() <= 16 and k.is_valid_ascii_identifier():
        row["kind"] = k
    var who: Array = []
    for w in (tag.get("who", []) as Array):
        var nm := clean_name(str(w))
        if nm != "" and not who.has(nm) and who.size() < WHO_MAX:
            who.append(nm)
    if not who.is_empty():
        row["who"] = who

## the payload's chronicle: newest first, copies (the hub never edits ours)
## FX-18 J: debug-key chatter ("J: dumped 2 surfaces to the console.") that leaked into the public Chronicle.
static func is_debug_line(line: String) -> bool:
    if line.begins_with("J:") or line.begins_with("F8:") or line.begins_with("F9:"):
        return true
    var re := RegEx.new()
    re.compile("^[A-Z][0-9]?:.{0,2}dumped")
    return re.search(line) != null

func chronicle() -> Array:
    scan_feed()
    var out: Array = []
    for i in range(_chron.size() - 1, -1, -1):
        out.append((_chron[i] as Dictionary).duplicate())
    return out

## plain text for the hub: no control chars, no BBCode or angle brackets (it is not
## HTML), no long digit runs (a Twitch user id is 7+ digits; days, gold, floors are
## shorter), one line, at most LINE_MAX characters
static func clean_line(raw: String, cap := LINE_MAX) -> String:
    if _strip_re == null:
        _strip_re = RegEx.new()
        _strip_re.compile("[\\x00-\\x1F\\x7F]+")
    var s := _strip_re.sub(raw, " ", true)
    var bb := RegEx.new()
    bb.compile("\\[/?[a-zA-Z_]+(=[^\\]]*)?\\]")
    s = bb.sub(s, "", true)
    s = s.replace("<", "").replace(">", "")
    var ids := RegEx.new()
    ids.compile("\\d{7,}")
    s = ids.sub(s, "#", true)
    while s.contains("   "):
        s = s.replace("   ", "  ")
    s = s.strip_edges()
    if s.length() > cap:
        s = s.left(cap - 1).strip_edges() + "\u2026"
    return s

## W1a for a short published name: the same control-char strip as clean_line, no
## angle brackets or BBCode, one line, at most NAME_MAX characters. Item and potion
## names are lore text written by the content writer, so they are cleaned like any
## other string that leaves the game.
static func clean_name(raw: String) -> String:
    var s := clean_line(raw)
    if s.length() > NAME_MAX:
        s = s.left(NAME_MAX - 1).strip_edges() + "\u2026"
    return s

## one type per line, by keyword (CHRON_RULES, first match); unsure = "town"
static func kind_of(line: String) -> String:
    var l := line.to_lower()
    for rule in CHRON_RULES:
        for k in (rule[1] as Array):
            if l.contains(String(k)):
                return String(rule[0])
    return "town"

func _town_block(e: Economy) -> Dictionary:
    if e == null:
        return {}
    var out := {"name": e.town_name, "level": e.town_level, "souls": e.population(),
        "day": e.day, "treasury": e.treasury, "renown": e.renown,
        "next_level_at": e.next_level_at(), "score": e.town_score()}
    # D-TL150: how much gold the treasury still needs for the next tier
    var ntgn := 0
    if e.town_level < Economy.UPGRADE_COSTS.size():
        ntgn = maxi(0, int(Economy.UPGRADE_COSTS[e.town_level]) - int(e.treasury))
    out["next_tier_gold_needed"] = ntgn
    # C1: how many are at the scar mouth waiting for a party, and how many are still on the road to it
    if town != null and town.get("_at_mouth") != null:
        var on_rd := 0
        for u in town.chat.away:
            if String(town.chat.away[u]) == "on the road to the scar":
                on_rd += 1
        out["mustering"] = (town._at_mouth as Array).size()
        out["muster_on_road"] = on_rd
    # D19b additions, all additive (payload v stays 1; the hub ignores what it
    # does not know): the hub only gets a number that is real.
    var rd = town.get("raids") if town else null
    if rd != null and rd.get("raids_turned") != null:
        out["raids_turned"] = int(rd.raids_turned)
    var dl = town.get("daylight") if town else null
    if dl != null and dl.has_method("day_phase"):
        out["day_phase"] = String(dl.day_phase())
        out["weather"] = String(dl.weather)
    # D64: each shop's level and the best rarity it may sell (additive; v unchanged)
    if e.has_method("shop_level"):
        out["shops"] = _shelves(e)
    # S204: how far each part of the town has grown (hub H41 #stTiers, HUD U251 tier row).
    # Additive, no PAYLOAD_V bump - the hub ignores keys it does not know.
    var tr := _tier_rows(int(e.town_level))
    if not tr.is_empty():
        out["tiers"] = tr
    # S210: district_life flavour (C-289, hub H47)
    var dlife := _district_life(int(e.town_level))
    if not dlife.is_empty():
        out["district_life"] = dlife
        # FX-25 A: the hub's pre-resolved shape - one line per district, rotating once a minute
        # (stable between refreshes so the State tab does not flicker). Source: lore_lines district_life, current tier.
        var whispers: Array = []
        var slot := int(Time.get_unix_time_from_system() / 60.0)
        for did in dlife:
            var pool: Array = dlife[did]
            if pool.is_empty():
                continue
            whispers.append({"id": String(did), "line": String(pool[(slot + String(did).hash()) % pool.size()])})
        if not whispers.is_empty():
            out["district_whispers"] = whispers
    # FX-25 B: the full tier/slot crier table, so the hub looks up the current hour's cries itself
    if town != null and town.has_method("_hour_cries_ready") and town._hour_cries_ready():
        var hc := {}
        for tk in town._hour_cries:
            if not String(tk).begins_with("_"):
                hc[String(tk)] = town._hour_cries[tk]
        if not hc.is_empty():
            out["hour_cries"] = hc
    # FX-28: Guild tab stub — single "Bellmire Guild" with every enlisted viewer
    # as a member. Multi-guild feature deferred to post-launch.
    var _members: int = 0
    var _total_standing: int = 0
    if town and town.roster:
        _members = town.roster.heroes.size()
        for _h in town.roster.heroes.values():
            _total_standing += int(_h.get("standing", 0))
    out["guilds"] = {
        "list": [{
            "name": "Bellmire Guild",
            "motto": "Count the flasks. Keep the door.",
            "members": _members,
            "standing": _total_standing,
            "hall": "Bellmire",
        }]
    }
    if town and town.get("guilds") != null:       # B-08: viewer-founded guilds follow the Bellmire Guild
        for _vg in town.guilds.list_rows():
            out["guilds"]["list"].append(_vg)
    return out

## S204: the town's per-part tiers, read off the SAME reader the crier and the meshes use
## (scripts/town_tiers.gd), so the hub, the HUD and the stream can never disagree.
## Rows: {part, name, tier, tier_max} - "part", NOT "id": W1a check 9 keeps every "id" key out of the
## blob so no Twitch id can ever ride along, and the hub reads only name/tier/tier_max. tier 0 = not standing yet (named by its tier-1 words).
## Order: the wall, the landmark buildings and sites in layout order, then the square's well,
## the market and the roads. Plain houses are NOT listed one by one (61 identical rows would
## bury the list the hub caps at 40); a site family that repeats (three farms) is listed once,
## at its highest tier. Names are content's words, capped at the hub's own 60 (TIER_NAME_MAX).
const TIER_NAME_MAX := 60          # the hub cleans and caps a tier name at 60
var _tiers_reader = null
var _tiers_tried := false
func _tier_rows(lvl: int) -> Array:
    if _tiers_reader == null and not _tiers_tried:
        _tiers_tried = true
        var t = preload("res://scripts/town_tiers.gd").new()
        if t.setup():
            _tiers_reader = t
    var tt = _tiers_reader
    if tt == null:
        return []
    var rows: Array = []
    var seen: Dictionary = {}           # family -> index in rows
    var add := func(id: String, fam: String, name: String, tier: int, tmax: int) -> void:
        if name == "":
            return
        var row := {"part": id, "name": name.left(TIER_NAME_MAX), "tier": tier, "tier_max": tmax}
        if seen.has(fam):
            var i: int = seen[fam]
            if tier > int(rows[i]["tier"]):
                rows[i] = row
            return
        seen[fam] = rows.size()
        rows.append(row)
    var nm := func(e: Dictionary, t: int, kind: String) -> String:
        return String(tt.tier_words(e, maxi(t, 1), kind).get("name", ""))
    var we := {"family": "wall", "level": 1}
    var wt := int(tt.tier_of(we, lvl))
    var wall = tt.tb.get("wall", {})
    if wall is Dictionary and (wall as Dictionary).get("tiers") is Array:
        var wl: Array = wall["tiers"]
        var wn := ""
        if wl.size() >= maxi(wt, 1) and wl[maxi(wt, 1) - 1] is Dictionary:
            wn = String(wl[maxi(wt, 1) - 1].get("name", ""))
        add.call("wall", "wall", wn, wt, tt.TIERS)
    for kind in ["building", "site"]:
        var arr = tt.layout.get(kind + "s", [])
        if not (arr is Array):
            continue
        for e in arr:
            if not (e is Dictionary) or String(e.get("landmark", "")) == "":
                continue
            var t := int(tt.tier_of(e, lvl))
            add.call(String(e.get("id", "")), tt.family_of(e, kind), nm.call(e, t, kind), t, tt.TIERS)
    for pool in ["well_to_fountain", "market_growth"]:
        var pd = tt.tb.get(pool, {})
        if not (pd is Dictionary) or not ((pd as Dictionary).get("stages") is Array):
            continue
        var n := int(tt.stage_index(pool, lvl))
        var st: Dictionary = tt.stage_of(pool, lvl)
        if st.is_empty() and not (pd["stages"] as Array).is_empty() and pd["stages"][0] is Dictionary:
            st = pd["stages"][0]
        add.call(pool, pool, String(st.get("name", "")), n, (pd["stages"] as Array).size())
    var rd = tt.tb.get("roads", {})
    if rd is Dictionary and (rd as Dictionary).get("tiers") is Array:
        var rl: Array = rd["tiers"]
        var rt := int(tt._clock_tier(lvl))
        var k := maxi(rt, 1)
        if rl.size() >= k and rl[k - 1] is Dictionary:
            add.call("roads", "roads", String(rl[k - 1].get("name", "")), rt, rl.size())
    # S250: wall_works (C-279) — gate, tower; 2 features, same 1/5/9 shape
    # S205: street_works and market_works (C-281, C-282) — clock-tier, no mesh
    # S206: craft_works (C-283) and garrison_works (C-284) — same shape
    # S207: harbour_works (C-285) — crane, chandlery, wharf, boathouse
    # S208: commons_works (C-286) — stocks, watering_trough, notice_board, wash_house
    # S212: church_works + tavern_works (C-293) — 8 features, same 1/5/9 shape
    # S215: keep_works + mill_works + homes_works (C-294) — 12 features, same 1/5/9 shape
    # S216: sites_works + specials_works (C-295) — 8 features, same 1/5/9 shape
    for works_key in ["wall_works", "street_works", "market_works", "craft_works", "garrison_works", "harbour_works", "commons_works", "church_works", "tavern_works", "keep_works", "mill_works", "homes_works", "sites_works", "specials_works"]:
        var wd = tt.tb.get(works_key, {})
        if not (wd is Dictionary):
            continue
        for sub_id in (wd as Dictionary):
            if sub_id.begins_with("_"):
                continue
            var sd = wd[sub_id]
            if not (sd is Dictionary) or not ((sd as Dictionary).get("tiers") is Array):
                continue
            var sl: Array = sd["tiers"]
            var st := int(tt._clock_tier(lvl))
            var sk := maxi(st, 1)
            if sl.size() >= sk and sl[sk - 1] is Dictionary:
                add.call(sub_id, works_key + "/" + sub_id, String(sl[sk - 1].get("name", "")), st, sl.size())
    return rows.slice(0, 40)

## FX-27: the hub Fishing tab's h.fishing - river state, this angler's catch count and best, record lines, top-5 ladder.
## Everything comes off town.fishing_log (every catch: who, name, rarity ...); no per-hero fishing state exists beyond that.
var _fish_ladder_n := -1
var _fish_ladder: Array = []
func _fishing_row(who: String) -> Dictionary:
    var log: Array = town.fishing_log if town != null and "fishing_log" in town else []
    if log.size() != _fish_ladder_n:
        _fish_ladder_n = log.size()
        var counts := {}
        for e in log:
            counts[String(e.get("who", ""))] = int(counts.get(String(e.get("who", "")), 0)) + 1
        var names: Array = counts.keys()
        names.sort_custom(func(a, b): return int(counts[a]) > int(counts[b]))
        _fish_ladder = []
        for i in mini(5, names.size()):
            _fish_ladder.append({"rank": i + 1, "name": clean_line(String(names[i]), 24), "score": int(counts[names[i]])})
    var order := ["junk", "common", "uncommon", "rare", "very rare", "epic", "legendary"]
    var mine: Array = []
    for e in log:
        if String(e.get("who", "")) == who:
            mine.append(e)
    var best := ""
    var best_r := -1
    var records: Array = []
    for e in mine:
        var r := order.find(String(e.get("rarity", "")).to_lower())
        if r > best_r:
            best_r = r
            best = String(e.get("name", ""))
    var shown := 0
    for i in range(mine.size() - 1, -1, -1):
        if shown >= 5:
            break
        records.append(clean_line("%s (%s)" % [String(mine[i].get("name", "?")), String(mine[i].get("rarity", ""))], 60))
        shown += 1
    return {"river": "still", "count": mine.size(), "best": clean_line(best, 30), "records": records, "ladder": _fish_ladder}

## S210: district_life — the 8 districts' ambient flavour lines for the CURRENT tier,
## so the hub can read them from the snapshot instead of LORE_FROZEN.  C-289 wrote the
## data (8 districts × 3 tiers × 3 lines = 72); hub H47 renders them in the State tab.
## Same reader as _tier_rows, same tier mapping (_clock_tier).  Additive, no PAYLOAD_V bump.
func _district_life(lvl: int) -> Dictionary:
    var tt = _tiers_reader
    if tt == null:
        return {}
    var dl = tt.tb.get("district_life", {})
    if not (dl is Dictionary) or (dl as Dictionary).is_empty():
        return {}
    var tier := maxi(int(tt._clock_tier(lvl)), 1)
    var tk := str(tier)
    var out := {}
    for dist_id in (dl as Dictionary):
        if dist_id.begins_with("_"):
            continue
        var d = dl[dist_id]
        if d is Dictionary and (d as Dictionary).has(tk):
            var raw = d[tk]
            if raw is Array and not (raw as Array).is_empty():
                var cleaned: Array = []
                for line in (raw as Array):
                    var c := clean_line(String(line))
                    if c != "":
                        cleaned.append(c)
                if not cleaned.is_empty():
                    out[dist_id] = cleaned
    return out

## H29.6: every shop open at the town's growth tier, with what is on its shelf RIGHT NOW.
## The shelf rule is the content writer's, verbatim from items.json trade_stock._note: a
## trade exists from its opens_tier; a good is on its shelf when max(good.tier, opens_tier)
## <= tier and the tier is not past the good's last_tier (stock_retirement / own last_tier).
## The smithy is the one shop with a LEVEL of its own (D64, viewers raise it): its card keeps
## that level and sells_to, and its shelf leads with the steel and armour the counter will
## actually sell at that level - so the smithy is listed even before its goods open at tier 3.
## Every other trade's shelf is governed by the town's growth tier, so that is its level.
func _shelves(e: Economy) -> Array:
    var tier := clampi(int(e.town_level), 1, 12)
    var it := Economy.items_data()
    var ss: Dictionary = it.get("shop_stock", {})
    var ret: Dictionary = (it.get("stock_retirement", {}) as Dictionary).get("shop_goods", {})
    var trades: Dictionary = (it.get("trade_stock", {}) as Dictionary).get("trades", {})
    var out: Array = []
    var have_smith := false
    for tk: String in trades:
        var t: Dictionary = trades[tk]
        var opens := int(t.get("opens_tier", 1))
        var smith := tk == "smith"
        if opens > tier and not smith:
            continue
        var goods: Array = []
        if opens <= tier:
            for key in (t.get("carries", []) as Array):
                var g: Variant = ss.get(String(key))
                if g is Dictionary:
                    var last := int((ret.get(String(key), {}) as Dictionary).get("last_tier", 12))
                    _shelf_add(goods, g, opens, tier, last, String(key))
            var own: Dictionary = t.get("own_goods", {})
            for key in own:
                var g2: Variant = own[key]
                if g2 is Dictionary:
                    _shelf_add(goods, g2, opens, tier, int((g2 as Dictionary).get("last_tier", 12)), String(key))
        # the newest goods first (what the town just grew into), then the cap
        goods.sort_custom(func(a, b): return int(a["_t"]) > int(b["_t"]) or (int(a["_t"]) == int(b["_t"]) and int(a["cost"]) < int(b["cost"])))
        goods = goods.slice(0, SHELF_MAX)
        for g3 in goods:
            (g3 as Dictionary).erase("_t")
        var row := {"name": clean_name(String(t.get("name", tk))), "level": tier, "stock": goods}
        if smith:
            have_smith = true
            row["level"] = e.shop_level("smithy")
            row["sells_to"] = e.shop_sells_to("smithy")
            row["stock"] = _smith_gear(e) + goods
        out.append(row)
    if not have_smith:
        out.push_front({"name": "Smithy", "level": e.shop_level("smithy"),
            "sells_to": e.shop_sells_to("smithy"), "stock": _smith_gear(e)})
    # Mr E 16 Dec: the counters chat really sells from stand on the hub too, at the game's own prices (before this the
    # hub showed no apothecary and no oil at all, though !brew and !oil have always sold from level 1)
    var names_have := out.map(func(r): return String((r as Dictionary).get("name", "")))
    if not names_have.has("Apothecary"):
        var brews: Array = []
        for k in ["mending", "greater", "superior", "supreme", "antidote", "emberward", "hearthwarm", "quickwater", "ogre", "shadow", "bravecup", "owl"]:
            var p: Dictionary = Roster.potion(k)
            if p.is_empty() or int(p.get("tier", 1)) > Roster.town_tier:
                continue
            brews.append({"name": clean_name(String(p["name"])), "cost": int(p["cost"]), "rarity": Economy.rarity_of(int(p.get("tier", 1)))})
        if not brews.is_empty():
            out.append({"name": "Apothecary", "level": tier, "sells_to": Economy.rarity_of(Roster.town_tier), "stock": brews})
    if not names_have.has("Chandler"):
        out.append({"name": "Chandler", "level": tier, "sells_to": "common",
            "stock": [{"name": "Flask of lamp oil", "cost": Roster.OIL_COST, "rarity": Economy.rarity_of(1)}]})
    return out

static var _plain_cache: Dictionary = {}
static func _plain(item_name: String) -> String:
    if _plain_cache.is_empty():
        var f := FileAccess.open("res://data/item_plain.json", FileAccess.READ)
        if f:
            var d: Variant = JSON.parse_string(f.get_as_text())
            if d is Dictionary:
                _plain_cache = (d as Dictionary).get("plain", {})
        if _plain_cache.is_empty():
            _plain_cache = {"_": ""}
    return clean_name(String(_plain_cache.get(item_name, "")))

## D99: stock_by_tier gates it too - a key the content writer listed at a later growth tier is
## not on the shelf yet, whatever its own tier says ("a crossing must not sell glass").
static func _shelf_add(goods: Array, g: Dictionary, opens: int, tier: int, last: int, key := "") -> void:
    if Economy.never_stocked(g):
        return
    var first := maxi(maxi(int(g.get("tier", 1)), opens), Economy.stock_first_tier(key))
    if first > tier or tier > last:
        return
    var row := {"name": clean_name(String(g.get("name", "?"))), "cost": maxi(0, int(g.get("cost", 0))), "_t": first}
    var pl := _plain(String(g.get("name", "")))
    if pl != "":
        row["plain"] = pl           # B-10: what it actually IS, in plain English
    goods.append(row)

## what the counter will forge at the smithy's level, at list price (a hero's haggle can
## only lower it). Found-only tiers are never on a shelf.
func _smith_gear(e: Economy) -> Array:
    var rows: Array = []
    var cap := e.shop_cap("smithy")
    for pair in [[Roster.WEAPONS, "steel"], [Roster.ARMOUR, "armour"]]:
        var table: Array = pair[0]
        for i in range(1, mini(cap, table.size() - 1) + 1):
            var w: Dictionary = table[i]
            if bool(w.get("found", false)):
                continue
            var nm := String(w["name"]) + (" steel" if String(pair[1]) == "steel" and not String(w["name"]).ends_with("steel") else (" armour" if String(pair[1]) == "armour" else ""))
            rows.append({"name": clean_name(nm.left(1).to_upper() + nm.substr(1)),
                "cost": int(w["cost"]), "rarity": Economy.rarity_of(i)})
    return rows

## H29.6: the caravan in town, if one is - {present, leaves_in?, name?, cargo[]}. Cargo is the
## content writer's manifest (items.json caravan_manifests -> trader_cargo) picked when the
## wagon was spawned; leaves_in is whole minutes, given only while it stands trading.
func _caravan_block() -> Dictionary:
    var cs: Variant = town.get("_caravans") if town else null
    if not (cs is Array):
        return {"present": false, "cargo": []}
    for c in (cs as Array):
        if not (c is Dictionary) or String(c.get("phase", "")) == "out":
            continue
        var out := {"present": true, "cargo": []}
        if String(c.get("phase", "")) == "trade":
            out["leaves_in"] = maxi(1, ceili(float(c.get("t", 0.0)) / 60.0))
        var it := Economy.items_data()
        var tc: Dictionary = it.get("trader_cargo", {})
        var ctier := clampi(int(town.economy.town_level), 1, 12) if town and town.get("economy") else 12
        for m in ((it.get("caravan_manifests", {}) as Dictionary).get("caravans", []) as Array):
            if m is Dictionary and String(m.get("id", "")) == String(c.get("manifest", "")) and String(c.get("manifest", "")) != "":
                out["name"] = clean_name(String(m.get("name", "")))
                for line in (m.get("cargo", []) as Array):
                    var gk := String((line as Dictionary).get("good", ""))
                    var g: Variant = tc.get(gk)
                    # D99: stock_by_tier cargo_adds - a wagon does not carry what the town has not grown into
                    if g is Dictionary and Economy.stock_open(gk, ctier, "cargo_adds") and not Economy.never_stocked(g):
                        out["cargo"].append({"name": clean_name(String(g.get("name", "?"))),
                            "cost": maxi(0, int(g.get("cost", 0))), "qty": maxi(1, int(line.get("qty", 1)))})
                break
        return out
    return {"present": false, "cargo": []}

## H29.6: open orders - a purchase made at the counter whose hero is still walking to the
## yard to collect it (town.gd shop_orders). `who` is the hero's name, which is the viewer's
## display name; the hub marks the rows whose `who` is the signed-in login as "yours".
func _orders() -> Array:
    var out: Array = []
    var so: Variant = town.get("shop_orders") if town else null
    var hs: Variant = town.get("heroes") if town else null
    if not (so is Dictionary) or not (hs is Dictionary):
        return out
    var r: Roster = town.get("roster")
    for uid in (so as Dictionary):
        var b = (hs as Dictionary).get(uid)
        if b == null or not is_instance_valid(b) or String(b.get("errand")) == "":
            continue
        var o: Dictionary = so[uid]
        var nm := clean_name(String(r.get_hero(uid).get("name", ""))) if r else ""
        out.append({"who": nm, "item": clean_name(String(o.get("item", ""))),
            "shop": clean_name(String(o.get("shop", "Smithy"))), "walker": nm, "status": "walking"})
        if out.size() >= ORDERS_MAX:
            break
    return out

## D57: one hero's sell sheet for the hub's Satchel (H11). Plain data, no new fetch,
## nothing invented - a row only exists for something the hero actually carries, and a
## price only for something the counter actually buys back. Mirrors the on-stream sheet:
## mending, brews, oil, then gear owned but not worn; the stated total is the purse the
## counter would hand over for the lot, worn pieces included.
## Returns {"rows": [{name, kind, qty, sell}], "total": int, "sellable": [{kind, qty}],
## "prices": [int]} - `sellable`/`prices` are the parallel-array form of the same rows.
func _satchel(h: Dictionary) -> Dictionary:
    var rows: Array = []
    var add := func(nm: String, kind: String, qty: int, sell: int) -> void:
        if qty <= 0 or rows.size() >= SATCHEL_MAX:
            return
        var k := kind if SATCHEL_KINDS.has(kind) else "loot"
        rows.append({"name": clean_name(nm), "kind": k, "qty": qty, "sell": maxi(0, sell)})

    # draughts and light: the counter pays the same 0.4 on these as on gear
    add.call("Mending draught", "potion", int(h.get("potions", 0)),
        int(floorf(float(Roster.POTION_COST) * SELL_BACK)))
    for bk: String in (h.get("brews", {}) as Dictionary):
        var pot := Roster.potion(bk)
        add.call(String(pot.get("name", bk)), "potion", int(h["brews"][bk]),
            int(floorf(float(pot.get("cost", 0)) * SELL_BACK)))
    add.call("Flask of lamp oil", "oil", int(h.get("oil", 0)),
        int(floorf(float(Roster.OIL_COST) * SELL_BACK)))

    # FIX-FISH: caught fish in the satchel at their full `value` (fishing rewards are low).
    for fk in (h.get("fish", {}) as Dictionary):
        var fish_e: Dictionary = h["fish"][fk] if h["fish"][fk] is Dictionary else {}
        if fish_e.is_empty():
            continue
        add.call(String(fish_e.get("name", fk)), "loot",
            int(fish_e.get("n", 0)), maxi(1, int(fish_e.get("value", 1))))

    # what is worn stays out of the spare list (it is in the stated total instead)
    var worn: Dictionary = {}
    for slot in (h.get("acc", {}) as Dictionary):
        worn[String(h["acc"][slot])] = true
    for kind in (h.get("cos", {}) as Dictionary):
        if String(kind) != "dye":
            worn[String(h["cos"][kind])] = true

    var purse := 0                      # every owned piece, worn included
    for key in (h.get("owned", []) as Array):
        var it := Roster.item(String(key))
        var v := int(floorf(float(it.get("cost", 0)) * SELL_BACK))
        purse += v
        if worn.has(String(key)):
            continue
        add.call(String(it.get("name", key)), "trinket", 1, v)

    # B-01/B-04: plain shelf goods the hero bought
    for gk in (h.get("goods", {}) as Dictionary):
        var gi: Variant = (Economy.items_data().get("shop_stock", {}) as Dictionary).get(String(gk))
        if not (gi is Dictionary):
            for tk2 in ((Economy.items_data().get("trade_stock", {}) as Dictionary).get("trades", {}) as Dictionary):
                var og: Variant = (((Economy.items_data()["trade_stock"]["trades"][tk2]) as Dictionary).get("own_goods", {}) as Dictionary).get(String(gk))
                if og is Dictionary:
                    gi = og
                    break
        if gi is Dictionary:
            add.call(String(gi.get("name", gk)), "loot", int(h["goods"][gk]), maxi(1, int(floorf(float(gi.get("cost", 0)) * SELL_BACK))))

    # FIX-FISH: caught fish go on the satchel at their full fishing.json value (the fishmonger
    # pays table price, not 40% - these are fresh catch, not resold gear).
    for fid in (h.get("fish", {}) as Dictionary):
        var fe: Dictionary = h["fish"][fid] if h["fish"][fid] is Dictionary else {}
        if fe.is_empty():
            continue
        add.call(String(fe.get("name", fid)), "loot", int(fe.get("n", 0)), maxi(1, int(fe.get("value", 0))))

    # the stated total is everything the counter would take: the rows above plus the
    # worn pieces that never got a row of their own.
    var total := purse
    for row: Dictionary in rows:
        if String(row["kind"]) != "trinket":
            total += int(row["sell"]) * int(row["qty"])

    var sellable: Array = []
    var prices: Array = []
    for row: Dictionary in rows:
        sellable.append({"kind": String(row["kind"]), "qty": int(row["qty"])})
        prices.append(int(row["sell"]))
    return {"rows": rows, "total": total, "sellable": sellable, "prices": prices}

func _sheet(r: Roster, h: Dictionary, id := "", delv: Dictionary = {}) -> Dictionary:
    var stats := {}
    for k: String in Roster.STATS:
        stats[k] = int((h.get("stats", {}) as Dictionary).get(k, 10))
    var arm := int(h.get("armour", 0))
    var wt := clampi(int(h.get("weapon", 0)), 0, Roster.WEAPONS.size() - 1)
    var at := clampi(arm, 0, Roster.ARMOUR.size() - 1)
    var sat := _satchel(h)
    # the counter's price for what they are wearing. Omitted (not zeroed) at tier 0:
    # the hub only lists a worn piece once it has a price, so bare hands and rags
    # stay out of the sell sheet instead of quoting "0 gold".
    var wsell := int(floorf(float(Roster.WEAPONS[wt].get("cost", 0)) * SELL_BACK))
    var asell := int(floorf(float(Roster.ARMOUR[at].get("cost", 0)) * SELL_BACK))
    var wblock := {"name": r.weapon_name(h), "dice": r.dice_str(h), "tier": int(h.get("weapon", 0))}
    if wsell > 0:
        wblock["sell"] = wsell
        sat["total"] = int(sat["total"]) + wsell
    var ablock := {"name": r.armour_name(h), "tier": arm}
    if asell > 0:
        ablock["sell"] = asell
        sat["total"] = int(sat["total"]) + asell
    var row := {
        "name": String(h.get("name", "?")), "class": String(h.get("class", "")),
        "species": Roster.species_of(h), "level": int(h.get("level", 1)), "xp": int(h.get("xp", 0)),
        # S157 (additive): System 40's hub half. `spec` is the path STEM ("guardian"), "" until the
        # hero specializes; `spec_name` is its display name ("Guardian"), "" until then. Both come
        # straight off Roster.spec_of / spec_row - one source, so an invalid stored spec reads "".
        "spec": Roster.spec_of(h), "spec_name": String(Roster.spec_row(h).get("name", "")),
        "rank": r.rank_of(h), "standing": r.standing(h), "title": r.title_of(h),
        # S167 (additive): System 43's S-F letter beside the guild-roll title above.
        "letter": r.letter_rank(h), "letter_score": r.letter_score(h),
        "ac": r.armour_class(h), "hp": int(r.max_hp(h)), "max_hp": int(r.max_hp(h)),
        "xp_next": int(r._xp_needed(int(h.get("level", 1)))), "prof": r.prof(h),
        "to_hit": r.attack_bonus(h), "stats": stats, "saves": r.save_line(h),
        "weapon": wblock, "armour": ablock,
        "potions": int(h.get("potions", 0)), "brews": r.brews_line(h), "oil": int(h.get("oil", 0)),
        "gold": int(h.get("gold", 0)), "worn": r.worn_line(h),
        "kills": int(h.get("kills", 0)), "deepest": int(h.get("deepest", 0)), "delves": int(h.get("delves", 0)),
        # S162 (additive): the death model's hero-card half (RULING sup-nov27-0209). dur_* are
        # 0-100 (missing = 100, new), `deaths` is the fall counter - "Fell 47 times. Still here."
        # repair is the smithy's price to mend both, after the guild's rate; 0 = nothing to mend.
        "dur_weapon": r.durability(h, "weapon"), "dur_armour": r.durability(h, "armour"),
        "deaths": int(h.get("deaths", 0)), "repair": int(Economy.repair_quote(r, h)["total"]),
        # D57 (v3, additive): the Satchel. `satchel` is what the hub renders; `sellable`
        # and `sell_prices` are the same rows as parallel arrays for any other client.
        # An older hub ignores all three and draws the sheet exactly as before.
        "satchel": sat["rows"], "satchel_total": int(sat["total"]),
        "sellable": sat["sellable"], "sell_prices": sat["prices"],
    }
    # S89 (additive): mana for the hub's character sheet (web/app.js manaBar reads h.mana /
    # h.mana_max) - Mr. E's 10:17 directive, option A, took the floating strip off the game view.
    # Roster computes it (mana_max / the stored pool); non-casters publish 0 and the hub
    # draws nothing, which is its documented behaviour.
    # Read without writing: mana_of() stores into the hero dict, and a publisher must not.
    var mmx := r.mana_max(h)
    row["mana"] = int(floor(clampf(float(h.get("mana", mmx)), 0.0, mmx)))
    row["mana_max"] = int(round(mmx))
    # S249 (additive): the hero's active quest from the hub quest board, "" when none.
    row["quest"] = String(h.get("quest", ""))
    # D59 (v4, additive): the rest of H20's sheet, only what the game computes.
    # initiative = the bonus delve.gd/raids.gd add to their d20 (DEX mod);
    # speed = the hero's own move speed in the game (m/s, Roster.speed).
    row["initiative"] = r.mod(h, "dex")
    row["speed"] = snappedf(r.speed(h), 0.1)
    row["gear"] = _gear(r, h)
    row["status"] = _status(id, delv)
    if delv.has(id):        # below, the sheet's HP is the party's live HP
        row["hp"] = int(delv[id]["hp"])
        row["max_hp"] = int(delv[id]["max"])
    # S271 (additive): daily check-in fields for the hub daily panel.
    var dl_last := String(h.get("daily_last", ""))
    row["daily_streak"] = int(h.get("daily_streak", 0))
    row["daily_total"] = int(h.get("daily_total", 0))
    row["daily_best"] = int(h.get("daily_best", 0))
    row["daily_last"] = dl_last
    # Derive done-today from daily_last vs current UTC date (never store a stale bool).
    var dl_utc := Time.get_datetime_dict_from_system(true)
    row["daily_done_today"] = (dl_last == "%04d-%02d-%02d" % [dl_utc.year, dl_utc.month, dl_utc.day])
    # S273 (additive): errand fields for the hub jobs panel.
    if town and town.has_node("Errand"):
        town.get_node("Errand").tick_for_snapshot(h, id)
    row["errand"] = String(h.get("errand", ""))
    row["errand_kind"] = String(h.get("errand_kind", ""))
    row["errand_giver"] = String(h.get("errand_giver", ""))
    row["errand_total"] = int(h.get("errand_total", 0))
    # Derive errand_done: true if the timer has elapsed (DURATION = 300s).
    var er_at := float(h.get("errand_at", 0.0))
    row["errand_done"] = (String(h.get("errand", "")) != "" and er_at > 0.0 and (Time.get_unix_time_from_system() - er_at) >= 300.0)
    # S274 (additive): per-hero bag count for the hub profile.
    row["bags_out"] = town.get_node("Dropbag").bags_for_hero(id) if town and town.has_node("Dropbag") else 0
    # S276 (additive): morality + shadow hall fields for the hub profile.
    row["profile_image_url"] = String(h.get("profile_image_url", ""))   # FX-6 B: Twitch CDN picture URL, "" until fetched
    row["morality"] = int(h.get("morality", 0))
    row["alignment"] = load("res://scripts/morality.gd").tier_of(int(h.get("morality", 0)))
    row["shadow_hall"] = bool(h.get("shadow_hall", false))
    if bool(h.get("shadow_hall", false)) and town and town.has_node("ShadowBoard"):
        row["contracts"] = town.get_node("ShadowBoard").hero_snapshot(id)   # FX-6 E: members only
    row["jailed"] = town.get_node("Morality").is_jailed(id) if town and town.has_node("Morality") else false
    if row["jailed"]:
        row["jail_bail_cost"] = int(town.get_node("Morality").bail_cost(id))       # FX-48: what the guard wants to open the door
        row["jail_bail_rep"] = int(town.get_node("Morality").bail_rep_penalty(id))
        row["jail_remaining"] = int(ceil(town.get_node("Morality").jail_remaining(id)))      # FX-22: the hub's "held for {time}"
    if bool(h.get("shadow_hall", false)) and town and town.has_node("ShadowBoard"):
        var _sb: Node = town.get_node("ShadowBoard")
        row["shadow_hall_level"] = _sb.hall_level(int(h.get("shadow_rank_pts", 0)))      # FX-22: hub Shadow tab "the hall is level N"
        row["shadow_board"] = _sb.dark_rows()
    # round two: abilities resting in a fight right now, seconds left, for the hub to count down
    var cds := _cooldowns(String(id))
    if not cds.is_empty():
        row["cooldowns"] = cds
    # FX-28: every enlisted hero is a Bellmire Guild member
    if r and town:
        row["guild"] = {
            "name": "Bellmire Guild",
            "rank": r.rank_of(h) if r.has_method("rank_of") else String(h.get("rank", "Petitioner")),
            "motto": "Count the flasks. Keep the door.",
            "standing": int(h.get("standing", 0)),
            "members": r.heroes.size(),
            "vault": 0,                  # no guild vault yet; keeps hub rendering clean
            "roll": "member",            # hub shows this as a role word
        }
        # B-08: a hero in a viewer-founded guild shows THAT guild (founder/member, its vault) instead
        var _gs: Node = town.get("guilds")
        if _gs != null:
            var _gr: Dictionary = _gs.hero_row(id)
            if not _gr.is_empty():
                row["guild"] = _gr
            row["guild_found_fee"] = int(_gs.FOUND_FEE)
    # S277 (additive): season & prestige fields for the hub profile.
    var _sn: Node = town.get_node("Season") if town and town.has_node("Season") else null
    row["season_num"] = _sn.current_season() if _sn else 0
    row["season_xp"] = _sn.season_xp(id) if _sn else 0
    # FX bug fix: paintPrestige expects h.prestige as an OBJECT with
    # count/rank/rank_name/next_name/total/level_need/ready/bonuses/keeps/loses.
    # The flat int row["prestige"] = 5 was failing paintPrestige's
    # typeof === "object" check so pData stayed null; every viewer saw
    # "No mark yet" permanently.
    var _prestige_count: int = _sn.prestige(id) if _sn else 0
    var _prestige_tier: String = _sn.tier(id) if _sn else "newcomer"
    var _rank: int = PRESTIGE_TIER_ORDER.find(_prestige_tier)
    if _rank < 0:
        _rank = 0
    var _next_name: String = ""
    if _rank < PRESTIGE_TIER_ORDER.size() - 1:
        _next_name = PRESTIGE_TIER_ORDER[_rank + 1]
    row["prestige"] = {
        "count": _prestige_count,
        "rank": _rank,
        "rank_name": _prestige_tier,
        "next_name": _next_name,
        "total": PRESTIGE_TIER_ORDER.size() - 1,  # 4 climbable ranks above newcomer
        "level_need": 10,                  # FX-launch: prestige requires hero level 10 (was 0, showed nonsense "Reach level 0")
        "ready": false,                    # no prestige action wired yet
        "bonuses": [],
        "keeps": [],
        "loses": [],
    }
    # Keep the flat tier string so other consumers that look at
    # row.prestige_tier still work.
    row["prestige_tier"] = _prestige_tier
    row["season_days_left"] = _sn.days_remaining() if _sn else 0
    # S278 (additive): deeds & title fields for the hub Deeds panel.
    var _ach: Node = town.get_node("Achievements") if town and town.has_node("Achievements") else null
    if _ach:
        _ach.check_all(id)  # scan stats, award any new deeds
        var _ad: Dictionary = _ach.hero_snapshot(id)
        row["deeds_earned"] = _ad.get("deeds_earned", 0)
        row["deeds_total"] = _ad.get("deeds_total", 0)
        row["title"] = _ad.get("title", "")
        row["deeds_recent"] = _ad.get("deeds_recent", [])
    else:
        row["deeds_earned"] = 0
        row["deeds_total"] = 0
        row["title"] = ""
        row["deeds_recent"] = []
    # FX-27: the full deed list in the shape the hub Deeds tab reads (h.deeds[]), alongside the S278 counters
    if _ach and _ach.has_method("deed_progress"):
        var _dl: Array = []
        for dd in _ach.deed_progress(id):
            var _earned: bool = bool(dd.get("earned", false))
            var _row := {"name": String(dd.get("name", "")), "earned": _earned, "hidden": bool(dd.get("hidden", false)),
                    "how": String(dd.get("desc", "")), "n": int(dd.get("progress", 0)), "total": int(dd.get("threshold", 0))}
            if _earned and float(dd.get("earned_at", 0.0)) > 0.0:
                _row["earned_on"] = Time.get_date_string_from_unix_time(int(dd.get("earned_at", 0.0)))
            _dl.append(_row)
        row["deeds"] = _dl
    # FX-27: bank balance (bank.gd hero_snapshot) and the starter-kit flag (starter_kit.gd sets h.kit_given)
    var _bk: Node = town.get_node("Bank") if town and town.has_node("Bank") else null
    row["bank_balance"] = int(_bk.hero_snapshot(id).get("bank_balance", 0)) if _bk and _bk.has_method("hero_snapshot") else 0
    row["kit_given"] = bool(h.get("kit_given", false))
    row["fishing"] = _fishing_row(String(h.get("name", "")))
    # FX-37: the hub's Reputation tab reads h.reputation = {npc: points} (the roster's per-townsperson count, which the snapshot never published);
    # the guild standings (FX-37 module) ride as h.rep = {bellmire|dark_guild: {standing, tier, label}}
    var _npcrep: Variant = h.get("reputation", {})
    row["reputation"] = (_npcrep as Dictionary).duplicate() if _npcrep is Dictionary else {}
    var _rp: Node = town.reputation if town and town.get("reputation") != null else null
    row["rep"] = _rp.hero_snapshot(id) if _rp and _rp.has_method("hero_snapshot") else {}
    # FX-38: per-category spend totals plus "total" (hub reads h.gold_sinks)
    var _gs: Node = town.gold_sinks if town and town.get("gold_sinks") != null else null
    row["gold_sinks"] = _gs.hero_snapshot(id) if _gs and _gs.has_method("hero_snapshot") else {}
    # FX-54: the Ledger of Things - three arrays of {known, ...} for the hub Encyclopedia panel
    var _en: Node = town.encyclopedia if town and town.get("encyclopedia") != null else null
    if _en and _en.has_method("hero_snapshot"):
        row.merge(_en.hero_snapshot(id))
    # FX-39: this hero's dice record and whether they can sit down (hub reads h.dice)
    var _dt: Node = town.dice_table if town and town.get("dice_table") != null else null
    row["dice"] = _dt.hero_snapshot(id) if _dt and _dt.has_method("hero_snapshot") else {}
    # S279 (additive): crafting stats for the hub Crafting panel.
    var _cr: Node = town.get_node("Crafting") if town and town.has_node("Crafting") else null
    if _cr:
        var _cd: Dictionary = _cr.hero_snapshot(id)
        row["craft_total"] = _cd.get("craft_total", 0)
        var _cp: Dictionary = _cr.panel_snapshot(id)      # FX-55: recipes at the smithy's level, stash, forged shelf
        row["craft_recipes"] = _cp["recipes"]
        row["smithy_level"] = _cp["smithy_level"]
        row["craft_stash"] = _cp["stash"]
        if town.get("exchange") != null:
            row["sellable"] = town.exchange.sellable(id)
        row["craft_forged"] = _cp["forged"]
        row["craft_forge"] = _cd.get("craft_forge", 0)
        row["craft_armour"] = _cd.get("craft_armour", 0)
        row["craft_brew"] = _cd.get("craft_brew", 0)
        row["craft_oil"] = _cd.get("craft_oil", 0)
        row["craft_repair"] = _cd.get("craft_repair", 0)
        row["craft_level"] = _cd.get("craft_level", 0)
    else:
        row["craft_total"] = 0
        row["craft_forge"] = 0
        row["craft_armour"] = 0
        row["craft_brew"] = 0
        row["craft_oil"] = 0
        row["craft_repair"] = 0
        row["craft_level"] = 0
    # S280 (additive): scouting stats for the hub Scout panel.
    var _sc: Node = town.get_node("Scout") if town and town.has_node("Scout") else null
    if _sc:
        var _sd: Dictionary = _sc.hero_snapshot(id)
        row["scout_total"] = _sd.get("scout_total", 0)
        row["scout_out"] = _sd.get("scout_out", "")
        row["scout_region"] = _sd.get("scout_region", "")
        row["scout_time_left"] = _sd.get("scout_time_left", 0)
        row["scout_done"] = _sd.get("scout_done", false)
        row["scout_cooldown"] = _sd.get("scout_cooldown", 0)
        # FX bug fix: derive the fields the hub Scout tab actually reads.
        # paintScout() expects:
        #   scout_status: "ready" | "away" | "back" | null
        #   scout_return_in: human-readable time-until-return
        # Without these, every viewer saw "The scouts have not reported in yet"
        # regardless of real scout state.
        var _tleft: int = int(_sd.get("scout_time_left", 0))
        var _out_id: String = String(_sd.get("scout_out", ""))
        var _done: bool = bool(_sd.get("scout_done", false))
        if _out_id == "":
            if _tleft == 0 and int(_sd.get("scout_total", 0)) > 0:
                row["scout_status"] = "ready"
            else:
                row["scout_status"] = null
            row["scout_return_in"] = ""
        else:
            if _done:
                row["scout_status"] = "back"
                row["scout_return_in"] = ""
            else:
                row["scout_status"] = "away"
                if _tleft >= 60:
                    row["scout_return_in"] = "%d min" % ((_tleft + 30) / 60)
                else:
                    row["scout_return_in"] = "%d sec" % _tleft
    else:
        row["scout_total"] = 0
        row["scout_out"] = ""
        row["scout_region"] = ""
        row["scout_time_left"] = 0
        row["scout_done"] = false
        row["scout_cooldown"] = 0
        row["scout_status"] = null
        row["scout_return_in"] = ""
    # S281 (additive): bounty stats for the hub Bounty panel.
    var _bn: Node = town.get_node("Bounty") if town and town.has_node("Bounty") else null
    if _bn:
        var _bd: Dictionary = _bn.hero_snapshot(id)
        row["bounty_total"] = _bd.get("bounty_total", 0)
        row["bounty_active"] = _bd.get("bounty_active", "")
        row["bounty_name"] = _bd.get("bounty_name", "")
        row["bounty_progress"] = _bd.get("bounty_progress", 0)
        row["bounty_target"] = _bd.get("bounty_target", 0)
        row["bounty_done"] = _bd.get("bounty_done", false)
        row["bounties"] = _bn.history_snapshot(id)      # FX-53: hub History card reads h.bounties (last 12, newest first)
    else:
        row["bounty_total"] = 0
        row["bounty_active"] = ""
        row["bounty_name"] = ""
        row["bounty_progress"] = 0
        row["bounty_target"] = 0
        row["bounty_done"] = false
        row["bounties"] = []
    # S284 (additive): rally stats for the hub Rally panel.
    var _rl: Node = town.get_node("Rally") if town and town.has_node("Rally") else null
    if _rl and _rl.has_method("hero_snapshot"):
        var _rd: Dictionary = _rl.hero_snapshot(id)
        row["rally_total"] = _rd.get("rally_total", 0)
        row["rally_in"] = _rd.get("rally_in", false)
        row["rally_blows"] = _rd.get("rally_blows", 0)
    else:
        row["rally_total"] = 0
        row["rally_in"] = false
        row["rally_blows"] = 0
    # S285 (additive): spectator bet stats for the hub.
    var _bt: Node = town.get_node("Bets") if town and town.has_node("Bets") else null
    if _bt and _bt.has_method("hero_snapshot"):
        var _bd: Dictionary = _bt.hero_snapshot(id)
        row["bet_active"] = _bd.get("bet_active", false)
        row["bet_option"] = _bd.get("bet_option", "")
        row["bet_amount"] = _bd.get("bet_amount", 0)
        row["bets"] = _bd.get("bets", [])      # FX-23: the hub's "your bets" rows
    else:
        row["bet_active"] = false
        row["bet_option"] = ""
        row["bet_amount"] = 0
    # S286 (additive): retreat stats for the hub Retreat panel.
    var _rt: Node = town.get_node("Retreat") if town and town.has_node("Retreat") else null
    if _rt and _rt.has_method("hero_snapshot"):
        var _rd2: Dictionary = _rt.hero_snapshot(id)
        row["retreat_in_scar"] = _rd2.get("retreat_in_scar", false)
        row["retreat_ready"] = _rd2.get("retreat_ready", false)
        row["retreat_cooldown"] = _rd2.get("retreat_cooldown", 0)
        row["retreat_cost"] = _rd2.get("retreat_cost", 0)
        row["retreat_party"] = _rd2.get("retreat_party", "")
        row["retreat_pending"] = _rd2.get("retreat_pending", false)
    else:
        row["retreat_in_scar"] = false
        row["retreat_ready"] = false
        row["retreat_cooldown"] = 0
        row["retreat_cost"] = 0
        row["retreat_party"] = ""
        row["retreat_pending"] = false
    # S287 (additive): viewer shop stats for the hub.
    var _vs2: Node = town.get_node("ViewerShop") if town and town.has_node("ViewerShop") else null
    if _vs2 and _vs2.has_method("hero_snapshot"):
        var _vd: Dictionary = _vs2.hero_snapshot(id)
        row["shop_open"] = _vd.get("shop_open", false)
        row["shop_stock_count"] = _vd.get("shop_stock_count", 0)
        row["shop_listings"] = _vd.get("shop_listings", [])
        row["shop_sales_total"] = _vd.get("shop_sales_total", 0)
        row["shop_gold_earned"] = _vd.get("shop_gold_earned", 0)
        row["stall_name"] = _vd.get("stall_name", "")      # FX-24: the hub's "your stall" fields
        row["stall_open"] = _vd.get("stall_open", false)
        row["stall_stock"] = _vd.get("stall_stock", [])
        row["stall_earned"] = _vd.get("stall_earned", 0)
        row["stall_history"] = _vd.get("stall_history", [])
    else:
        row["shop_open"] = false
        row["shop_stock_count"] = 0
        row["shop_listings"] = []
        row["shop_sales_total"] = 0
        row["shop_gold_earned"] = 0
    # S288 (additive): shadow hall per-hero stats.
    var _sh2: Node = town.get_node("ShadowHall") if town and town.has_node("ShadowHall") else null
    if _sh2 and _sh2.has_method("hero_snapshot"):
        var _shd: Dictionary = _sh2.hero_snapshot(id)
        row["shadow_duel_wins"] = _shd.get("shadow_duel_wins", 0)
        row["shadow_duel_losses"] = _shd.get("shadow_duel_losses", 0)
        row["shadow_jobs_done"] = _shd.get("shadow_jobs_done", 0)
        row["shadow_confiscations"] = _shd.get("shadow_confiscations", 0)
    else:
        row["shadow_duel_wins"] = 0
        row["shadow_duel_losses"] = 0
        row["shadow_jobs_done"] = 0
        row["shadow_confiscations"] = 0
    # S282 (additive): notification stats for the hub.
    var _nn: Node = town.get_node("Notifications") if town and town.has_node("Notifications") else null
    if _nn:
        var _nd: Dictionary = _nn.hero_snapshot(h)
        row["notify_unread"] = _nd.get("notify_unread", 0)
        row["notify_total"] = _nd.get("notify_total", 0)
        row["notify_recent"] = _nd.get("notify_recent", [])
    else:
        row["notify_unread"] = 0
        row["notify_total"] = 0
        row["notify_recent"] = []
    # FX-27: the hub Notices tab reads h.notices[] ({kind, notify_type, text, read, ago}); built from the same stored notes
    var _nlist: Array = []
    for nt in row["notify_recent"]:
        var _age := maxi(0, int(Time.get_unix_time_from_system()) - int(nt.get("at", 0)))
        var _ago := "just now" if _age < 60 else ("%d min ago" % (_age / 60) if _age < 3600 else ("%d h ago" % (_age / 3600) if _age < 86400 else "%d d ago" % (_age / 86400)))
        _nlist.append({"kind": "hero", "notify_type": String(nt.get("type", "general")), "text": String(nt.get("text", "")),
                "read": bool(nt.get("read", false)), "ago": _ago})
    row["notices"] = _nlist
    # S283 (additive): training ground stats for the hub.
    var _tg: Node = town.get_node("TrainingGround") if town and town.has_node("TrainingGround") else null
    if _tg:
        var _td: Dictionary = _tg.hero_snapshot(id)
        row["training_in"] = _td.get("training_in", false)
        row["training_graduated"] = _td.get("training_graduated", false)
        row["training_visits"] = _td.get("training_visits", 0)
        row["training_lessons_done"] = _td.get("training_lessons_done", 0)
        # FX bug fix: snapshot_pub was reading training_l_* from _td, but
        # TrainingGround.hero_snapshot() publishes training_lesson_* keys.
        # The .get(..., false) fallback was firing every time, so every
        # viewer saw all lessons as "not done" regardless of real state.
        row["training_l_move"] = _td.get("training_lesson_move", false)
        row["training_l_strike"] = _td.get("training_lesson_strike", false)
        row["training_l_guard"] = _td.get("training_lesson_guard", false)
        row["training_l_potion"] = _td.get("training_lesson_potion", false)
        row["training_l_gear"] = _td.get("training_lesson_gear", false)
        row["training_l_party"] = _td.get("training_lesson_party", false)
    else:
        row["training_in"] = false
        row["training_graduated"] = false
        row["training_visits"] = 0
        row["training_lessons_done"] = 0
        row["training_l_move"] = false
        row["training_l_strike"] = false
        row["training_l_guard"] = false
        row["training_l_potion"] = false
        row["training_l_gear"] = false
        row["training_l_party"] = false
    # FX bug fix: Inn panel (H102) was reading h.room_tier/room_cap/room_used/
    # room_items/room_cost but inn.gd never had a hero_snapshot. Every viewer
    # saw "The inn has not reported in yet." permanently. inn.gd now publishes
    # the fields paintBody's innSection expects.
    var _inn: Node = town.get_node("Inn") if town and town.has_node("Inn") else null
    if _inn and _inn.has_method("hero_snapshot"):
        var _id: Dictionary = _inn.hero_snapshot(id)
        row["room_tier"] = _id.get("room_tier", 0)
        row["room_cap"] = _id.get("room_cap", 0)
        row["room_used"] = _id.get("room_used", 0)
        row["room_items"] = _id.get("room_items", [])
        row["room_cost"] = _id.get("room_cost", 0)
    else:
        row["room_tier"] = 0
        row["room_cap"] = 0
        row["room_used"] = 0
        row["room_items"] = []
        row["room_cost"] = 0
    var m: Dictionary = _mem.get(id, {})
    if String(m.get("seen", "")) != "":
        row["last_seen"] = String(m["seen"])
    var ev: Array = []
    for e: Dictionary in (m.get("ev", []) as Array):
        ev.append(e.duplicate())
    row["events"] = ev
    return row

# ---------------------------------------------------------------- D59: the character sheet (hub H20)

## v4, additive. What H20's sheet asks for that the game ALREADY knows, and nothing it
## does not: no off-hand (the class's shield / book / quiver is a model, not an item the
## game names), no background, alignment, skills, spells or hit dice (no such systems).
## acc slot -> the sheet's slot key; `hat` is the one cosmetic that sits in a body slot
const GEAR_SLOT := {"gloves": "hands", "boots": "feet", "cloak": "cloak", "amulet": "neck", "ring": "ring"}
const EVENT_MAX := 6                # per hero, newest first
const EVENT_LINE := 90
const MEM_FILE := "user://snapshot_heroes.json"
var mem_file := MEM_FILE            # tests point this elsewhere
var _mem: Dictionary = {}           # user_id -> {"sig": {...}, "seen": iso or "", "ev": [{t, s, at}]}
var _mem_seeded := false
var _hero_scan_t := 0.0

## what a hero is wearing, keyed the way H20 draws it. Only the slots that are real;
## an empty slot is OMITTED (the hub draws it empty, which is the truth).
func _gear(r: Roster, h: Dictionary) -> Dictionary:
    var g := {}
    if int(h.get("weapon", 0)) > 0:
        g["main_hand"] = clean_name(r.weapon_name(h))
    var at := clampi(int(h.get("armour", 0)), 0, Roster.ARMOUR.size() - 1)
    g["body"] = clean_name(r.armour_name(h))
    var acc: Dictionary = h.get("acc", {})
    for slot in acc:
        if GEAR_SLOT.has(String(slot)):
            var nm := String(Roster.item(String(acc[slot])).get("name", ""))
            if nm != "":
                g[GEAR_SLOT[String(slot)]] = clean_name(nm)
    var cos: Dictionary = h.get("cos", {})
    if cos.has("hat"):
        var hn := String(Roster.item(String(cos["hat"])).get("name", ""))
        if hn != "":
            g["head"] = clean_name(hn)
    return g

## every hero in a delving party right now: user_id -> {hp, max, status}
func _delvers() -> Dictionary:
    var out := {}
    if town == null:
        return out
    for c in town.get_children():
        if not (c is Delve):
            continue
        var d: Delve = c
        if d.party.is_empty():
            continue
        for m: Dictionary in d.party:
            var h: Dictionary = m.get("h", {})
            var id := String(h.get("id", ""))
            if id == "":
                continue
            var hp := maxf(0.0, float(m.get("hp", 0.0)))
            var mx := maxf(1.0, float(m.get("max", 1.0)))
            var st := "delving"
            if hp <= 0.0:
                st = "fallen"
            elif hp < mx:
                st = "wounded"
            out[id] = {"hp": int(ceil(hp)), "max": int(ceil(mx)), "status": st}
    return out

## the state the game already holds: in a delving party (delving / wounded / fallen),
## else walking the town ("in town"). Nothing else is claimed.
static func _status(id: String, delv: Dictionary) -> String:
    if delv.has(id):
        return String(delv[id]["status"])
    return "in town"

func _sig(r: Roster, h: Dictionary, st: String) -> Dictionary:
    return {"level": int(h.get("level", 1)), "xp": int(h.get("xp", 0)), "gold": int(h.get("gold", 0)),
        "kills": int(h.get("kills", 0)), "deepest": int(h.get("deepest", 0)), "delves": int(h.get("delves", 0)),
        "weapon": int(h.get("weapon", 0)), "armour": int(h.get("armour", 0)),
        "potions": int(h.get("potions", 0)), "oil": int(h.get("oil", 0)),
        "owned": (h.get("owned", []) as Array).duplicate(), "status": st}

func _event(m: Dictionary, kind: String, text: String, at: String) -> void:
    var s := clean_line(text)
    if s.length() > EVENT_LINE:
        s = s.left(EVENT_LINE - 1).strip_edges() + "…"
    var ev: Array = m.get("ev", [])
    ev.push_front({"t": kind, "s": s, "at": at})
    if ev.size() > EVENT_MAX:
        ev.resize(EVENT_MAX)
    m["ev"] = ev

## once a second: compare every living hero with what we saw last. A change of any
## tracked number stamps their last-seen; the changes that are news become their own
## events. Heroes present at the very first scan are seeded silently (no invented past).
func scan_heroes() -> void:
    var r: Roster = town.get("roster") if town else null
    if r == null:
        return
    var at := Time.get_datetime_string_from_system(true) + "Z"
    var delv := _delvers()
    var live := {}
    for id: String in r.heroes:
        var h: Dictionary = r.heroes[id]
        if not bool(h.get("alive", false)):
            continue
        live[id] = true
        var st := _status(id, delv)
        var now := _sig(r, h, st)
        if not _mem.has(id):
            _mem[id] = {"sig": now, "seen": "", "ev": []}
            if _mem_seeded:
                _mem[id]["seen"] = at
                _event(_mem[id], "enlist", "Enlisted: %s %s." % [Roster.species_of(h), String(h.get("class", ""))], at)
            continue
        var m: Dictionary = _mem[id]
        var was: Dictionary = m["sig"]
        if was == now:
            continue
        m["seen"] = at
        if int(now["level"]) > int(was.get("level", 1)):
            _event(m, "level", "Reached level %d." % int(now["level"]), at)
        if int(now["deepest"]) > int(was.get("deepest", 0)):
            _event(m, "depth", "New deepest: floor %d." % int(now["deepest"]), at)
        if int(now["delves"]) > int(was.get("delves", 0)):
            var k := int(now["kills"]) - int(was.get("kills", 0))
            _event(m, "delve", "Came home from a delve with %d kill%s." % [k, "" if k == 1 else "s"], at)
        if int(now["weapon"]) > int(was.get("weapon", 0)):
            _event(m, "gear", "Took up %s." % r.weapon_name(h), at)
        if int(now["armour"]) > int(was.get("armour", 0)):
            var an := r.armour_name(h)
            _event(m, "gear", "Now wears %s." % an, at)
        var had: Array = was.get("owned", [])
        for key in (now["owned"] as Array):
            if not had.has(key):
                _event(m, "find", "Got %s." % String(Roster.item(String(key)).get("name", key)), at)
        if String(now["status"]) != String(was.get("status", "")) and String(now["status"]) == "delving" \
                and String(was.get("status", "")) == "in town":
            _event(m, "delve", "Went down into the dungeon.", at)
        m["sig"] = now
    for id in _mem.keys():
        if not live.has(id):
            _mem.erase(id)          # fallen or gone: the fallen row carries their end
    _mem_seeded = true

func _load_mem() -> void:
    if not FileAccess.file_exists(mem_file):
        return
    var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(mem_file))
    if typeof(j) != TYPE_DICTIONARY or typeof(j.get("heroes")) != TYPE_DICTIONARY:
        return
    for id in j["heroes"]:
        var m: Variant = j["heroes"][id]
        if typeof(m) != TYPE_DICTIONARY or typeof(m.get("sig")) != TYPE_DICTIONARY:
            continue
        var sig: Dictionary = m["sig"]
        for k in sig:       # JSON brings numbers back as floats; the sig compares ints
            if typeof(sig[k]) == TYPE_FLOAT:
                sig[k] = int(sig[k])
        _mem[String(id)] = {"sig": sig, "seen": String(m.get("seen", "")),
            "ev": (m.get("ev", []) as Array).slice(0, EVENT_MAX)}
    _mem_seeded = true      # a remembered roster: heroes new since then are news

func save_mem() -> void:
    var f := FileAccess.open(mem_file, FileAccess.WRITE)
    if f:
        f.store_string(JSON.stringify({"v": 1, "heroes": _mem}))

# ---------------------------------------------------------------- the send

## One upsert, fire and forget. False when it could not even start (off, or one in flight).
func publish() -> bool:
    if not enabled or _http == null:
        return false
    if _busy:
        _note("busy", "SNAPSHOT: last publish still in flight - skipping this beat")
        return false
    save_mem()
    var body := JSON.stringify([{"id": 1, "payload": build_payload(),
        "updated_at": Time.get_datetime_string_from_system(true) + "Z"}])
    last_bytes = body.length()
    var hd := PackedStringArray([
        "apikey: " + _key,
        "Authorization: Bearer " + _key,
        "Content-Type: application/json",
        "Prefer: resolution=merge-duplicates,return=minimal",
        "User-Agent: " + USER_AGENT,
    ])
    if dry:
        var dump_to := OS.get_environment("JESTS_SNAPSHOT_DUMP")      # FX-21 verification: the last payload, to a file
        if dump_to != "":
            var df := FileAccess.open(dump_to, FileAccess.WRITE)
            if df != null:
                df.store_string(body)
                df.close()
            var rx := RegEx.create_from_string("\"errand\":\"[^\"]")
            if rx.search(body) != null:        # a hero row with an errand in progress
                var hf := FileAccess.open(dump_to.replace(".json", "_hero.json"), FileAccess.WRITE)
                if hf != null:
                    hf.store_string(body)
                    hf.close()
            if body.contains("\"bet_round\":true") and body.contains("\"bet_active\":true"):      # FX-23: a live round with a viewer's wager on it
                var tf := FileAccess.open(dump_to.replace(".json", "_bets.json"), FileAccess.WRITE)
                if tf != null:
                    tf.store_string(body)
                    tf.close()
            if body.contains("\"viewer_stalls\":[{") and body.contains("\"stall_name\":\"") and body.contains("\"stall_open\":true"):      # FX-24: a live street with a viewer's stall in it
                var vf := FileAccess.open(dump_to.replace(".json", "_stalls.json"), FileAccess.WRITE)
                if vf != null:
                    vf.store_string(body)
                    vf.close()
            if body.contains("\"shadow_hall\":true"):      # FX-22: keep the last snapshot with a Dark Guild member
                var sf := FileAccess.open(dump_to.replace(".json", "_shadow.json"), FileAccess.WRITE)
                if sf != null:
                    sf.store_string(body)
                    sf.close()
            if body.contains("\"status\":\"taken\""):      # keep the last snapshot with a job in progress
                var bf := FileAccess.open(dump_to.replace(".json", "_busy.json"), FileAccess.WRITE)
                if bf != null:
                    bf.store_string(body)
                    bf.close()
        _on_done(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), PackedByteArray())
        return true
    var err := _http.request(url + TABLE_PATH, hd, HTTPClient.METHOD_POST, body)
    if err != OK:
        failed += 1
        _note("start", "SNAPSHOT: request did not start (error %d)" % err)
        return false
    _busy = true
    return true

func _on_done(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
    _busy = false
    last_code = code
    if result == HTTPRequest.RESULT_SUCCESS and code >= 200 and code < 300:
        sent += 1
        last_note = "ok"
        if sent == 1:
            print("SNAPSHOT: first publish ok (%d, %d bytes)%s" % [code, last_bytes, " [DRY-RUN: not sent]" if dry else ""])
        elif sent % 10 == 0:                        # FX-19 J: a heartbeat every 10th publish, with the size delta
            print("SNAPSHOT: publish #%d ok (%d, %d bytes, delta %+d)%s" % [sent, code, last_bytes, last_bytes - _hb_bytes, " [DRY-RUN: not sent]" if dry else ""])
            _hb_bytes = last_bytes
        if sent == 1:
            _hb_bytes = last_bytes
    else:
        failed += 1
        var txt := body.get_string_from_utf8().left(300)
        last_note = "result %d code %d %s" % [result, code, txt]
        print("SNAPSHOT: publish #%d FAILED (%d, %s)" % [sent + failed, code, txt.left(80)])   # FX-19 J: every failure is logged
        if code == 403 and txt.findn("browser") >= 0:
            _note("403b", "SNAPSHOT: 403 'secret key in browser' - the User-Agent is browser-like; it must stay " + USER_AGENT)
        else:
            _note("fail%d" % code, "SNAPSHOT: publish failed - " + last_note)
    published.emit(code)

## FX-19 F: audit row for a channel-point reclaim (service key, so RLS does not apply). Fire and forget.
func post_reclaim_audit(viewer_id: String, bag_ref: String, ok: bool, cost: int) -> void:
    if not enabled or _key == "":
        print("[RECLAIM-AUDIT] snapshot publisher off - row not written")
        return
    var row := {"viewer_id": viewer_id, "bag_id": null, "bag_ref": (bag_ref if bag_ref != "" else null),
            "status": "completed" if ok else "refunded", "channel_points_cost": cost}
    var h := HTTPRequest.new()
    h.use_threads = true
    h.timeout = TIMEOUT
    add_child(h)
    h.request_completed.connect(func(result: int, code: int, _hd: PackedStringArray, body: PackedByteArray) -> void:
        print("[RECLAIM-AUDIT] status=", row["status"], " bag_ref=", row["bag_ref"], " http=", code, " ", body.get_string_from_utf8().left(120))
        h.queue_free())
    var hd := PackedStringArray(["apikey: " + _key, "Authorization: Bearer " + _key,
            "Content-Type: application/json", "Prefer: return=minimal", "User-Agent: " + USER_AGENT])
    var err := h.request(url + "/rest/v1/reclaim_requests", hd, HTTPClient.METHOD_POST, JSON.stringify(row))
    if err != OK:
        print("[RECLAIM-AUDIT] request did not start (", err, ")")

## a warning printed once per kind, so a dead network does not flood the log
func _note(kind: String, text: String) -> void:
    if _warned.has(kind):
        return
    _warned[kind] = true
    push_warning(text)

## ability id -> seconds until ready, for a hero who is below right now; {} otherwise
func _cooldowns(uid: String) -> Dictionary:
    if town == null:
        return {}
    var all: Array = [town.get("delve")]
    var solos = town.get("solo_delves")
    if solos is Dictionary and (solos as Dictionary).has(uid):
        all.append(solos[uid])
    for d in all:
        if d == null or not is_instance_valid(d):
            continue
        for m in d.party:
            if String(m.get("uid", "")) == uid and m.has("cd"):
                var out := {}
                for k in m["cd"]:
                    var left := int(ceil(float(m["cd"][k])))
                    if left > 0:
                        out[String(k)] = left
                return out
    return {}
