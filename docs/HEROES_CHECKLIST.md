# Heroes brief checklist

Brief: `docs/HEROES_BRIEF.md`. Resume at the first item not done. Verified: **eye** = screenshot, **log** = numbers only.

| Item | Status | Result | Commit | Screenshot |
|---|---|---|---|---|
| 0 villagers at 125% (Mr E's pick) | done | eye + log: matches the 125% comparison; walking unchanged | d4b94af4 | renders/ubc/7_hero_zoomed.png |
| 1 plate Knight test | done | eye: male and female in 6 clips, front/side/level; plate follows the body with no stretching or floating. First pass had trousers through the thigh plates, fixed | c5a2b839 | renders/heroes/sheet_knight_a.png, _b.png |
| 2 decision: own armour or Source pack | done | own armour works: continue, buy nothing. Weak points: cape is a flat sheet, breastplate shows the muscle shape | c5a2b839 | same |
| 3 other classes | done | eye: all 15 roster classes, male and female, told apart by colour, helm, hat, hood, robe, cape | 512f8061 | renders/heroes/classes_level.png, classes_game.png, classes_attack.png |
| 4 weapons and gear on hands | done | eye + log: 87 held items all attach (the one reported failure is an empty table slot). Judged from one idle pose at distance | 521d6028 | renders/heroes/weapons_0..3.png |
| 5 clip mapping | done | log: all hero clip names resolve. Gaps: no bow (Pistol_Shoot stands in), no two-handed axe (Sword_Heavy_Combo), no death-B; unmatched names are animal, skeleton or file names | c6d1e3d6 | - |
| 6 identity and scale | done | eye: class-colour ground ring, 125% as villagers. At the full RTS distance bodies are small and dark classes rely on the ring. Hero name tags are hidden by design (key N), unchanged | 310c4f0b | renders/heroes/live_sheet.png, live_new_fps.png |
| 7 UNIVERSAL_HEROES flag | done | log: both flags on and both off run town and delve with no errors; default off. All NPC roles switch with the townsfolk flag (82 in town) | 310c4f0b | - |
| 8 frame rate | done | log: live town, 5 heroes, 60 s each, two rounds: chibi 63.6 / 64.7 fps, realistic (with 82 townsfolk) 61.6 / 62.0; _process mostly 12-23 ms both | 2778a07b | - |
| 9 soak and report | done | log: 8 min, both flags on, median 61 fps, no script errors | (this commit) | - |

## Notes and judgement calls
- 1: armour meshes are derived from Quaternius geometry, so they stay in assets/local_only/ubc/armour; tools/blender/make_plate.py rebuilds them. Grab3D helms are CC0 (licence copied).
- 3/4: robes can still show a leg in deep lunges. UNIVERSAL_HEROES edits to townsfolk.gd are in the item 5 commit.
- 7: not switched: mounted cavalry (still KayKit). Shop cosmetics (hats, cloaks, banners, dyes, rank sash, armour-tier look) do not show on realistic heroes.
