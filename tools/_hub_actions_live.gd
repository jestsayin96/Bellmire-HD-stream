extends SceneTree
## S181 - the LIVE red-proof of the hub's order desk (scripts/hub_actions.gd) against the REAL
## public.hub_actions table. Uses the service key in user://supabase.json (never printed).
## SAFE BY CONSTRUCTION: the desk's own _process poll is switched OFF and the poll is filtered to
## two SYNTHETIC twitch ids this tool inserts itself, so no real viewer's queued row is ever seen,
## decided or expired. Both test rows are DELETED at the end and the delete is verified.
##   A = 900000001, a fake hero in an in-memory roster -> !reroll runs THROUGH chat_line -> done
##   B = 900000002, no hero -> refused "No hero yet"
##   RED arm: a second PATCH on A (status=eq.queued guard) must NOT overwrite its decision.
## Prints HUB_LIVE OK n of n / FAIL / SKIP (no key).

class FakeTown extends Node3D:
    var roster: Roster
    var economy: Economy
    var chat: ChatCmd
    var feed: Array = []
    var people: Array = []
    var lines: Array = []
    func chat_line(uid: String, display: String, msg: String) -> String:
        lines.append([uid, msg])
        return chat.handle(uid, display, msg)

const A := "900000001"
const B := "900000002"
var _fails := 0
var _n := 0
var _h: HTTPRequest
var _ha: HubActions

func _check(name: String, ok: bool) -> void:
    _n += 1
    print(("PASS " if ok else "FAIL ") + name)
    if not ok:
        _fails += 1

func _initialize() -> void:
    _run.call_deferred()

func _req(path: String, method: int, body := "", prefer := "return=minimal") -> Array:
    var hd := PackedStringArray(["apikey: " + _ha._key, "Authorization: Bearer " + _ha._key,
        "Content-Type: application/json", "User-Agent: BellmireHD-S181-test", "Prefer: " + prefer])
    var err := _h.request(_ha.url + path, hd, method, body)
    if err != OK:
        return [0, ""]
    var r: Array = await _h.request_completed
    return [int(r[1]), (r[3] as PackedByteArray).get_string_from_utf8()]

func _rows() -> Array:
    var r := await _req("/rest/v1/hub_actions?twitch_id=in.(%s,%s)&select=id,twitch_id,status,result&order=id.asc" % [A, B], HTTPClient.METHOD_GET)
    var j: Variant = JSON.parse_string(String(r[1]))
    return j if typeof(j) == TYPE_ARRAY else []

func _run() -> void:
    var town := FakeTown.new()
    root.add_child(town)
    town.roster = Roster.new()
    town.economy = Economy.new()
    town.economy.town = town
    town.chat = ChatCmd.new(town.roster)
    town.add_child(town.chat)
    town.roster.fresh(A, "S181TestKnight", "knight", "dwarf")
    _ha = HubActions.new()
    root.add_child(_ha)
    _ha.setup(town)
    _ha.set_process(false)          # the real poll loop never runs here
    if not _ha.enabled:
        print("HUB_LIVE SKIP no service key")
        quit(2)
        return
    _h = HTTPRequest.new()
    _h.timeout = 15.0
    root.add_child(_h)
    var t0 := Time.get_ticks_msec()
    # 0. tidy any leftover from an interrupted earlier run of THIS tool only
    await _req("/rest/v1/hub_actions?twitch_id=in.(%s,%s)" % [A, B], HTTPClient.METHOD_DELETE)
    # 1. file two requests, as the hub would (service key, so twitch_id is set explicitly)
    var ins := await _req("/rest/v1/hub_actions", HTTPClient.METHOD_POST, JSON.stringify([
        {"twitch_id": A, "viewer_login": "s181_test_a", "kind": "reroll", "args": {}},
        {"twitch_id": B, "viewer_login": "s181_test_b", "kind": "reroll", "args": {}}]), "return=representation")
    _check("1 insert two queued rows into the real table (HTTP %d)" % ins[0], int(ins[0]) == 201)
    var before := await _rows()
    _check("2 both rows read back queued", before.size() == 2 and before.all(func(x): return x.get("status") == "queued"))
    # 2. the desk's OWN poll select, narrowed to the two test ids, fed to its OWN _on_done
    var poll := await _req("/rest/v1/hub_actions?status=eq.queued&twitch_id=in.(%s,%s)&order=created_at.asc&limit=%d&select=id,twitch_id,viewer_login,kind,args" % [A, B, HubActions.BATCH], HTTPClient.METHOD_GET)
    _ha._on_done(HTTPRequest.RESULT_SUCCESS, int(poll[0]), PackedStringArray(), String(poll[1]).to_utf8_buffer())
    _check("3 the desk decided both and queued two PATCHes", _ha._out.size() == 2)
    _check("4 A ran THROUGH chat_line as !reroll", town.lines.size() == 1 and String(town.lines[0][1]) == "!reroll" and String(town.lines[0][0]) == A)
    # 3. the desk's OWN _send path writes the decisions back
    while not _ha._out.is_empty():
        var job: Array = _ha._out.pop_front()
        _ha._send(String(job[0]), String(job[1]))
        await _ha._http.request_completed
    var after := await _rows()
    var ra: Dictionary = after[0] if after.size() > 0 else {}
    var rb: Dictionary = after[1] if after.size() > 1 else {}
    print("HUB_LIVE A -> %s: %s" % [ra.get("status", "?"), ra.get("result", "")])
    print("HUB_LIVE B -> %s: %s" % [rb.get("status", "?"), rb.get("result", "")])
    _check("5 A is done with the town's own words", ra.get("status") == "done" and String(ra.get("result", "")) != "")
    _check("6 B is refused: no hero", rb.get("status") == "refused" and String(rb.get("result", "")).begins_with("No hero yet"))
    # 4. RED arm: the status=eq.queued guard means a decided row is never decided twice
    await _req("/rest/v1/hub_actions?id=eq.%d&status=eq.queued" % int(ra.get("id", 0)), HTTPClient.METHOD_PATCH,
        JSON.stringify({"status": "refused", "result": "S181 red arm - must not land"}))
    var again := await _rows()
    _check("7 a second PATCH cannot overwrite a decided row", again.size() == 2 and again[0].get("status") == "done")
    print("HUB_LIVE round trip %d ms" % (Time.get_ticks_msec() - t0))
    # 5. clean up, and prove it
    var del := await _req("/rest/v1/hub_actions?twitch_id=in.(%s,%s)" % [A, B], HTTPClient.METHOD_DELETE)
    var gone := await _rows()
    _check("8 test rows deleted (HTTP %d) and none remain" % del[0], gone.is_empty())
    print("HUB_LIVE " + ("OK %d of %d" % [_n, _n] if _fails == 0 else "FAIL %d of %d" % [_fails, _n]))
    quit(0 if _fails == 0 else 1)
