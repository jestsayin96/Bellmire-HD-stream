# Master prompt 2: report (18 Dec)

All phases are built and committed locally (game branch `laptop`, hub branch `hub`). Nothing is pushed, nothing
connected to Twitch, no reward or Power-up was created, the world reset was not run, no bits were cheered.

**Before you stream:** nothing here has been fed by real Twitch. The soak on this build was cut to one hour; see
[the soak and the later changes](#soak-and-later-changes-18-dec-afternoon) at the bottom.

## Phase A: fit (details: [FIT_AUDIT_18DEC.md](FIT_AUDIT_18DEC.md))
| slot | cases | passed before | passed after |
|---|---|---|---|
| weapon | 106 | 6 | 104 |
| armour | 30 | 2 | 29 |
| hat | 26 | 12 | 26 |
| shield / ring / boots / gloves / amulet | 30 | 0 | 30 |
| cloak, banner | 10 | 8 (cloak) | 10 |
| calling outfits | 30 | 9 | 16 |

The limits and several corrections to the test are my own calls; the audit lists them. Sample sheets:
![armour](fit_sheets/armour.png)
![hats](fit_sheets/hats.png)
![weapons](fit_sheets/weapons.png)
![rarity](fit_sheets/rarity.png)

## Phase B: Power-ups, rewards, subscribers ([SUPPORTERS_18DEC.md](SUPPORTERS_18DEC.md))
Status: built; all run with faked events, no script errors, no gold or XP given. ![sheet](phase_b/sheet.png)

## Phase C: Menagerie ([MENAGERIE_18DEC.md](MENAGERIE_18DEC.md))
Status: built and tested; 20 adopted pets cost no frame rate. Pens, not a building. ![sheet](phase_c/sheet.png)

## Phase D: cosmetics
| item | status | how tested |
|---|---|---|
| Dye my cloak | already built; cloaks pass the fit test | fit test |
| Design my banner | built, offered (banner shape passes) | fit test on 3 outfits x 2 bodies; run in town |
| Veteran tabard | built, worn automatically by subscribers | fit test 6/6; run in town |
| Statue in the square | built, stands through resets | run in town |
| Season keepsake (a circlet, one per 30 days) | built | run in town; seen on the body, not photographed well |
| Mystery trunk (verified hats and banners only) | built | run in town |
| Gift a cosmetic (courier) | built | run in town |
| Travelling merchant stall | built | run in town |
| Pet outfit | **built but hidden**: an animal's head has no fit test | not offered anywhere |

![tabard, banner, statue](phase_d/sheet.png)
![merchant](phase_d/stall.png)

## What you create by hand on Twitch
### Power-ups (title exactly; "text" = viewer input on; prices are suggestions)
| title | bits | text |
|---|---|---|
| Bellmire: Bless a Hero | 100 | no |
| Bellmire: Name a Tavern Drink | 100 | yes |
| Bellmire: Coloured Nameplate | 100 | yes |
| Bellmire: Plaque in the Hall | 200 | no |
| Bellmire: Town Crier | 200 | yes |
| Bellmire: Hero Crown | 200 | no |
| Bellmire: Choose the Weather | 300 | yes |
| Bellmire: Phoenix Feather | 300 | no |
| Bellmire: Name the Arena Beast | 300 | yes |
| Bellmire: Hero Frame | 300 | no |
| Bellmire: Choose the Next Lord | 500 | yes |
| Bellmire: Festival Theme | 500 | yes |
| Bellmire: Adoption voucher (uncommon) | 500 | yes |
| Bellmire: Season Keepsake | 750 | no |
| Bellmire: Adoption voucher (rare) | 1500 | yes |
| Bellmire: Statue in the Square | 2000 | no |
| Bellmire: Lord of the Manor | 5000 | no |
| Bellmire: Adoption voucher (legendary) | 5000 | yes |

### Channel-point rewards
The game makes these itself when **you** set `rewards_resync=true`: everything in `REWARDS` in
`scripts/point_shows.gd` (**22** after the trim of 18 Dec) on top of the 9 older Bellmire ones, 31 Bellmire in all.
With the 19 Jesters Village rewards that is exactly Twitch's cap of 50, so there is no spare slot. Scout ahead,
Light a candle and Muster the party were cut; see `docs/REWARDS_18DEC.md` for the renames.

### Sign-in
Power-ups need `bits:read`, which the game already asks for, so no new sign-in should be needed (not verified).

## Hub
Supporters panel (bell tower, friends, plaques, pours, merchant, Menagerie), card frames, claim forms, guide to every
reward and Power-up (v119). BellmireBro has answers for the new rewards.

## Not verified, or not done
- Nothing has come from real Twitch: redemptions, Power-ups, subs, gifts, raids.
- **Power-ups cannot be refunded** (Twitch documents no way). A perk that cannot happen is held, not dropped.
- The hub's new forms were never clicked signed in.
- Choosing in the hub covers adoption vouchers, which pet walks, nameplate colour and hero title. Other choices are
  typed on Twitch.
- The typed-text filter is a short word list plus a link block. It will not catch everything.
- Guild-hall "seats" are pieces standing near the hall, not inside it.
- Start-up is about 8 s longer (armour fit prepared once).

## Soak and later changes (18 Dec, afternoon)

### Owner's instruction
"Let's just do, instead of 3 hours, we'll do 1 hour ... 3 hours is too long. I am a content creator, so I need to be
creating content. So we can't be doing long hours. So we'll just start doing 1 hour soaks." From now on a soak is one
hour. The three-hour run that had started was stopped after it had passed one hour.

### The soak
Build `1a13665e` (phases A to E, before the reward trim). 15:36 to 16:45, **68 minutes**, one run, no restart.
Isolated test folder, saving off, ledger on, no Twitch.

| measure | result |
|---|---|
| Script errors, parse errors, crashes, freezes | none |
| Live save files (roster, reputation, gold sinks, town stats, guilds) | unchanged (same checksums) |
| Frame rate | average 76, slowest minute 52 |
| Lowest 1% | average 26, worst minute 16 |
| Longest single frame | 335 ms, in the first ten minutes |
| Memory | 833 to 962 MB, level after the first half hour; no orphan nodes |
| People in town | 70 to 75 |
| Events that fired (2 or 3 times each) | delve, muster, wild fight, raid warning, raid, cart trip, arena rally, market and grand festival, dragon attack, hero-return festival, pet following |
| Stuck on the road to the scar (the morning's blocker) | not seen; longest stretch on the road was 13 minutes, with gold, XP and kills moving across the run |

**Open items from this run**
- Three muster warnings: a hero stood idle near the scar for over 90 s, at three different musters. All three heroes
  show later delves or gold and XP changes. Not investigated.
- Two heroes were indoors with no destination for the last 11 to 14 minutes. One had just come home and paid for
  lodging. I could not confirm that this is ordinary resting and not another way of getting stuck.
- Seven things the soak was waiting to see had not happened yet when it was stopped. Because it was stopped early, it
  did not print their names or the final event tally.
- Eight "material is null" engine errors when hero bodies are rebuilt (`universal_body.gd`). Nothing visibly wrong.
- Whether you were using the PC for anything else in this window is not known; no time was excluded.
- One hour does not test what only shows after several hours.

For comparison, the morning's three-hour run (`487b8079`, [SOAK_3H_FINAL.md](SOAK_3H_FINAL.md)) **failed** with
heroes stranded. The cause was fixed and checked in two 14-minute runs before this one.

### Reward trim (after the soak build)
The channel has 28 custom rewards (9 Bellmire, 19 Jesters Village) and Twitch allows 50.
- New Bellmire rewards defined before: 25. Now: **22**. Cut: Scout ahead, Light a candle, Muster the party.
- Renamed: Duel in the arena to **Arena bout**, Cast a grand spell to **Wizard's flourish**, Hold a feast to
  **Feast in my name**, Jester's joke to **Court fool's joke**, Mystery chest to **Mystery trunk**, and the Power-up
  Name the Rally Boss to **Name the Arena Beast**.
- **Bug found:** "Mystery chest" would never have been created, because the game refuses titles containing "chest".
- The nine older rewards are unchanged. Nothing was created, renamed, deleted or re-priced on the channel.
- 28 + 22 = 50: there is no spare slot. If any other reward is added first, the last ones will not be made.
- Also updated: bot answers (`data/commands.json`), reward and supporter docs, hub guide (**v119**, branch `hub`).

### Tests after the trim
- Full self-test: no script errors, no failures.
- All 31 Bellmire titles: none refused by the title filter, none duplicated, 22 marked new.
- Redeemed with a local test hero: Wizard's flourish, Feast in my name, Court fool's joke and Mystery trunk were all
  fulfilled. Arena bout was accepted but the hero had not reached the arena when the test ended; only its title
  changed, and it was tested before the rename.
- Not tested: anything against real Twitch.

### A mistake of mine
A first title check was started outside the test wrapper, so it ran headless against the **real** Godot user folder.
It failed to compile, hung, and I stopped it. It wrote only Godot's own log files there (which also drops the oldest
log); the save files have the same checksums as before. The check was then rerun in the test folder.
