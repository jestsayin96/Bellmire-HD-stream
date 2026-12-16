# Realistic heroes report (Dec 16 2026)

All nine items are done. Nothing pushed. Both flags are **off**, so the game plays as before until you flip them.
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

## Decisions for you

1. **Flip the flags?** `UNIVERSAL_HEROES` and `UNIVERSAL_TOWNSFOLK` in `scripts/townsfolk.gd`.
2. **Outfits Source pack ($15-20):** not needed. Our plate deforms cleanly. Buy it only if you want richer armour:
   ours has no engraving, the breastplate shows the muscle shape, and the cape is a flat sheet.
3. **Shop cosmetics.** Hats, cloaks, banners, dyes, the rank sash and the change of look with armour tier do
   **not** show on realistic heroes. Viewers who paid for them would lose them. I would rebuild these before
   flipping the hero flag.
4. **Weakest classes:** rogue and necromancer (near-black, hard to pick out without the ring), monk (no headgear
   or cape), and the casters at tier 3, whose sceptre reads as a white mallet.

## Frame rate (re-measured after your live run)

The first figures here (62 against 64) came from a test harness with no Twitch and no game camera, so they were
not your conditions. These are from a normal launch, 57 people, wildlife on (`JESTS_FPS`, `tools/_fps.gd`):

| Live town | Before wildlife fix | After |
|---|---|---|
| Flags on, calm (Twitch on) | 52-65 | 92-116 |
| Flags off, calm (Twitch on) | 56-65 | 105-121 |
| Flags on, test raid (Twitch off) | 29 | 48 |
| Flags off, test raid (Twitch off) | 33 | 54 |

The cost was the wildlife script looking up the nearest road for every walking animal every frame. A raid is
still the heaviest moment, with physics at about 23 ms of the frame; that has not been looked into.

## Chibi bodies

Six named townsfolk (chief, smith, healer, innkeeper, crier, priest) stayed chibi because their re-dress
ignored the flags. Fixed; the `[BODIES]` log line 9 s after load now counts every body. Still KayKit on purpose:
mounted riders (none exist at town level 1) and monsters that borrow the models (skeletons, ash wight).

## Not covered or not verified

- **Judged from stills.** Smoothness of attacks, casting, walking and the cape in motion was not watched.
- **Clips:** there is no bow and no two-handed-axe animation (a pistol shot and a heavy sword combo stand in),
  and only one death.
- Robes can show a leg in a deep lunge.
- Mounted cavalry stay KayKit.
- At the full RTS distance everyone is small; heroes are told apart mainly by the coloured ring. Name tags stay
  hidden as you chose earlier (key N shows them).
- The armour files are made from Quaternius meshes, so they stay in `assets/local_only/` and are not in the
  public repo. A fresh clone has no realistic bodies; rebuild the armour with the Blender script.

## Commits to push

Everything after `9856f741` on `laptop`, which includes the finished master brief. No Quaternius file is in them.
