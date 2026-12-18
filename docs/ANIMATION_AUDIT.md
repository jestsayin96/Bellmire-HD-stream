# Animation audit (17 Dec, Part C2)

Clips in the two Universal Animation Libraries compared with the names the scripts mention. A clip counts as used when its exact name appears in `scripts/*.gd` (the Rig also maps the old KayKit names onto these).

Total clips: 86. Named in code: 45. Not named anywhere: 41.

## Used
`A_TPose`, `Death01`, `Fixing_Kneeling`, `Hit_Chest`, `Hit_Head`, `Idle_Loop`, `Idle_Talking_Loop`, `Interact`, `Jog_Fwd_Loop`, `Jump_Start`, `PickUp_Table`, `Pistol_Aim_Neutral`, `Pistol_Reload`, `Pistol_Shoot`, `Punch_Jab`, `Roll`, `Sitting_Enter`, `Sitting_Exit`, `Sitting_Idle_Loop`, `Spell_Simple_Enter`, `Spell_Simple_Idle_Loop`, `Spell_Simple_Shoot`, `Sprint_Loop`, `Sword_Attack`, `Sword_Idle`, `Walk_Loop`, `A_TPose`, `Consume`, `Farm_Harvest`, `Farm_Watering`, `Idle_FoldArms_Loop`, `Idle_Lantern_Loop`, `Idle_Shield_Loop`, `Melee_Hook`, `Shield_OneShot`, `Sword_Block`, `Sword_Dash`, `Sword_Heavy_Combo`, `Sword_Regular_A`, `Sword_Regular_B`, `Sword_Regular_C`, `Sword_Regular_Combo`, `TreeChopping_Loop`, `Walk_Carry_Loop`, `Yes`

## Not named in code (candidates for future use)
`Crouch_Fwd_Loop`, `Crouch_Idle_Loop`, `Dance_Loop`, `Driving_Loop`, `Idle_Torch_Loop`, `Jump_Land`, `Jump_Loop`, `Pistol_Aim_Down`, `Pistol_Aim_Up`, `Pistol_Idle_Loop`, `Punch_Cross`, `Push_Loop`, `Sitting_Talking_Loop`, `Spell_Simple_Exit`, `Swim_Fwd_Loop`, `Swim_Idle_Loop`, `Walk_Formal_Loop`, `Chest_Open`, `ClimbUp_1m`, `Farm_PlantSeed`, `Hit_Knockback`, `Idle_No_Loop`, `Idle_Rail_Call`, `Idle_Rail_Loop`, `Idle_Shield_Break`, `Idle_TalkingPhone_Loop`, `LayToIdle`, `Melee_Hook_Rec`, `NinjaJump_Idle_Loop`, `NinjaJump_Land`, `NinjaJump_Start`, `OverhandThrow`, `Shield_Dash`, `Slide_Exit`, `Slide_Loop`, `Slide_Start`, `Sword_Regular_A_Rec`, `Sword_Regular_B_Rec`, `Zombie_Idle_Loop`, `Zombie_Scratch`, `Zombie_Walk_Fwd_Loop`

## What changed in C2
- Delve heroes swing the class's own clips from `scripts/swings.gd` (before: one chop for every class), and the blow lands at contact (0.28 s) or when the arrow arrives.
- Rangers draw, loose and the arrow flies to the mark; the hit lands on arrival.
- Contact gives a spark (`energy_hit` / `critical_hit`), a 0.07 s hit-stop on the attacker, a weapon swipe, and a camera nudge on a critical hit.
- Monsters already played attack / hit / die clips (`Monster._play`), and the arena boss and its heroes were fixed earlier (heroes swing every 1.8 s with class clips, the boss every 1.2-2 s).
