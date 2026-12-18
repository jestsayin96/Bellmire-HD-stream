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
