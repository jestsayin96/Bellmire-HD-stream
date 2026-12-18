# Master prompt 2: report (18 Dec)

All phases are built and committed locally (game branch `laptop`, hub branch `hub`). Nothing is pushed, nothing
connected to Twitch, no reward or Power-up was created, the world reset was not run, no bits were cheered.

**Before you stream:** nothing here has been fed by real Twitch, and the three-hour soak on this build had not run
when this was written (its result is added at the bottom).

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
