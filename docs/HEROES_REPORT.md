# Realistic heroes report (Dec 16 2026)

The heroes brief and the follow-up rounds are done. Nothing pushed. Both flags are **off**, so the game plays as before until you flip them.
Per-item commits and screenshots: `docs/HEROES_CHECKLIST.md`.

## Look before flipping

```powershell
$env:UBH_ON='1'; $env:UBC_ON='1'; & "D:\1game\Godot_v4.7.2-stable_win64.exe" --path "C:\hd adventure\jests-hd-medieval-adventure"
```

Close that PowerShell window afterwards, or the two variables stay set in it.

## What was built

- Heroes of all 15 classes, man and woman, on the Universal base in the Ranger outfit.
- Our own plate (breastplate, fauld, thigh and shin plates, upper arms), cape, robe skirt, fur mantle and wizard
  hat, cut or built in Blender by `tools/blender/make_plate.py`. Helms are CC0 (Grab3D).
- Weapons, shields and lanterns sit on the new hands with the old angles; 87 held items all attach.
- With `UNIVERSAL_TOWNSFOLK` on, every townsperson role now switches, not only the eight trades.

## Round 3 (cosmetics, readability, raids, motion)

**Shop cosmetics (`d4b26b97`).** All of them now show on realistic heroes: 146 hats, 120 banners, 254 titles,
36 pets, 55 rings, 51 amulets, 49 cloaks, 48 boots, 51 gloves, 281 dyes, the rank sash and six armour tiers.
`tools/_cos_check.gd` puts each one on a hero and reports **0 unsupported**. That proves each one builds; I looked
at a sample of them, not all 1,091. Buying through the live shop was not tried.
- A hat with no shape of its own takes one from its name (hood, helm, cap, coif, circlet, mask, brimmed hat).
- Unlike the chibis, rogues, rangers, monks, bards and duelists see every hat they buy.

**Dark classes (`9087e5a4`).** Rogue is slate with a crimson shoulder wrap; necromancer is green with bone-white
shoulders.

**Monk and sceptre (`695efde3`).** Monk has a straw hat and red cape. The casters' tier 3-4 sceptre is the gilded
one with a blue stone. The sceptre is shared, so **chibi casters change too**. The white star-headed MoonStaff is
a separate weapon and is unchanged.

**Raid frame rate (`4fb4e3e9`).** Fleeing townsfolk asked for a new walking route every frame, and chasing
fighters about three times a second. Both now ask only when it matters. This applies with the flags off too.
The physics reading stayed near 23 ms; the saving was in the frame's script time. I measured FPS but did not
watch a whole raid to confirm raiders and runners behave as before.

**Watched in motion (`c20da202`).** Strips of frames about a tenth of a second apart, not live video.
- Fixed: legs punched through robes on every stride, and robe armour turned the mage drab brown.
- Still there: capes are stiff flat sheets that stick out, and legs pass through them in crouches.
- Still there: the ranger aims the crossbow one-handed like a pistol.
- Still there: the knight's shield swings wide behind on the sword attack.
- Still there: a robe is rigid, so a hero leaning far over looks like a tipped cone.
- The dungeon fight (floor 3, 9 kills, no errors) was only partly framed, so judge that one in the game.

## Round 4 (fit, after your live look)

Checked with `tools/_fit.gd`: all 15 classes, man and woman, from front, side, back and top, in the strips under
`renders/fit/` (`before_*` and `after_*`; the images are local, not committed). Your screenshots did not come
through, so I worked from your descriptions.

**What was wrong and is fixed**
- **Crossbow** (`7fe32e32`): now level and pointing where the hero faces, at rest, walking and aiming. Bows are
  held upright and staffs stand up (staffs still follow the hand in melee swings).
- **Green blocks by the ears:** the quiver's arrows, hung at chibi size. It is now slung across the back.
- **Pale tag on the chest** (`cbd52b6b`): the rank sash, a floating box. It is now painted on the clothes and
  moves with them, as are the amulet chain, gloves and boot cuffs, so they fit both sexes by construction.
  Ring, pendant, clasp and banner sit on the body; elf ears and orc tusks are head-sized; orcs have green skin
  (it used to tint the sleeves instead).
- **Capes** (`661e23bb`): hang from the shoulders, follow the back, fall under their own weight below the hips,
  stay clear of the legs, lie over robes and sway a little.
- **Armour tiers** (`ff463b0f`): robe-type armour no longer puts a full skirt on barbarians, rangers, rogues,
  monks and bards; plate classes have knee plates.
- **Also found:** casters at weapon tiers 1-2 held a grey mallet (now the gilded sceptre, chibi casters too);
  mages and warlocks were bald under their hats.

**Still off**
- The sword is carried pointing forward and up from the hip, as the chibis do. I left it.
- The crossbow is aimed one-handed and hangs at the hip at rest; there is no two-handed animation.
- The cape is a single sheet: it can pass through the quiver strap, a banner or a very wide swing of an arm.
- From the side a walking robe swings open and looks hollow above the boots.
- The sash edge is ragged where it crosses layered belts.
- A tip of the sash still shows through the cape at the right shoulder on some heroes.
- The knight's great helm sits high and reads as a bucket.
- Checked as posed stills and short strips; watching it live is still yours.

Frame rate is unchanged (95 calm, 72 in a test raid, flags on). The `[BODIES]` count still works: 0 chibi with the
flags on, all chibi with them off.

## Decisions for you

1. **Flip the flags?** `UNIVERSAL_HEROES` and `UNIVERSAL_TOWNSFOLK` in `scripts/townsfolk.gd`.
2. **Outfits Source pack ($15-20):** still not needed. It would buy richer armour and better capes.

## Frame rate

Normal launch, 57 people, wildlife on (`JESTS_FPS`, `tools/_fps.gd`):

| Live town | At the start | Now |
|---|---|---|
| Flags on, calm (Twitch on) | 52-65 | 92-116 |
| Flags off, calm (Twitch on) | 56-65 | 105-121 |
| Flags on, test raid (Twitch off) | 29 | 73-75 |
| Flags off, test raid (Twitch off) | 33 | 79-81 |

Calm was measured after the wildlife fix and before round 3.

## Chibi bodies

Six named townsfolk (chief, smith, healer, innkeeper, crier, priest) stayed chibi because their re-dress
ignored the flags. Fixed; the `[BODIES]` log line 9 s after load now counts every body. Still KayKit on purpose:
mounted riders (none exist at town level 1) and monsters that borrow the models (skeletons, ash wight).

## Not covered or not verified

- **Clips:** there is no bow and no two-handed-axe animation (a pistol shot and a heavy sword combo stand in),
  and only one death.
- Real-time smoothness is not verified; motion was judged from frame strips (see Round 3).
- Mounted cavalry stay KayKit.
- At the full RTS distance everyone is small; heroes are told apart mainly by the coloured ring. Name tags stay
  hidden as you chose earlier (key N shows them).
- The armour files are made from Quaternius meshes, so they stay in `assets/local_only/` and are not in the
  public repo. A fresh clone has no realistic bodies; rebuild the armour with the Blender script.

## Commits to push

Everything after `9856f741` on `laptop`, which includes the finished master brief. No Quaternius file is in them.
