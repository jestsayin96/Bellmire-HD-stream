extends RefCounted
func run(h):
	await h.wait(30.0)
	h.town.door_check()
	h.get_tree().quit()
