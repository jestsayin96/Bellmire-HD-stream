# Owner's master prompt, 18 Dec (saved so it survives a context reset; do not commit)

One session. Phases IN ORDER, none started before the previous is finished. Make judgement calls
yourself; only hard stop = the live world reset. Build/review/improve until each phase is done.
No push (commit locally: `laptop` game, `hub` hub). No Twitch connection. Tests only via
tools/test_run with the isolated folder. Never touch the live roster/save files. Don't launch the
real game. At the end: push notification, final report in docs/ (commit nothing naming viewers).

Never: create/delete/rename/re-price channel rewards (new ones only via rewards_resync when told);
don't touch old fight-overlay rewards; reward titles start "Bellmire:" and no word "loot"; never
cheer for real (only local !testbits as owner/test user); no reward gives free gold/XP; never
type or ask for passwords/codes.

## Phase 0 (while the soak runs) - read only, hub checks. DONE: docs/HUB_CHECKS_18DEC.md
## Phase 1 (soak ends ~03:15)
docs/SOAK_3H_REPORT.md: memory+VRAM growth, FPS, errors, [FRAME-SPIKE] and [COLLISION-BLOCKED]
counts, hero idle at scar, credit without visible event, SHA-256 of the five live save files vs
start. Fix anything real. Go straight on. (Earlier soak spec also asked: 60 s metrics table/graph,
PATH-ABANDON, top 10 errors, which triggered events ran, plain "safe to stream?" verdict.)

## Phase 2 economy (apply and commit without asking; show before/after/target)
GOLD: active viewer purse ~150-300; >500 means saving for something big. Errand payouts -40% and
daily diminishing returns on repeating the same errand. Cap delve hoard floor scaling. Add/price up
sinks (Exchange, respec, dye, guild fees) so ~90% of income leaves.
XP: L5 ~3 stream h, L10 ~15, L20 ~60; months to cap. Diminishing XP from monsters far below level,
more for deeper floors/bosses, small steady XP from errands and lessons.
Explain why tools/_balance_sim.py says purse ~150 while the roster held >1000; fix the sim; add XP
and rank. Use soak ledger numbers. No credit unless the visible event happened.
(Earlier brief also wanted: gold+XP per hour per hero by source, hours to each level and rank F-S,
delve ceiling for deep parties, sim at 10/50/200 viewers, short in-game check vs model.)

## Phase 3 reset tool - DRY RUN ONLY (HARD STOP before live)
Reset to level 1 with starting gold/XP/gear/stats; KEEP name, Twitch ID, class, subclass, race,
background, every channel-point purchase. First audit every channel-point reward and which leave a
lasting mark. Choose class-change cooldown+cost after reset and say what. Full backup first, print
per-hero diff, write nothing; refuse live files without an explicit flag; test on copies only.
(Earlier brief: also reset bank, potions, oil, materials, bounties, errands, reputation, gold-spend
totals, guild/order membership, pets, Exchange listings; heroes get kept class's kit, spells, body.)

## Phase 4 rewards / bits / hooks
Every reward shows on screen; nothing credited/announced unless visible effect happens; hero in
dungeon -> hold until surface or refund (like fishing).
Points (suggested; list final): Fetch My Familiar 200, Tavern Round 300, Rename My Familiar 300,
Battle Cry 400, Serenade Me 500, Dye My Cloak 1000, Muster the Party 1500, Scout Ahead 1500,
Cast a Grand Spell 2000, Duel in the Arena 2500, Open the Coven 3000 (one-time), Hold a Feast 5000,
Name a Street 10000 (real signpost, season).
Bits: 1-49 Fireworks Pop, 50-149 Lanterns, 150-499 Bard's Song, 500-999 Grand Festival, 1000-4999
Dragon's Shadow (wyrm flies over and lands, no attack), 5000+ Summon the Host. Compare with current
tiers (Town Heal, Blessed Supplies, Fortune, Festival, Summon the Host); one clean final table.
Hooks: follow = gate welcome + starter pet; sub = name banner in guild hall; resub = small hat on
pet; raid in = raiders arrive as visitors with small festival; hype train = bard, fireworks, lanterns.
Each: visible effect, system reused, refund/hold rule; add to hub reward guide and Bellmirebro
answers; test in test folder with local commands; screenshot; price against Phase 2 gold pace.

## Phase 5
docs/OVERNIGHT_REPORT_18DEC.md: soak result; economy before/after + sim fix; reset dry-run summary
and diff; every Phase 0 hub result; table of every reward/tier/hook (status, screenshot, test, not
verified); open items. Push notification. Stop and wait.

## Notes for later phases
- Soak harness/logs: scratchpad soak3/ (run1.out, mem.csv, watch.log); live hashes scratchpad/live_before.json.
- After soak: run HubActions.translate on the hub payloads (kinds/args in hub_actions table rows
  91-112 and HUB_CHECKS); open hub bug: app.js SPEC_AT=10, game SPEC_AT=5.
- XP curve roster.gd _xp_needed = 100+60L+12L^2; award() roster.gd:890; errand PAY 10/20, 300 s;
  hoard floor*11*mult (delve.gd ~3004), chest floor*9 (~1853), kill 3+floor gold / 6+2*floor xp;
  respec 200g, reroll 120g, guild found 500g, Exchange tax 10%.
