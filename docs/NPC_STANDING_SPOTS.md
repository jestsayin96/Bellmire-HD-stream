# NPC standing spots must stay clear (rule, 17 Dec)

Four townsfolk stand in one place and do their job from it: **the crier, the bard, the priest and the beggar**.
**Nothing solid may stand within 1.5 m of any of those four spots** - no bench, stall, planter, barrel, statue,
lamp or other furniture. (A bench on the crier's spot once made him abandon his path: log `PATH-ABANDON role=crier`.)

## How it is kept
- `Town.NPC_SPOTS` lists the spots. Street furniture (`_planter`, and any new prop placer that calls `_near_npc_spot`)
  stays 3.2 m off them. When you add a prop placer, call `_near_npc_spot(p)` first.
- `Town.standing_spot_check()` is the automatic check. It runs on every boot (20 s in) and prints
  `[STANDING-SPOT] OK ...` or raises an `ERROR: STANDING-SPOT: <role>'s spot ... has furniture N m from it`. It reads
  every solid the town registered (`_objs`, `[pos, radius]`) against each of the four people's first stop.
- A change that moves a spot or adds furniture near one is not done until the boot log says `OK`.
- Test harness: `tools/_spots_check.gd` (drop it in the capture folder) prints the nearest solid gap for each spot.
