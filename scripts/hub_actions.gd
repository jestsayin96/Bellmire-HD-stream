class_name HubActions
extends Node
## S169 (sup-nov27-2340, Option A): the ENGINE half of the hub's order desk. The hub WRITES
## requests into public.hub_actions (schema: docs/hub/hub_actions_schema.sql); this node
## POLLS them, decides, and writes back status + a short result.
##
## AN ACTION IS A REQUEST, NOT A RESULT. Every accepted row is turned into the SAME chat
## command the viewer could have typed and run through town.chat_line(twitch_id, ...) - the
## one entry point chat itself uses - so a queued row obeys every rule, cost, gate and
## cooldown a chat command obeys and can never bypass one. Nothing is posted to Twitch: the
## town's answer goes into the row's `result`, not into chat.
##
## Status vocabulary (the schema's): queued -> done | refused | expired.
##  - done     = the town took the request and answered; `result` is the town's own words
##               (which may still be a "you cannot afford that" - the rule decided, not us).
##  - refused  = turned away before dispatch: unknown kind, bad args, bad id, no hero, or a
##               kind the engine does not offer from the hub yet (sell).
##  - expired  = still queued after EXPIRE_S (the game was off, or the viewer kept hitting
##               the chat cooldown). Swept server-side by one PATCH per poll.
## A cooldown hit (chat_line answers "") leaves the row QUEUED for the next poll.
##
## THE TABLE MAY NOT EXIST YET. A 404/400 on the poll marks the desk closed, says so ONCE,
## and backs off to CLOSED_RETRY - it never errors on every beat. Same key file as
## SnapshotPublisher (user://supabase.json, service key, never in the repo); no key = off.
## Starts in play only, beside the snapshot, under the same JESTS_NO_TWITCH guard.

const KEY_FILE := "user://supabase.json"
const POLL_EVERY := 5.0
const FIRST := 25.0
const CLOSED_RETRY := 300.0
const TIMEOUT := 15.0
const BATCH := 5
const EXPIRE_S := 600
const RESULT_MAX := 200
const ARG_MAX := 40
const USER_AGENT := "BellmireHD/1.0"
const KINDS := ["guild_found", "guild_join", "guild_leave", "guild_deposit", "guild_withdraw", "enlist", "hero", "wear", "dye", "sell", "buy", "respec", "reroll", "specialize",
    "party_invite", "party_join", "party_leave", "quest_accept", "bank_deposit", "bank_withdraw",
    "starter_claim", "shadow_join", "shadow_leave", "room_rent", "room_store", "room_take", "room_upgrade", "checkin", "errand_accept", "craft", "scout", "bounty", "bounty_check", "bounty_claim", "bounty_abandon", "notify_read", "train", "train_leave", "train_lesson", "train_graduate", "train_skip", "rally_join", "rally_leave", "bet_place", "bet_check", "pet_pick", "pet_name", "order_join", "order_job", "order_leave", "retreat", "retreat_cancel", "retreat_status", "shop_open", "shop_close", "shop_stock", "shop_unstock", "shop_browse", "shop_buy", "shadow_duel", "shadow_confiscate", "shadow_job", "shadow_status", "dice_throw", "bail"]
## hub counter word -> chat verb (and whether the item word rides along)
const COUNTERS := {"forge": ["forge", true], "armoury": ["armoury", false], "armory": ["armoury", false],
    "brew": ["brew", true], "repair": ["repair", false], "oil": ["oil", true]}

var key_file := KEY_FILE
var enabled := false
var closed := false
var url := ""
var town: Node
var _key := ""
var _http: HTTPRequest
var _t := FIRST
var _busy := false
var _out: Array = []            # pending requests: [path, body] (body "GET" = the poll)
var _said_closed := false
var backlog := -1               # FX-45: queued rows waiting on the desk (-1 = not counted yet); the hub warns above BACKLOG_WARN
const BACKLOG_WARN := 50

func setup(t: Node) -> void:
    town = t
    _load_key()
    if not enabled:
        print("HUB ACTIONS off: no service key in %s" % key_file)
        return
    _http = HTTPRequest.new()
    _http.name = "HubActionsHTTP"
    _http.use_threads = true
    _http.timeout = TIMEOUT
    add_child(_http)
    _http.request_completed.connect(_on_done)
    print("HUB ACTIONS on: polling every %d s" % int(POLL_EVERY))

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

func _headers() -> PackedStringArray:
    return PackedStringArray(["apikey: " + _key, "Authorization: Bearer " + _key,
        "Content-Type: application/json", "User-Agent: " + USER_AGENT, "Prefer: return=minimal"])

