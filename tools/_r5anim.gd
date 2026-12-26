extends RefCounted
## every clip the code asks for, on every hero class and every kind of townsfolk body: does it play?
const CLIPS := ["Idle","Idle_B","Idle_C","Idle_Combat","Idle_Talk","Idle_Arms","Walking_A","Walking_B","Walking_C","Running_A","Running_B","Running_C","Interact","Use_Item","PickUp","Cheer","Throw",
	"Spellcast_Shoot","Spellcast_Raise","Spellcast_Long","Spellcasting","Spellcast_Summon",
	"1H_Melee_Attack_Chop","1H_Melee_Attack_Slice_Diagonal","1H_Melee_Attack_Slice_Horizontal","1H_Melee_Attack_Stab","2H_Melee_Attack_Chop","2H_Melee_Attack_Slice","2H_Melee_Attack_Stab","2H_Melee_Attack_Spin",
	"2H_Ranged_Shoot","2H_Ranged_Aiming","2H_Ranged_Reload","1H_Ranged_Shoot","1H_Ranged_Aiming","1H_Ranged_Reload","Unarmed_Melee_Attack_Punch_A","Unarmed_Melee_Attack_Kick",
	"Block","Blocking","Block_Hit","Block_Attack","Hit_A","Hit_B","Death_A","Death_B","Death_C","Sit_Chair_Down","Sit_Chair_Idle","Sit_Chair_StandUp","Sit_Floor_Down","Sit_Floor_Idle","Lie_Idle","Jump_Start","Jump_Full_Short"]
func run(h):
	var t = h.town
	await h.wait(18.0)
	var cls := ["knight","warden","barbarian","rogue","duelist","ranger","mage","sage","cleric","paladin","necromancer","monk","druid","warlock","bard"]
	for i in cls.size():
		t.chat_line("an%d" % i, "Anim%d" % i, "!enlist " + cls[i])
	await h.wait(10.0)
	var bodies := {}
	for u in t.heroes:
		bodies["hero " + String(t.roster.get_hero(u).get("class", "?"))] = t.heroes[u]
	for p in t.people:
		if not (p is HeroBody) and not bodies.has("folk " + p.role):
			bodies["folk " + p.role] = p
	var missing := {}
	var n := 0
	for who in bodies:
		var ap: AnimationPlayer = bodies[who]._anim
		if ap == null:
			missing["(no player)"] = [who]
			continue
		n += 1
		for c in CLIPS:
			var ok := ap.has_animation(c)
			if not ok:
				for alt in Rig.SUBSTITUTES.get(c, []):
					ok = ok or ap.has_animation(alt)
			if not ok:
				if not missing.has(c):
					missing[c] = []
				missing[c].append(who)
	print("[ANIM] bodies=%d clips=%d missing_clips=%d" % [n, CLIPS.size(), missing.size()])
	for c in missing:
		print("[ANIM] %s missing on %d: %s" % [c, missing[c].size(), str(missing[c].slice(0, 3))])
	h.get_tree().quit()
