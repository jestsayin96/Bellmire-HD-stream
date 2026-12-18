# Master pass checklist (Dec 16 night)

Order: Part A, then C, then D, then B. A part is ticked only when verified.
Screenshots: `renders/audit/fix13_*` and up. Nothing is pushed.

## Standing rules
- Nothing logged, paid or credited unless the real event visibly happened.
- NPC standing spots (crier, bard, priest, beggar) stay clear of furniture (docs + automatic check).
- Check line endings and indentation per file before patching.
- Realistic bodies stay the default.
- Quaternius licence copied to `licenses/` before committing any Quaternius file.
- Hub-first, minimal chat commands. Nothing pulls a hero out of the dungeon.

## Part A - bugs
- [x] A1 credit only for visible events - see docs/A1_CREDIT_AUDIT.md. Tested: errand pays nothing for an unseen clock and pays after seen work; fishing held while below, runs when up; arena + wild fights swing on screen. (Wild-fight visibility checked by code path; not staged with a far-camera animal.)
- [x] A2 grass: mask spans the valley, redrawn after the valley is built, clears grass past the town edge (fix13_grass_before_*/after_*)
- [x] A3 class change: refused while away, body/class sync tick, all 210 pairs verified
- [x] A4 hub bounties: hub v107 shows the desk's answer on the Bounties tab; game-side accept/check/abandon verified through the real request path. NOT click-tested signed in (needs a Twitch login)
- [x] A5 scouts report (real body, frame shots fix13_scout_*), raid + stray warning 40 s ahead via lookout/scout; tested with JESTS_RAIDS_FORCE=1 JESTS_RAID_T=75
- [x] A6 stalls: 2-minute watch, 99 walkers, 0 snags, 0 inside a stall frame (no code change beyond the earlier layout)
- [x] A7 bot answers rewritten (delving = channel-points reward), hub tab names fixed, hub shelves gain Apothecary + Chandler (hub v108)
- [x] A8 twelve lords in bot text; hub v109 adds the four lords; COMMANDS_DATA error gone
- [x] A9 floor-1 build 2.8 s -> 0.9 s cold (0.6 s warm); two single frames still ~60 ms (honest: spikes reduced, not gone)

## Part C - combat feel and waiting
- [ ] C1 muster area at the scar entrance
- [ ] C2 animations audit and wiring
- [ ] C3 spell casting takes time
- [ ] C4 festivals back on

## Part D - housekeeping
- [ ] D1 NPC-spot rule in docs + automatic check
- [ ] D2 bot matcher re-test
- [ ] D3 commits per verified part

## Part B - features
- [ ] B1 familiars and pets
- [ ] B2 Witches Guild and Assassins Guild
- [ ] B3 more spells/actions per class
- [ ] B4 grand festival
- [ ] B5 hub guide on every tab

## Notes (honest status)

- PAUSED by Mr E on 17 Dec. Open: A9 measurement/commit; the chibi characters seen in the square need a cause (census not yet run on current code); Parts C, D (D1-D3), B not started. Arena swing rate (C2 part) done early.