func _process(delta: float) -> void:
    if not enabled or _busy:
        return
    if not _out.is_empty():
        var job: Array = _out.pop_front()
        _send(String(job[0]), String(job[1]))
        return
    _t -= delta
    if _t > 0.0:
        return
    _t = CLOSED_RETRY if closed else POLL_EVERY
    if not closed:
        _sweep_expired()
    _out.append(["/rest/v1/hub_actions?status=eq.queued&order=created_at.asc&limit=%d&select=id,twitch_id,viewer_login,kind,args" % BATCH, "GET"])

func _sweep_expired() -> void:
    var cut := Time.get_datetime_string_from_unix_time(int(Time.get_unix_time_from_system()) - EXPIRE_S) + "Z"
    _out.append(["/rest/v1/hub_actions?status=eq.queued&created_at=lt." + cut.uri_encode(),
        JSON.stringify({"status": "expired", "result": "The town did not get to this in time - file it again.",
            "updated_at": _now_iso()})])

func _send(path: String, body: String) -> void:
    var method := HTTPClient.METHOD_PATCH
    if body == "GET":
        method = HTTPClient.METHOD_GET
        body = ""
    _busy = true
    var hdrs := _headers()
    if method == HTTPClient.METHOD_GET:
        hdrs = PackedStringArray(["apikey: " + _key, "Authorization: Bearer " + _key,
            "Content-Type: application/json", "User-Agent: " + USER_AGENT, "Prefer: count=exact"])   # FX-45: the poll also asks for the queue length
    var err := _http.request(url + path, hdrs, method, body)
    if err != OK:
        _busy = false

