# Mechanics and audit report (brief: docs/GAME_MECHANICS_BRIEF.md, 16 Dec)

Branch `laptop`, hub branch `hub`. Nothing pushed. Details: `AUDIT_REPORT.md`, `LAUNCH_GATE.md`, `BALANCE_SIM.md`.

Changed from the brief on Mr E's instruction: realistic bodies are now the default (`UNIVERSAL_TOWNSFOLK` and
`UNIVERSAL_HEROES` true). A clone without the git-ignored packs falls back to chibis.

## Built
* Four wyrm whelps, four great wyrm bosses, and the dragon attack on the square (from town level 3).
* The Exchange: the Factor's stall, `!exchange`, hub panel (hub v105).
* Chat bubbles with stable personalities; three guards, braziers and a bench at the scar post.
* `scripts/headwear.gd`: hats and helms built to each head.

## Fixed
* Fit (Mr E): headwear, hip and knee armour, robe waists, weapon and shield carry.
* Stalls empty and unmanned; 3 houses missing; grass through the square, yards and arena; far-off bubbles.
* Camp tents; rally beasts all shown as "marrow hewer"; strays never reaching the guards; E3PO walking off.
* Gaol roof hiding prisoners; two T-posing minibosses; Divine Smite pipes; square black at night.
* Stream panes covered by dark slabs; the hub's Shadow Hall "Join" doing nothing.
* Saves: atomic with backups; an unreadable roster is never overwritten; bad gear tiers are clamped.

## Hardening (Part D)
| item | result |
|---|---|
| D1 soak | **30 minutes, not the 6 hours asked** (windowed, raids/rallies/festivals/delves/dragons every few minutes): 0 script errors, memory flat at ~912 MB from minute 4, 0 orphan nodes, 48-84 FPS, one 2 s hitch at minute 20 |
| D2 recovery | read in code, **not forced**: EventSub and chat reconnect with backoff, 401 refreshes the token, database requests time out and release. A dead token needs Mr E to sign in again; the game keeps running |
| D3 persistence | done (`scripts/safe_file.gd`) |
| D4 balance | model only: sinks take back ~88%; nothing runs away; rank spread not modelled |
| D5 hygiene | 465 `*.bak_*` files (50 MB) in `scripts/`, none tracked. Proposed, not done: move them out of the project to a dated folder. Nothing under `assets/local_only/` is tracked |

D5 licences: tracked Quaternius files (`addons/quaternius_monsters`, animals `uaa`, `monsters/cc0/quat`,
`nature/qn`, gear `artifact` and `shields`, `props`, `characters/uacp`) carry CC0 licence files. The QAL text on
quaternius.com is the open question already noted in `licenses/INDEX.md`. `assets/gear/armour` and
`assets/gear/custom` have no licence file recorded in `licenses/`: worth confirming where they came from.

## Open
* 6-hour soak; forced outage tests; OBS load was not simulated; town does not reach 100 townsfolk.
* Hitches of up to 2 s when an event spawns.
* FX-11 loot half not revisited. Hub pages not clicked against a live snapshot.
* Fit: dark slivers can show behind the knee and at the collar; the crossbow is held one-handed.

## To publish (Mr E, from PowerShell)
Game, from `C:\hd adventure\jests-hd-medieval-adventure`:

    git push origin laptop

Hub: `3bd79cb8` and `77d038ab` are on branch `hub` only. The live site updates from a `deploy hub <commit>` commit
on `main`, pushed as `deploy-hub-N:main`; **that deploy commit has not been made**, so the Exchange panel is not live
until it is. The game's Exchange works from chat (`!exchange`) without it.

## Commits
* `03d739c9` C + D3: launch-gate walk; Shadow Hall join works from the hub; saves are atomic with backups and never overwrite an unreadable roster
* `6a982625` B5: bot answers for the Exchange, the wyrms and the dragon attack; record what was already done
* `ef02c23f` B4: the Exchange - consignment stall, Factor, tax, escrow, chat and hub actions, self-test
* `fba1ff77` B2: braziers, a bench and a third guard at the guild post, with a relief rota
* `4e9d274b` Fit pass: guards stand their halberds upright
* `f211e1a2` Fit pass: headwear built to each head, armoured hips and knees, belted robes, weapons and shields carried properly
* `58c46e0a` B3: chat bubbles with stable personalities, friends and rivals, real gossip, class voices
* `ce68a051` B1: four wyrm whelps, four great wyrm bosses, and the dragon attack on the square
* `8e3960cf` Audit A13: frame rate table
* `66c5e0a2` Audit A9: no grass through the shop yards
* `b1884e5e` Audit A11: pane name chips stay one line; 'an owl'
* `215b698b` Audit A9/A10: rigged minibosses no longer T-pose
* `40f7f989` Audit A7/A8/A12: lamps on the square, Divine Smite reads as light
* `3c913d34` Audit A4-A6: strays reach the post and are fought, the pair hold the door, E3PO carried to a cell, open-barred gaol
* `f98a0c3e` Audit A3: real tents, no grass on the arena sand, rally beast wears its own name and body
* `c9fda28d` Audit A1/A2: stock and man the market stalls, no grass on the square, houses stepped off roads, far bubbles hidden
* `2ab65959` Realistic bodies are the default: UNIVERSAL_TOWNSFOLK and UNIVERSAL_HEROES true (chibis stay as the fallback)

Hub: `3bd79cb8` v105 Exchange panel, `77d038ab` v106 wyrms.

## Screenshots
`renders/audit/` (not committed), named by brief item: `a1_`..`a13`, `b1_`..`b4_`, `c01`..`c08`, `z_chibi_`; fit sheets in `renders/fit/`.
