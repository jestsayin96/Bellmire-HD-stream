# Overnight report, 18 Dec

Nothing was pushed. Nothing connected to Twitch. No reward was created or re-priced. The live world was **not** reset.
The five live save files have the same SHA-256 as before the night's work.

**Before streaming:** the fixes are tested in short runs; the only three-hour soak was on the build before them.

## Waiting for you
1. **World reset:** read [RESET_18DEC.md](RESET_18DEC.md) and the dry run, then say yes or no.
2. **Push** the two local branches when you are happy: `laptop` (game) and `hub` (hub, deploys as usual).
3. **New rewards** appear only when you set `rewards_resync=true`, after the push.
4. Choices I made that you may want to change: plain cheers are now only a show; letter rank S takes about 17 hours.

## Phase 0: hub
See [HUB_CHECKS_18DEC.md](HUB_CHECKS_18DEC.md).
- The familiar and Coven buttons failed for every viewer (database rule). Fixed.
- 20 real requests of yours were queued with the right shape; the 21st was refused correctly. They are long since old
  enough to be marked expired rather than run.
- The game reads all 24 request shapes tried without a refusal. One flaw: it lower-cases pet and guild names.
- Fixed on the `hub` branch: paths said level 10 (game: 5); bounty, job, quest, recipe, lesson and room were empty
  text boxes; the Exchange gave no answer; the header sign-in button stayed while signed in.
- Not fixed: one old "Recent requests" row shows "{name}" (old data).

## Phase 1: soak
[SOAK_3H_REPORT.md](SOAK_3H_REPORT.md). The old build was **not safe to stream**: all heroes ended up stuck on the way
to the scar. Fixed. Also fixed: a hidden hero could be paid for a beast fight.

## Phase 2: economy
[ECONOMY_18DEC.md](ECONOMY_18DEC.md), model output in [BALANCE_SIM.md](BALANCE_SIM.md).

| | before | after |
|---|---|---|
| Median purse after a month (model) | 24,000+ | about 310 |
| Hours to level 5 / 10 / 20 | 5 / 12 / 25 | 3 / 13 / 58 |
| Gold / XP per active hour | 2,400 / 2,680 | 1,300 / 770 |

The old model said about 150 gold because it spent on the viewer's behalf; the game never does.

## Phase 3: reset tool
Built and dry-run on copies only. Six heroes would go to level 1 with 50 gold, keeping who they are and what channel
points bought. Change of calling: 300 gold, once a week.

## Phase 4: rewards
[REWARDS_18DEC.md](REWARDS_18DEC.md): all 13 rewards, 5 bit shows and 5 welcomes ran in the test folder and were
photographed (`renders/audit/show_*.png`, `event_*.png`, `bits_*.png`, not committed). Gold and XP did not move.
Fireworks, coin showers and sparkles had never been visible anywhere; fixed.

## Final run over everything together
An 18-minute soak with everything in: no script errors, no crash, no stuck hero; delve, muster, raid, arena, cart
trip, wild fight, pet and fishing all happened. It also turned up, now fixed:
- **`!coven` and `!blades` never did anything**, in chat or from the hub (chat looked the town up through a function
  nothing sets). So the Coven buttons fixed in Phase 0 would still have done nothing before this.
- A Coven or Guild job gave up unpaid after 150 s, less than the walk can take. Now 420 s.
- The new bot answers were filed where they could never match, and the command sheet still priced a change of calling
  at 200.

Checked afterwards in short runs: an errand paid and gave 15 XP, fishing landed, and a Coven job walked, worked and
paid. **The full soak was not run again** after these last fixes.

## Open items
- Nothing tested against real Twitch (redemptions, cheers, follows, subs, raids, refunds).
- Video memory grew about 100 MB an hour over the soak; not proven to level off.
- Start-up pauses of up to 2 s in the soak's first two minutes; cause not found.
- "material is null" renderer messages around hit effects; standing-spot warnings for roaming crier, priest, bard
  and beggar; a HUD overlay warning. None crashed anything.
- The new hub pick-lists and Exchange message are checked for syntax only, not clicked while signed in.
- The hub's copy of `commands.json` is older than the game's; only its two changed prices were updated.
- `project.godot` shows a line-order change made by Godot; not committed.
