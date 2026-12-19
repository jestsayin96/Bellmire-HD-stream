# Animation (19 Dec, round two)

`tools/bake_mixamo.gd` retargets the Mixamo FBX files (`C:\hd adventure\mixamo_in\`, never in git) and the KayKit tool
clips onto the Universal rig and saves `assets/animation/mixamo_baked/ubc_moves.res` (git-ignored: run the script to make it), which `universal_body.gd` lays over the
Universal Animation Library. Re-run it after adding a file.

| state | clip used now |
|---|---|
| bow and crossbow | Standing Draw Arrow, Aim Overdraw, Aim Recoil |
| two-handed | Great Sword Attack, Slash, Idle |
| sword and shield | Sword And Shield Slash, Attack, Block, Idle; Stable Sword Inward Slash |
| daggers (rogue, duelist) | Dual Weapon Combo |
| magic | Standing 1H Magic Attack 01, 2H Cast Spell 01, 2H Magic Area Attack 02 |
| mining | Great Sword Attack, looped (KayKit's pickaxe clip reads as a tap on a full-size body) |
| chopping | Universal tree chopping (kept: it is better than the KayKit one retargeted) |
| hammering, sawing, reeling | KayKit tool clips |
| digging, carrying, fishing cast and idle | Mixamo |
| deaths | Falling Back (struck from the front), Falling Forward (from behind), Dying (1 in 5) |
| heavy hits | Hit Reaction and its mirror; light flinches stay the Universal chest and head clips (the Mixamo one drops to a crouch) |
| social and rest | Victory, Standing Arguing, Waving, Sitting Idle, Sit To Stand, Stand To Sit, Standing Idle 02 and 03 |
| seated talk | Talking (the file is a seated clip; standing talk stays Universal) |
| walk and run | Universal kept: its stride is tuned to the town's walking speed |

**Stand-ins still in use:** none for bows, two-handers, mining, fishing or deaths. Unarmed punches, jumping and farm work
use the Universal library as before. The 12 purpose-built creatures, Jestiny and the Leech still have no skeleton.