func _on_done(res: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
    _busy = false
    if res != HTTPRequest.RESULT_SUCCESS:
        return
    if code == 404 or code == 400:
        if not closed:
            closed = true
            _out.clear()
            if not _said_closed:
                _said_closed = true
                print("HUB ACTIONS: the order desk table is not there yet (HTTP %d) - retrying every %d s" % [code, int(CLOSED_RETRY)])
        return
    if code < 200 or code >= 300:
        return
    if closed:
        closed = false
        print("HUB ACTIONS: the order desk is open")
    for hd in _h:                    # FX-45: "content-range: 0-4/137" on the poll answer = 137 queued
        var low := String(hd).to_lower()
        if low.begins_with("content-range:") and low.contains("/"):
            var tail := low.get_slice("/", 1).strip_edges()
            if tail.is_valid_int():
                backlog = int(tail)
    var txt := body.get_string_from_utf8()
    if txt.strip_edges() == "":
        return                       # S181: a PATCH answer (return=minimal) is empty - parsing it logged an ERROR per row
    var j: Variant = JSON.parse_string(txt)
    if typeof(j) != TYPE_ARRAY:
        return                       # a PATCH answer (return=minimal) - nothing to read
    for row in j:
        if typeof(row) != TYPE_DICTIONARY:
            continue
        var v := decide(row)
        if v.is_empty():
            continue                 # cooldown: stays queued for the next poll
        var id := int(row.get("id", 0))
        if id <= 0:
            continue
        _out.append(["/rest/v1/hub_actions?id=eq.%d&status=eq.queued" % id,
            JSON.stringify({"status": v["status"], "result": v["result"], "updated_at": _now_iso()})])

## FX-45: what the snapshot publishes - the queue length, so the hub can warn when the desk falls behind.
func backlog_data() -> Dictionary:
    if backlog < 0:
        return {}
    return {"hub_backlog": backlog}

func _now_iso() -> String:
    return Time.get_datetime_string_from_system(true) + "Z"

# ---------------------------------------------------------------- the decision (pure, tested)

static func clean(v: Variant) -> String:
    var s := String(v if v != null else "").to_lower().strip_edges()
    var o := ""
    for ch in s:
        var c := ch.unicode_at(0)
        if (c >= 97 and c <= 122) or (c >= 48 and c <= 57) or ch in [" ", "-", "_", "'"]:
            o += ch
    while o.find("  ") >= 0:
        o = o.replace("  ", " ")
    return o.strip_edges().substr(0, ARG_MAX)

## kind + args -> the chat line the viewer could have typed, or {"refuse": why}.
static func translate(kind: String, args: Dictionary) -> Dictionary:
    # B4: the Exchange rides the stall kinds (the queue's table only admits those) with "at": "exchange"
    if String(args.get("at", "")) == "exchange" and kind in ["shop_stock", "shop_buy", "shop_unstock"]:
        var xi := int(args.get("id", 0))
        if kind == "shop_stock":
            var xn := clean(args.get("item", ""))
            var xp := int(args.get("price", 0))
            if xn == "" or xp <= 0: return {"refuse": "Name the item and set a price."}
            return {"exchange": "list", "x_item": xn, "x_price": xp, "x_qty": int(args.get("qty", 1))}
        if xi <= 0: return {"refuse": "Say which listing."}
        return {"exchange": "buy" if kind == "shop_buy" else "cancel", "x_id": xi}
    # Phase B: a supporter changes a choice on something they already own ("Claiming" from My Room)
    if kind == "achievement_claim" and args.has("supporter"):
        return {"supporter": clean(args.get("supporter", "")), "value": clean(args.get("value", ""))}
    match kind:
        "enlist":
            var c := clean(args.get("calling", args.get("class", "")))
            var p := clean(args.get("people", args.get("race", "")))
            var parts := PackedStringArray(["!enlist"])
            if c != "": parts.append(c)
            if p != "": parts.append(p)
            return {"line": " ".join(parts)}
        "hero":
            return {"line": "!hero"}
        "wear":
            var it := clean(args.get("item", ""))
            return {"line": "!wear " + it} if it != "" else {"refuse": "Name the item to wear."}
        "dye":
            var col := clean(args.get("colour", ""))
            return {"line": "!dye " + col} if col != "" else {"refuse": "Name a colour."}
        "sell":
            var sw := clean(args.get("item", args.get("name", "")))
            return {"sell": sw} if sw != "" else {"refuse": "Name what to sell."}
        "buy":
            var ctr := clean(args.get("counter", ""))
            if ctr == "" or ctr == "auto":
                # B-01: no vendor guess from the hub - the item's own NAME decides the counter.
                var bn := clean(args.get("item", ""))
                var bl := bn.to_lower()
                if bn == "":
                    return {"refuse": "Name what to buy."}
                if bl.ends_with(" steel"):
                    return {"line": "!forge"}
                if bl.ends_with(" armour") or bl.ends_with(" armor"):
                    return {"line": "!armoury"}
                var pk := Roster.potion_key(bn)
                if pk != "":
                    return {"line": "!brew " + pk}
                if bl == "flask of oil" or bl == "flask of lamp oil":
                    return {"line": "!oil"}
                return {"goods": bn}
            if not COUNTERS.has(ctr):
                return {"refuse": "No such counter. Try forge, armoury, brew, repair or oil."}
            var c: Array = COUNTERS[ctr]
            var it2 := clean(args.get("item", ""))
            return {"line": "!" + String(c[0]) + ((" " + it2) if bool(c[1]) and it2 != "" else "")}
        "respec":
            # chat's !respec takes the new CALLING; the hub's H33 form sends no box yet, so a bare
            # respec is answered by the town's own "No such calling. Try: ..." (S169, flagged to hub)
            var p := clean(args.get("calling", args.get("class", args.get("path", ""))))
            return {"line": "!respec" + ((" " + p) if p != "" else "")}
        "reroll":
            return {"line": "!reroll"}
        "specialize":
            var p2 := clean(args.get("path", ""))
            return {"line": "!specialize " + p2} if p2 != "" else {"refuse": "Name the path."}
        "party_invite", "party_join":
            var w := clean(args.get("who", "")).replace(" ", "")
            if w == "":
                return {"refuse": "Name the viewer."}
            return {"line": "!party %s %s" % [kind.substr(6), w]}
        "party_leave":
            return {"line": "!party leave"}
        "order_join", "order_job", "order_leave":
            var ok := clean(args.get("order", "")).to_lower()
            var cmd := "coven" if ok in ["witches", "coven", "witch"] else ("blades" if ok in ["assassins", "blades", "assassin"] else "")
            if cmd == "":
                return {"refuse": "Pick witches or assassins."}
            return {"line": "!%s %s" % [cmd, kind.substr(6)]}
        "pet_pick":
            var pk := clean(args.get("kind", "")).to_lower()
            return {"line": "!pet " + pk} if pk != "" else {"refuse": "Pick a familiar kind."}
        "pet_name":
            var pn := clean(args.get("name", ""))
            return {"line": "!pet name " + pn} if pn != "" else {"refuse": "Give your familiar a name."}
        "quest_accept":
            var qn := clean(args.get("quest", ""))
            return {"quest": qn} if qn != "" else {"refuse": "Name the quest."}
        "guild_found":
            var gfn := clean(args.get("name", ""))
            return {"guild": "found", "guild_arg": gfn} if gfn != "" else {"refuse": "Name the guild."}
        "guild_join":
            var gjn := clean(args.get("name", ""))
            return {"guild": "join", "guild_arg": gjn} if gjn != "" else {"refuse": "Name the guild to join."}
        "guild_leave":
            return {"guild": "leave", "guild_arg": ""}
        "guild_deposit":
            var gda := int(args.get("amount", 0))
            return {"guild": "deposit", "guild_arg": str(gda)} if gda > 0 else {"refuse": "Say how much gold to deposit."}
        "guild_withdraw":
            var gwa := int(args.get("amount", 0))
            return {"guild": "withdraw", "guild_arg": str(gwa)} if gwa > 0 else {"refuse": "Say how much gold to withdraw."}
        "bank_deposit":
            var amt := int(args.get("amount", 0))
            return {"bank": "deposit", "amount": amt} if amt > 0 else {"refuse": "Say how much gold to deposit."}
        "bank_withdraw":
            var amt2 := int(args.get("amount", 0))
            return {"bank": "withdraw", "amount": amt2} if amt2 > 0 else {"refuse": "Say how much gold to withdraw."}
        "shadow_join":
            return {"line": "!shadow join"}
        "shadow_leave":
            return {"line": "!shadow leave"}
        "starter_claim":
            return {"kit": "claim"}
        "room_rent":
            var rt := clean(args.get("tier", "")).to_lower()
            if rt == "":
                rt = "bunk"      # a bare "rent a room" takes the cheapest bed
            return {"inn": "rent", "tier": rt}
        "room_store":
            var ri := clean(args.get("item", ""))
            var ra := int(args.get("amount", 1))   # FIX-ROOMTIER: hub sends no amount -> 1
            if ri == "": return {"refuse": "Name what to store (potions or oil)."}
            return {"inn": "store", "item": ri, "amount": ra} if ra > 0 else {"refuse": "Say how many %s to store." % ri}
        "room_take":
            var ti := clean(args.get("item", ""))
            var ta := int(args.get("amount", 1))   # FIX-ROOMTIER
            if ti == "": return {"refuse": "Name what to take (potions or oil)."}
            return {"inn": "take", "item": ti, "amount": ta} if ta > 0 else {"refuse": "Say how many %s to take." % ti}
        "room_upgrade":
            return {"inn": "upgrade"}
        "checkin":
            return {"daily": "checkin"}
        "errand_accept":
            var eid := clean(args.get("errand", ""))
            return {"errand": eid} if eid != "" else {"refuse": "Name the job to take."}
        "craft":
            var _crec := clean(args.get("recipe", ""))      # FX-55: a System 41 recipe id; "counter" is the old forge/armoury/... route
            if _crec != "":
                return {"craft_recipe": _crec}
            var cc := clean(args.get("counter", ""))
            return {"craft": cc} if cc != "" else {"refuse": "Name what to craft (forge, armoury, brew, oil, repair)."}
        "scout":
            var sc := clean(args.get("action", "send"))
            if sc == "report":
                return {"scout": "report"}
            return {"scout": "send"}
        "bounty":
            var bid := clean(args.get("bounty", ""))
            return {"bounty": "accept", "bounty_id": bid} if bid != "" else {"refuse": "Name which bounty to accept."}
        "bounty_check":
            return {"bounty": "check"}
        "bounty_claim":
            return {"bounty": "claim"}
        "bounty_abandon":
            return {"bounty": "abandon"}
        "notify_read":
            return {"notify": "read"}
        "train":
            return {"train": "enter"}
        "train_leave":
            return {"train": "leave"}
        "train_lesson":
            var ln := clean(args.get("lesson", ""))
            return {"train": "lesson", "lesson_name": ln} if ln != "" else {"refuse": "Name the lesson."}
        "train_graduate":
            return {"train": "graduate"}
        "train_skip":
            return {"train": "skip"}
        "rally_join":
            return {"rally": "join"}
        "rally_leave":
            return {"rally": "leave"}
        "bet_place":
            var _bopt := clean(args.get("option", ""))
            return {"bet": "place", "bet_option": _bopt, "bet_amount": int(args.get("amount", 0))}
        "bet_check":
            return {"bet": "check"}
        "retreat":
            return {"retreat": "request"}
        "retreat_cancel":
            return {"retreat": "cancel"}
        "retreat_status":
            return {"retreat": "status"}
        "shop_open":
            return {"shop": "open"}
        "shop_close":
            return {"shop": "close"}
        "shop_stock":
            var _si := clean(args.get("item", ""))
            var _sq := int(args.get("qty", args.get("amount", 1)))
            var _sp := int(args.get("price", args.get("ask", 0)))
            if _si == "": return {"refuse": "Name what to stock (potions or oil)."}
            if _sp <= 0: return {"refuse": "Set an ask price."}
            return {"shop": "stock", "shop_item": _si, "shop_qty": _sq, "shop_ask": _sp}
        "shop_unstock":
            var _ss := int(args.get("slot", 0))
            return {"shop": "unstock", "shop_slot": _ss}
        "shop_browse":
            return {"shop": "browse"}
        "shop_buy":
            var _sb_seller := clean(args.get("seller", ""))
            var _sb_slot := int(args.get("slot", 0))
            var _sb_qty := int(args.get("qty", args.get("amount", 1)))
            if _sb_seller == "": return {"refuse": "Name the seller."}
            return {"shop": "buy", "shop_seller": _sb_seller, "shop_slot": _sb_slot, "shop_qty": _sb_qty}
        "shadow_duel":
            var _st := clean(args.get("target", ""))
            if _st == "": return {"refuse": "Name who to challenge."}
            return {"shadow": "duel", "shadow_target": _st}
        "shadow_confiscate":
            var _sc := clean(args.get("target", ""))
            if _sc == "": return {"refuse": "Name your mark."}
            return {"shadow": "confiscate", "shadow_target": _sc}
        "shadow_job":
            # FX-6 E: args.contract = "board" | "claim" | <contract id> rides the existing kind (no new CHECK value)
            var _ct := clean(args.get("contract", ""))
            if _ct != "":
                return {"shadow": "contract", "contract": _ct}
            return {"shadow": "job"}
        "shadow_status":
            return {"shadow": "status"}
        "bail":
            return {"bail": true}      # FX-48: pay the guard
        "dice_throw":
            var _dst := int(args.get("stake", 0))      # FX-39: the Dice Table; the table clamps the top end
            if _dst < 5:
                return {"refuse": "Stake at least 5 gold."}
            return {"dice": "throw", "dice_stake": _dst}
    return {"refuse": "The town does not know that request."}

## One row -> {status, result}, or {} to leave it queued (the viewer's chat cooldown).
## The engine decides: the request runs through town.chat_line exactly as chat would.
func decide(row: Dictionary) -> Dictionary:
    var uid := String(row.get("twitch_id", "")).strip_edges()
    var kind := String(row.get("kind", ""))
    if uid == "" or not uid.is_valid_int() or uid.length() > 20 or uid.begins_with("-"):
        return _v("refused", "The town could not tell who sent this.")
    if not kind in KINDS:
        return _v("refused", "The town does not know that request.")
    var args: Variant = row.get("args", {})
    var tr := translate(kind, args if typeof(args) == TYPE_DICTIONARY else {})
    if tr.has("refuse"):
        return _v("refused", String(tr["refuse"]))
    var r: Roster = town.get("roster") if town else null
    if kind != "enlist" and (r == null or r.get_hero(uid).is_empty()):
        return _v("refused", "No hero yet - enlist first.")
    # 15 Dec: a hero is only raised into the world by a chat line or at startup; a hub press arrived with no body, so the
    # rally join said "walks to the arena" and nothing walked. Raise the body first, as chat does.
    if town != null and town.get("heroes") is Dictionary and not (town.get("heroes") as Dictionary).has(uid) \
            and r != null and r.is_alive(uid) and town.has_method("_raise"):
        town.call("_raise", uid)
    var display := clean(row.get("viewer_login", ""))
    if display == "" and r != null and not r.get_hero(uid).is_empty():
        display = String(r.get_hero(uid).get("name", ""))
    if tr.has("supporter"):
        var sup: Node = town.get("supporters") if town else null
        var answer := String(sup.choose(uid, String(tr["supporter"]), String(tr["value"]))) if sup != null else ""
        return _v("done", answer) if answer != "" else _v("refused", "There is nothing of yours to change there.")
    # S249: quest acceptance bypasses chat_line - no !quest command exists; the board is a
    # hub feature and the engine validates directly (sup-nov27-2340, action queue architecture).
    if tr.has("quest"):
        var qr := String(town.quest_accept(uid, String(tr["quest"])))
        if qr == "":
            return _v("refused", "Quest not found on today's board.")
        if town.chat:
            town.chat.hub_announce(String(row.get("viewer_login", "")), display, "quest")
        return _v("done", qr)
    # S269: bank deposit / withdraw - bypasses chat_line, the bank decides directly.
    # The bank validates and answers; even "not enough gold" is "done" (the bank decided).
    if tr.has("bank"):
        if not town.has_node("Bank"):
            return _v("refused", "The bank is not open yet.")
        var bk: Node = town.get_node("Bank")
        var br := ""
        var bw := {}
        var br_h: Dictionary = (town.get("roster") as Roster).get_hero(uid)
        if not br_h.is_empty() and not (String(tr["bank"]) == "deposit" and int(br_h.get("gold", 0)) < int(tr["amount"])):
            var bop: String = String(tr["bank"])
            var bamt: int = int(tr["amount"])
            bw = _walk_then(uid, "square", "the bank", func() -> String:
                return String(bk.deposit(uid, bamt) if bop == "deposit" else bk.withdraw(uid, bamt)))
        if not bw.is_empty():
            return bw
        if String(tr["bank"]) == "deposit":
            br = bk.deposit(uid, int(tr["amount"]))
        elif String(tr["bank"]) == "withdraw":
            br = bk.withdraw(uid, int(tr["amount"]))
        if br == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", br)
    # FIX-KIT: guild starter kit claim (tops up, once).
    if tr.has("kit"):
        var kr: Roster = town.get("roster")
        var kh: Dictionary = kr.get_hero(uid)
        var kmsg: String = StarterKit.claim(kh)
        kr.changed.emit(uid)
        return _v("done", kmsg)
    # S270: inn room operations - bypasses chat_line, the inn decides directly.
    if tr.has("inn"):
        if not town.has_node("Inn"):
            return _v("refused", "The inn is not renting rooms yet.")
        var ik: Node = town.get_node("Inn")
        var ir := ""
        match String(tr["inn"]):
            "rent": ir = ik.rent(uid, String(tr.get("tier", "")))
            "store": ir = ik.store_item(uid, String(tr.get("item", "")), int(tr.get("amount", 0)))
            "take": ir = ik.take_item(uid, String(tr.get("item", "")), int(tr.get("amount", 0)))
            "upgrade": ir = ik.upgrade(uid)
        if ir == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", ir)
    # S271: daily check-in - bypasses chat_line, the daily unit decides directly.
    if tr.has("daily"):
        if not town.has_node("Daily"):
            return _v("refused", "Daily check-in is not available yet.")
        var dl: Node = town.get_node("Daily")
        var dr: String = dl.checkin(uid)
        if dr == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", dr)
    # S273: errand accept - bypasses chat_line, the errand unit decides directly.
    if tr.has("errand"):
        if not town.has_node("Errand"):
            return _v("refused", "The job board is not open yet.")
        var er: Node = town.get_node("Errand")
        var ew := _walk_then(uid, "well", "the job board", func() -> String:
            return String(er.accept(uid, String(tr["errand"]))))
        if not ew.is_empty():
            return ew
        var eresult: String = er.accept(uid, String(tr["errand"]))
        if eresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", eresult)
    # FX-55: a real recipe - materials and gold in, a piece on the forged shelf out.
    if tr.has("craft_recipe"):
        if not town.has_node("Crafting"):
            return _v("refused", "The workshop is not open yet.")
        var ck2: Node = town.get_node("Crafting")
        var cw := _walk_then(uid, "forge", "the forge", func() -> String:
            var cres: Dictionary = ck2.craft_recipe(uid, String(tr["craft_recipe"]))
            return String(cres.get("msg", "")))
        if not cw.is_empty():
            return cw
        var crr: Dictionary = town.get_node("Crafting").craft_recipe(uid, String(tr["craft_recipe"]))
        if String(crr.get("err", "")) == "no_hero":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done" if bool(crr.get("ok", false)) else "refused", String(crr.get("msg", "")))
    # S279: crafting - bypasses chat_line, the crafting unit decides directly.
    if tr.has("craft"):
        if not town.has_node("Crafting"):
            return _v("refused", "The workshop is not open yet.")
        var ck: Node = town.get_node("Crafting")
        var cr: Dictionary = ck.craft(uid, String(tr["craft"]))
        if not cr.get("ok", false):
            var ce: String = String(cr.get("err", "Craft failed."))
            return _v("refused", ce)
        return _v("done", "Crafted: %s" % String(tr["craft"]))
    # S280: scouting - bypasses chat_line, the scout unit decides directly.
    if tr.has("scout"):
        if not town.has_node("Scout"):
            return _v("refused", "Scouting is not available yet.")
        var sk: Node = town.get_node("Scout")
        var sr := ""
        if String(tr["scout"]) == "report":
            sr = sk.report(uid)
        else:
            sr = sk.scout(uid)
        if sr == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", sr)
    # S281: bounty board - bypasses chat_line, the bounty unit decides directly.
    if tr.has("bounty"):
        if not town.has_node("Bounty"):
            return _v("refused", "The bounty board is not open yet.")
        var bk: Node = town.get_node("Bounty")
        var br := ""
        match String(tr["bounty"]):
            "accept":
                br = bk.accept(uid, String(tr.get("bounty_id", "")))
                # B-13: say it in chat so the stream sees the take (only on a real accept)
                if br.begins_with("Bounty accepted") and town.chat:
                    var _bdisp := clean(row.get("viewer_login", ""))
                    if _bdisp == "" and r != null and not r.get_hero(uid).is_empty():
                        _bdisp = String(r.get_hero(uid).get("name", ""))
                    town.chat._reply("hub", _bdisp, String(row.get("viewer_login", "")),
                        "took the bounty: %s" % String(bk._name_for(String(tr.get("bounty_id", "")))))
            "check":
                br = bk.check(uid)
            "claim":
                br = bk.claim(uid)
            "abandon":
                br = bk.abandon(uid)
            _:
                return _v("refused", "Unknown bounty action.")
        if br == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", br)
    # S282: hub notifications - mark-read bypass.
    if tr.has("notify"):
        if not town.has_node("Notifications"):
            return _v("refused", "Notifications not available yet.")
        var nr: String = town.get_node("Notifications").hub_mark_read(uid)
        return _v("done", nr)
    # S283: training ground dispatch.
    if tr.has("train"):
        if not town.has_node("TrainingGround"):
            return _v("refused", "The training yard is not open yet.")
        var tg: Node = town.get_node("TrainingGround")
        var tresult := ""
        if String(tr["train"]) == "enter":
            var tw := _walk_then(uid, "well", "the training yard", func() -> String:
                return String(tg.enter(uid)))
            if not tw.is_empty():
                return tw
        match String(tr["train"]):
            "enter": tresult = tg.enter(uid)
            "leave": tresult = tg.leave(uid)
            "lesson": tresult = tg.lesson(uid, String(tr.get("lesson_name", "")))
            "graduate": tresult = tg.graduate(uid)
            "skip": tresult = tg.skip(uid)
        if tresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", tresult)
    # S284: community boss rally - join/leave bypass.
    if tr.has("rally"):
        if not town.has_node("Rally"):
            return _v("refused", "The rally grounds are not open yet.")
        var rl: Node = town.get_node("Rally")
        var rresult := ""
        match String(tr["rally"]):
            "join": rresult = rl.join(uid)
            "leave": rresult = rl.leave(uid)
            _: return _v("refused", "Unknown rally action.")
        if rresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", rresult)
    # S285: spectator bets — place/check bypass.
    if tr.has("bet"):
        if not town.has_node("Bets"):
            return _v("refused", "The betting parlour is not open yet.")
        var bt: Node = town.get_node("Bets")
        var bresult := ""
        var bd: Dictionary = {}
        match String(tr["bet"]):
            "place":
                bd = bt.place_bet(uid, String(tr.get("bet_option", "")), int(tr.get("bet_amount", 0)))
                if bd.has("err"):
                    bresult = "Bet failed: " + String(bd["err"])
                else:
                    bresult = str(bd.get("amount", 0)) + "g bet on " + String(bd.get("option", ""))
            "check":
                bd = bt.check_bets(uid)
                if not bd.get("active", false):
                    bresult = "No active round."
                else:
                    bresult = "Round: " + String(bd.get("topic", "")) + " | " + str(bd.get("bet_count", 0)) + " bets"
            _: return _v("refused", "Unknown bet action.")
        if bresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", bresult)
    # S286: viewer retreat — request/cancel/status bypass.
    if tr.has("retreat"):
        if not town.has_node("Retreat"):
            return _v("refused", "The retreat system is not open yet.")
        var rt: Node = town.get_node("Retreat")
        var rresult := ""
        match String(tr["retreat"]):
            "request": rresult = rt.request(uid)
            "cancel": rresult = rt.cancel(uid)
            "status": rresult = rt.status(uid)
            _: return _v("refused", "Unknown retreat action.")
        if rresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", rresult)
    # S287: viewer shops — open/close/stock/unstock/browse/buy bypass.
    if tr.has("exchange"):
        if town.get("exchange") == null:
            return _v("refused", "The Exchange is not open yet.")
        var xr: Dictionary
        match String(tr["exchange"]):
            "list": xr = town.exchange.list_item(uid, String(tr["x_item"]), int(tr["x_price"]), int(tr["x_qty"]))
            "buy": xr = town.exchange.buy(uid, int(tr["x_id"]))
            _: xr = town.exchange.cancel(uid, int(tr["x_id"]))
        return _v("done" if bool(xr.ok) else "refused", String(xr.msg))
    if tr.has("shop"):
        if not town.has_node("ViewerShop"):
            return _v("refused", "The marketplace is not open yet.")
        var vs: Node = town.get_node("ViewerShop")
        var vresult := ""
        match String(tr["shop"]):
            "open": vresult = vs.open_shop(uid)
            "close": vresult = vs.close_shop(uid)
            "stock": vresult = vs.stock_item(uid, String(tr.get("shop_item", "")), int(tr.get("shop_qty", 1)), int(tr.get("shop_ask", 0)))
            "unstock": vresult = vs.unstock_item(uid, int(tr.get("shop_slot", 0)))
            "browse":
                var bd: Dictionary = vs.browse(uid)
                vresult = "%d shops open" % int(bd.get("count", 0))
            "buy":
                # FX-31: the snapshot publishes a stall's OWNER NAME, never a uid - accept either (a uid still works).
                var want := String(tr.get("shop_seller", ""))
                if not vs._shops.has(want):
                    for suid in vs._shops:
                        if String(vs._hero(String(suid)).get("name", "")).to_lower() == want.to_lower():
                            want = String(suid)
                            break
                vresult = vs.buy_item(uid, want, int(tr.get("shop_slot", 0)), int(tr.get("shop_qty", 1)))
            _: return _v("refused", "Unknown shop action.")
        if vresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", vresult)
    # S288: shadow hall extras — duel/confiscate/job/status bypass.
    if tr.has("shadow"):
        if not town.has_node("ShadowHall"):
            return _v("refused", "The shadow hall is not open yet.")
        var sh: Node = town.get_node("ShadowHall")
        var sresult := ""
        match String(tr["shadow"]):
            "duel": sresult = sh.duel(uid, String(tr.get("shadow_target", "")))
            "confiscate": sresult = sh.confiscate(uid, String(tr.get("shadow_target", "")))
            "job": sresult = sh.job(uid)
            "contract":
                if not town.has_node("ShadowBoard"):
                    return _v("refused", "The contract board is not open yet.")
                var sb: Node = town.get_node("ShadowBoard")
                var cw := String(tr.get("contract", ""))
                sresult = sh.buyback(uid) if cw == "buyback" else (sb.board_text(uid) if cw == "board" else (sb.claim(uid) if cw == "claim" else sb.accept(uid, cw)))
            "status": sresult = sh.status(uid)
            _: return _v("refused", "Unknown shadow action.")
        if sresult == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", sresult)
    # FX-48: bail - Morality prices it, takes the gold, opens the door.
    if tr.has("bail"):
        var mor: Node = town.get_node("Morality") if town.has_node("Morality") else null
        if mor == null:
            return _v("refused", "The guard is not at his post.")
        var bres: Dictionary = mor.pay_bail(uid)
        if String(bres.get("err", "")) == "no_hero":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done" if bool(bres.get("ok", false)) else "refused", String(bres.get("msg", "")))
    # B-08: guilds - the guild unit decides directly.
    if tr.has("guild"):
        var gu: Node = town.get("guilds")
        if gu == null:
            return _v("refused", "The guild hall is not open yet.")
        var gmsg2: String = String(gu.command(uid, String(tr["guild"]), String(tr.get("guild_arg", ""))))
        if gmsg2 == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done", gmsg2)
    # B-04: sell one thing from the satchel at the counter's rate.
    if tr.has("sell"):
        var smsg: String = (town.get("roster") as Roster).sell(uid, String(tr["sell"]))
        if smsg == "no hero":
            return _v("refused", "No hero yet - enlist first.")
        return _v("refused" if smsg.find(" carries no ") >= 0 or smsg.find("can't be sold") >= 0 or smsg.begins_with("Say what") else "done", smsg)
    # B-01: a plain shelf good - bought by name into the hero's goods.
    if tr.has("goods"):
        var gmsg: String = (town.get("roster") as Roster).buy_goods(uid, String(tr["goods"]))
        if gmsg == "no hero":
            return _v("refused", "No hero yet - enlist first.")
        return _v("refused" if gmsg.find("Nobody in Bellmire") >= 0 or gmsg.find(" needs ") >= 0 or gmsg.find("jail") >= 0 else "done", gmsg)
    # FX-39: dice table throw - the table decides directly.
    if tr.has("dice"):
        var dtab: Node = town.get("dice_table") if town.get("dice_table") != null else null
        if dtab == null:
            return _v("refused", "The dice table is not open yet.")
        var dres: Dictionary = dtab.throw_dice(uid, int(tr.get("dice_stake", 0)))
        var dsay: String = dtab.say(uid, dres)
        if dsay == "":
            return _v("refused", "No hero yet - enlist first.")
        return _v("done" if bool(dres.get("ok", false)) else "refused", dsay)
    var out := String(town.chat_line(uid, display, String(tr["line"])))
    if out.strip_edges() == "":
        return {}
    return _v("done", out)

## B-03: walk first, work on arrival. Returns {} when the hero cannot walk (the caller acts now).
func _walk_then(uid: String, place: String, label: String, work: Callable) -> Dictionary:
    if town == null or not town.has_method("hub_walk_then"):
        return {}
    if not bool(town.hub_walk_then(uid, place, work)):
        return {}
    var r: Roster = town.get("roster")
    var hn := String(r.get_hero(uid).get("name", "Your hero")) if r else "Your hero"
    return _v("done", "%s sets off for %s - it is done on arrival." % [hn, label])

static func _v(status: String, result: String) -> Dictionary:
    return {"status": status, "result": result.strip_edges().substr(0, RESULT_MAX)}
