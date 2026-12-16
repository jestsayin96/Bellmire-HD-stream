# Launch gate (brief Part C)

One fresh viewer walked through every system with `tools/_launch_walk.gd` inside the running game (no Twitch
connection), using the same entry points chat and the hub use. "Hub data" means the field is in the snapshot the
game builds (hero row has 155 fields); the hub PAGES were not clicked through against a live snapshot.
Screenshots: `renders/audit/c01..c08`.

| system | runs in game | data for hub | notes |
|---|---|---|---|
| enlist | Y | Y | |
| starter kit | Y | Y (`kit_given`) | granted at enlist; `!kit` says you already have it |
| town job / errand | Y | Y | hero walks to the board, pays after 5 minutes (+10g) |
| training yard | Y | Y | hub only; chat points to the hub |
| fishing | Y | Y | catches are stored (sell them for gold) |
| buy gear | Y | Y | nothing above the starter kit is sold until the smithy levels up |
| delve solo / party | Y | Y | |
| retreat | Y | Y | refused right after going in, by design |
| die, loot bag, respawn | Y | Y (`death_bags`, `bags_out`) | death was forced; the bag held 538g on floor 5 |
| durability / repair | Y | Y | |
| bank deposit / withdraw | Y | Y | hero walks to the bank first |
| inn room store / take | Y | Y | |
| craft | Y | Y | |
| Exchange list and buy | Y | Y | |
| own stall | Y | Y | |
| quest board / bounty | Y | Y | |
| check-in streak | Y | Y | hub only |
| dice table | Y | Y | |
| bets | points to hub | Y | no round was open, so none was placed |
| rally | Y | Y | |
| Shadow Hall join, job | FIXED | Y | the hub's Join only ever answered "it is on the hub" |
| jailed, bail | Y | Y | |
| reputation and prices | Y | Y | a fresh hero is quoted list price |
| specialisation at 10 | Y | Y | |
| rank F to S | Y | Y | |
| hero card | Y | Y | |

Empty for a brand-new hero (expected, they have none yet): spec, title, worn, quest, bets, bounties, stall history.
