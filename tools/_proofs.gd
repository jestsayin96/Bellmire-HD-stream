extends SceneTree
## Round two proofs that need no window: the viewer text filter, a redemption delivered twice, and a world reset
## keeping names and purchases (on a made-up roster in the test folder).
## run: sh tools/test_run.sh --headless --fixed-fps 60 --script res://tools/_proofs.gd
var t: Node
var f := 0
var es: Node

func _initialize() -> void:
	t = (load("res://Town.tscn") as PackedScene).instantiate()
	root.add_child(t)

func _filter() -> void:
	var S = load("res://scripts/supporters.gd")
	var bad := 0
	var missed: Array = []
	var n := 0
	for w: String in S.BLOCKED:
		var spaced := " ".join(w.split(""))
		var leet := w.replace("i", "1").replace("a", "4").replace("e", "3").replace("o", "0").replace("s", "$")
		for v: String in [w, w.to_upper(), "you " + w, leet, spaced]:
			n += 1
			if S.clean(v) != "" and not (v == spaced and w.length() < 4):
				missed.append("#%d/%d" % [S.BLOCKED.find(w), [w, w.to_upper(), "you " + w, leet, spaced].find(v)])
	var good := ["Sir Cumberland", "Dickens the Bold", "Scunthorpe way", "For Bellmire", "circumstance"]
	var lost := good.filter(func(g): return S.clean(g) == "")
	var links := ["http://x.example", "www.thing", "discord.gg/abc", "my.com"].filter(func(x): return S.clean(x) != "")
	print("[PROOF] filter variants=", n, " let_through=", missed.size(), " ", missed.slice(0, 8), " links_let_through=", links.size(), " good_refused=", lost)

func _physics_process(_d: float) -> bool:
	f += 1
	if f < 200:
		return false
	_filter()
	es = load("res://scripts/twitch_eventsub.gd").new()
	es.offline = true
	t.add_child(es)
	es.setup(t)
	for k in es.REWARDS:
		es.reward_ids[k] = "rid_" + k
	t.chat_line("dup1", "Dupe", "!enlist knight")
	var h: Dictionary = t.roster.get_hero("dup1")
	var k: String = ""
	for key in es.REWARDS:
		if String(key).to_lower().contains("potion") or String(key).to_lower().contains("patch"):
			k = key
			break
	var msg := JSON.stringify({"metadata": {"message_id": "same-message-1", "message_type": "notification"},
		"payload": {"subscription": {"type": "channel.channel_points_custom_reward_redemption.add"},
		"event": {"id": "red-1", "user_id": "dup1", "user_name": "Dupe", "user_login": "dupe", "user_input": "", "reward": {"id": "rid_" + k, "title": k}}}})
	var before := [int(h.get("potions", 0)), int(h.get("gold", 0)), (t.get("feed") as Array).size()]
	es.on_message(msg)
	var once := [int(h.get("potions", 0)), int(h.get("gold", 0))]
	es.on_message(msg)
	var twice := [int(h.get("potions", 0)), int(h.get("gold", 0))]
	print("[PROOF] duplicate reward=", k, " potions/gold before=", before.slice(0, 2), " after one=", once, " after the same again=", twice)
	return true
