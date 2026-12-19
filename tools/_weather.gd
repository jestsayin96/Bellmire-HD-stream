extends RefCounted
## proof shots of what the sky does: clear, rain, snow, fog and night, from a stream-like height over the square
func run(h):
	var t = h.town
	await h.wait(18.0)
	t.economy.renown = 4000
	t.economy.town_level = 12
	t.show_level(12, true)
	await h.wait(20.0)
	await h.solo()
	await h.look(Vector3(0, 0, -20), 26.0, 0.35, -28.0)
	var dl = t.get("daylight")
	var out := OS.get_environment("WX_OUT")
	if out == "":
		out = "weather"
	for w in ["clear", "rain", "snow", "fog"]:
		t.economy.clock = 0.5
		dl.set_weather(w, true)
		await h.wait(9.0)
		await h.shot("%s_%s" % [out, w], 0.3)
	dl.set_weather("clear", true)
	t.economy.clock = 0.93
	await h.wait(3.0)
	await h.shot("%s_night" % out, 0.3)
	h.get_tree().quit()
