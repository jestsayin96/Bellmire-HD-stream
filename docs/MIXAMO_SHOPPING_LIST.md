# Mixamo shopping list (19 Dec)

Download these from mixamo.com (your Adobe sign-in) and drop the files in `C:\hd adventure\mixamo_in\`.
Settings for every file: **FBX Binary (.fbx)**, **Skin: Without Skin**, **30 fps**, keyframe reduction **none**.
Keep the Mixamo file names. Nothing below is wired in yet: there were no files in `mixamo_in` when this was written.

## Worst gaps first (the game uses a stand-in today)
| what you see now | Mixamo animation to get |
|---|---|
| bows and crossbows are aimed like a pistol | "Standing Draw Arrow", "Standing Aim Overdraw", "Standing Aim Recoil" |
| two-handed axes and hammers swing like a sword | "Great Sword Slash", "Great Sword Attack" (overhead), "Great Sword Idle" |
| mining, hammering and wood chopping are one motion | "Mining" (pickaxe), "Hammering", "Chopping" |
| fishing is a lantern-holding idle | "Fishing Cast", "Fishing Idle" |
| one death for everyone | "Falling Back Death", "Falling Forward Death", "Dying" |
| one hit reaction to chest or head | "Hit Reaction" (left and right) |

## Then
- "Standing 1H Magic Attack 01", "Standing 2H Cast Spell 01", "Standing 2H Magic Area Attack 02"
- "Sword And Shield Slash", "Sword And Shield Attack", "Sword And Shield Block", "Sword And Shield Idle"
- "Dual Weapon Combo" (daggers), "Stable Sword Inward Slash"
- "Victory", "Standing Arguing", "Talking", "Waving"
- "Sitting Idle", "Sit To Stand", "Stand To Sit"
- "Walking" (with a relaxed arm swing), "Running", "Standing Idle 02" and "03" (variety in crowds)
- "Carrying" / "Walking With Box", "Sweeping", "Planting A Seed"

## Licence
Mixamo allows use inside a game but not passing the raw files on. `mixamo_in/` is outside the repository and any
converted raw clips go in a git-ignored folder; see `docs/ASSET_LICENCES.md`.
