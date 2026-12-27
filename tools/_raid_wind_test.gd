extends RefCounted
## A raid fought to check the wind-up and sight rule runs: blows that landed after a wind-up.
## Run: JESTS_RAIDS_FORCE=1 CAP_T=200 sh tools/_cap.sh tools/_raid_wind_test.gd raidw
func run(h):
	var t = h.town
	await h.wait(20.0)
	for i in 6:
		t.chat_line("rw%d" % i, "Raidtester%d" % i, "!enlist knight")
	await h.wait(3.0)
	t.raids.raid("test")
	for i in 9:
		await h.wait(10.0)
		print("[RAIDW] t=", (i + 1) * 10, " wound-up blows=", t.raids.winds, " charges=", t.raids.charges)
	t.get_tree().quit()
