extends RefCounted
## Phase 10 checks, inside the capture harness: every town level, every reward, Power-up and supporter
## event through the EventSub handler (offline), and the M panel.
##   JESTS_CAP=<folder holding a copy of this file> sh tools/test_run.sh

var t: Node
var es: Node

func inside() -> int:
	var n := 0
	for o in t.people:
		if is_instance_valid(o) and o.visible and not o.inside and not o.stay and o._route.size() > 1 \
				and not (t.solid_at(o.global_position, 0.0) as Array).is_empty():
			n += 1
	return n

func fire(label: String, kind: String, e: Dictionary) -> void:
	var f0: int = t.feed.size()
	var q0: int = es._chat_q.size()
	var last: String = String(t.feed.back()) if f0 > 0 else ""
	es.handle_event(kind, e)
	await t.get_tree().create_timer(1.2, true, false, true).timeout
	var feed_new: bool = t.feed.size() != f0 or (f0 > 0 and String(t.feed.back()) != last)
	var reply := ""
	if es._chat_q.size() > q0:
		reply = String(es._chat_q.back()[1])
	print("[P10] ", label, " | feed=", feed_new, " | ", (String(t.feed.back()) if feed_new else "-").left(110), " | reply=", reply.left(110))
	es._chat_q.clear()

func run(h):
	t = h.town
	await h.wait(18.0)
	h.solo(true)
	for i in 8:
		t.chat_line("u%d" % i, "Buyer%d" % i, "!enlist " + ["knight", "mage", "ranger", "cleric", "rogue", "barbarian", "bard", "monk"][i])
	await h.wait(2.0)
	for lv in range(1, 13):
		t.economy.town_level = lv
		t.show_level(lv, true)
		t.economy.clock = 0.45
		h.look(Vector3(0, 0, -4), 120.0, 20.0, -55.0)
		await h.wait(8.0)
		var bad := 0
		var samples := 0
		for k in 20:
			await h.wait(0.5)
			bad += inside()
			samples += t.people.size()
		print("[P10] tier ", lv, " fps=", Engine.get_frames_per_second(), " inside=", bad, "/", samples, " people=", t.people.size(), " draws=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		await h.shot("p10_tier%02d" % lv, 0.2)
	es = load("res://scripts/twitch_eventsub.gd").new()
	es.offline = true
	es.name = "P10EventSub"
	t.add_child(es)
	es.setup(t)
	es._chat_q.clear()
	for k in es.REWARDS:
		es.reward_ids[k] = "rid_" + k
	for i in 8:
		var hero: Dictionary = t.roster.get_hero("u%d" % i)
		hero["familiar"] = {"kind": "fox", "name": "Biscuit"}
		hero["gold"] = 500
	var n := 0
	var typed := {"dye": "red", "rename": "Pickle", "cry": "Fresh bread at the bakery", "reclaim": "bag", "roll": "build"}
	for k in es.REWARDS:
		var row: Dictionary = es.REWARDS[k]
		n += 1
		var u := n % 8
		var input := ""
		for key in typed:
			if k.contains(key):
				input = typed[key]
		await fire("reward %02d %s" % [n, row["title"]], "channel.channel_points_custom_reward_redemption.add",
			{"id": "r%d" % n, "user_id": "u%d" % u, "user_name": "Buyer%d" % u, "user_login": "buyer%d" % u, "user_input": input,
			"reward": {"id": "rid_" + k, "title": row["title"], "cost": row.get("cost", 0)}})
	var S = t.supporters
	n = 0
	for title in S.POWERUPS:
		var row: Array = S.POWERUPS[title]
		n += 1
		var u := n % 8
		var input := "Golden Ale" if row[2] else ""
		if title.contains("weather"):
			input = "rain"
		elif title.contains("lord"):
			input = "grubmother"
		elif title.contains("festival"):
			input = "harvest"
		await fire("powerup %02d %s" % [n, title], "channel.custom_power_up_redemption.add",
			{"user_id": "u%d" % u, "user_name": "Buyer%d" % u, "user_login": "buyer%d" % u, "user_input": input,
			"custom_power_up": {"title": title, "bits": row[1], "id": "p%d" % n}})
	var who := {"user_id": "u1", "user_name": "Buyer1", "user_login": "buyer1"}
	for ev in [["follow", "channel.follow", {}], ["sub", "channel.subscribe", {"tier": "1000", "is_gift": false}],
			["resub", "channel.subscription.message", {"tier": "1000", "cumulative_months": 6, "message": {"text": "six months of bread"}}],
			["gift", "channel.subscription.gift", {"tier": "1000", "total": 5}],
			["raid", "channel.raid", {"from_broadcaster_user_name": "Friend", "from_broadcaster_user_id": "77", "viewers": 12}],
			["hype", "channel.hype_train.begin", {"level": 1}]]:
		var e: Dictionary = who.duplicate()
		e.merge(ev[2], true)
		await fire("event " + ev[0], ev[1], e)
	print("[P10] -- bad input --")
	for bad in [["cry", "fuck you all"], ["dye", "not-a-colour"], ["rename", "n1gger"]]:
		for k in es.REWARDS:
			if String(k).contains(bad[0]):
				await fire("bad %s '%s'" % [bad[0], bad[1]], "channel.channel_points_custom_reward_redemption.add",
					{"id": "b", "user_id": "u2", "user_name": "Buyer2", "user_login": "buyer2", "user_input": bad[1], "reward": {"id": "rid_" + k, "title": k}})
	print("[P10] held power-ups=", (S.data.get("held", []) as Array).size(), " goal=", S.data.get("goal", 0))
	await h.shot("p10_after_rewards", 2.0)
	var st = t.soundtrack
	h.solo(false)
	st.toggle_panel()
	st._show_credits(st._ui.get_child(0).get_child(0))
	await h.shot("p10_m_panel", 1.0)
	st.toggle_panel()
	print("[P10] done")
	h.get_tree().quit()
