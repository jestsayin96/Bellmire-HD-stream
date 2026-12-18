# Master pass checklist (final, 17 Dec). Nothing pushed.

| Item | Status | Evidence | How tested |
|---|---|---|---|
| A1 credit only for visible events | done | docs/A1_CREDIT_AUDIT.md | errands, wild fights, fishing hold, lessons, finds, scouts each driven in the game |
| A2 grass everywhere | done | fix13_grass_before_* / after_* | four sites before and after |
| A3 class change | done | fix13_class_ranger_to_necromancer | all 210 class pairs; respec refused while away |
| A4 bounties | done game-side; hub v107 feedback line | - | game request path driven; NOT click-tested signed in (needs Twitch login) |
| A5 scouts + warnings | done | fix13_scout_* | full trip; raid gate forced; 40 s warning |
| A6 stall crashes | done | - | 2-minute watch, 99 walkers, 0 snags |
| A7 bot + shops | done | - | 38-question matcher, hub shelves = chat prices |
| A8 twelve lords | done | - | COMMANDS_DATA error gone; hub v109 |
| A9 floor-1 stutter | partly | - | first floor 2.8 s -> 0.9 s; single frames still ~60 ms |
| C1 muster area | done | fix15_muster_* | three heroes arrive, sit/chat/gear seen, launches at the 50 s cap, no idle failures |
| C2 animations | done (hero side); monsters already had clips | fix14_strip_*, docs/ANIMATION_AUDIT.md | three classes' swing strips; arena earlier |
| C3 spell casting | done | fix14_cast*, fix16_* | cast bars, interrupt, begins/casts/fizzles lines |
| C4 festivals on | done | - | fired, called idle hero only, delving hero stayed below |
| D1 standing spots | done | docs/NPC_STANDING_SPOTS.md | automatic check found and fixed a planter near the bard |
| D2 bot matcher | done | - | 42/42 tabs, 38 questions, chatter silent |
| D3 commits | done | git log on `laptop` and `hub` | |
| B1 familiars | done | fix17_pet | pick, name, persist, follows a walking hero |
| B2 orders | done (huts are plain boxes) | fix18_* | join gating, job paid only after seen work, rank-up |
| B3 spells and moves | done | fix16_meteor_* | landing driven for all six; moves seen in feed |
| B4 grand festival | done | fix20_grand_* | stage, maypole, tables, bard on stage |
| B5 hub guide | done | - | all 43 tabs have a guide line |
| Extra: wagons / crates | done | fix19_* | carters at hub, porters carry crates, shafts at hand height |

## Follow-up pass (17 Dec), screenshots in renders/audit/

| # | Item | Status | Screenshots | How tested |
|---|---|---|---|---|
| 1 | Familiars | done | fix21_pet_kinds, fix21_pet_corgi_duck, fix21_pet_walk_strip | each kind beside a standing hero; fox walking |
| 2 | Six big spells | done | fix21_spell_{meteor,blizzard,tempest,hex,siphon,sunfire} | real delve floor; marks staged 4.5 m off, cast forced, scar misfire off for capture |
| 3 | Grand festival | done; no mouth movement (no face shapes) | fix21_grand_{wide,pole,bard}_strip | festival started by script; 26 visitors; music playing flag |
| 4 | Order buildings | done | fix21_hut_fronts, fix21_huts | built at boot; a coven job walked and paid |
| 5 | Muster benches | done | fix21_muster_sheet | five heroes placed at the mouth, five seated |
| - | Armour fit (ranger) | done | fix21_rg_sheet (before), fix21_rg_sheet_after, fix21_lineup_m | six angles x three clips; all 15 classes |
| 6 | Cart lanes + porter | done; porter arms swing rather than cradle the crate | fix21_cart_strip, fix21_porter_strip, fix21_porter_5 | one cart trip followed; one porter followed to a stall |
| 7 | Monster attack/react | done | fix21_monster_strip | skeleton, slime, rat held still and made to attack and take a hit |
| 8 | Hub bounties | game side only; not click-tested signed in | - | see report for steps |
| 9 | Floor-1 spike | not reproduced | - | 4 builds, 2 launches: worst frame 31 ms |
