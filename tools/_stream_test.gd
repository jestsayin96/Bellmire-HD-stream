extends RefCounted
## Chat joining in, with made-up lines through town.chat_line. Run: JESTS_PLAY=1 CAP_T=150 sh tools/_cap.sh tools/_stream_test.gd stream
func run(h):
	var t = h.town
	await h.wait(20.0)
	var pl = t.get_node("Player")
	pl.no_save = true
	var a = pl.arena
	var s = a.stream
	var Store = s.Store
	a.guide.step = 99
	var was = Store.opt["chat"]
	Store.opt["chat"] = false
	a.me["hp"] = 10.0
	t.chat_line("v1", "Viewer One", "!toast")
	print("[CHAT] off: heard=", s.heard, " hp=", int(a.me["hp"]))
	Store.opt["chat"] = true
	t.chat_line("v1", "Viewer One", "!toast")
	t.chat_line("v1", "Viewer One", "!toast")
	t.chat_line("v2", "Viewer Two", "!toast")
	print("[CHAT] on: toasts heard=", s.heard, " (want 1) hp=", int(a.me["hp"]), "/", int(a.me["max"]))
	t.chat_line("v1", "Viewer One", "!omen wild")
	t.chat_line("v2", "Viewer Two", "!omen wild")
	t.chat_line("v3", "Viewer Three", "!omen calm")
	t.chat_line("v3", "Viewer Three", "!christen  <b>Sir</b> Wobbles 3000!!")
	print("[CHAT] votes ", s.tally(), " name='", s.christened, "' bad omen reply='", t.chat_line("v4", "Four", "!omen"), "'")
	await h.wait(0.5)
	await RenderingServer.frame_post_draw
	t.get_viewport().get_texture().get_image().save_png(OS.get_environment("JESTS_CAP") + "/feed.png")
	a.zones.call_lord("west")
	await h.wait(1.0)
	print("[CHAT] lord name=", a.zones.lord.def["name"], " hp=", int(a.zones.lord.max_hp), " plain would be about ", int(a._average_blow() * 28.0 * 1.35), " votes left=", s.votes.size())
	print("[CHAT] an ordinary command still works: ", String(t.chat_line("v5", "Five", "!help")).left(60))
	Store.opt["chat"] = was
	t.get_tree().quit()
