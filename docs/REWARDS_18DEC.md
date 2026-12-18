# Rewards, bits and welcomes, 18 Dec

Code: `scripts/point_shows.gd`. **Nothing was created, renamed or re-priced on the channel.** The new rewards (22 in all, with those in SUPPORTERS_18DEC.md and MENAGERIE_18DEC.md) are
made only when you set `rewards_resync=true` in `twitch.cfg`; a first run or a normal start never makes them.

Common rules: none gives gold or XP. A redemption is marked fulfilled only when the act has happened on screen. A hero
who is below or busy is waited for up to 20 minutes; a walk that takes over 7 minutes, or an act that cannot happen,
returns the points. If the game closes while one waits, it stays unfulfilled in Twitch's queue.

"Hours" below is how long an active viewer takes to earn the price at the usual rate of about 220 to 500 channel
points an hour for watching (Twitch's rates, not measured here).

## Channel points

| reward | cost | what is seen | reuses | refunded when | tested | hours |
|---|---|---|---|---|---|---|
| Fetch my familiar | 200 | familiar chases a thrown stick and brings it back | familiars | no familiar | screenshot | under 1 |
| Tavern round | 300 | hero walks to the inn, round bubble, folk cheer | town walk | hero never arrives | screenshot | about 1 |
| Rename my familiar | 300 | new name on the familiar, kept at reset | familiars | no familiar, no name | screenshot | about 1 |
| Battle cry | 400 | shout, ground slam, folk answer | speech, effects | no hero | screenshot | 1 to 2 |
| Serenade me | 500 | a minstrel plays, notes rise | townsfolk | no hero | screenshot | 1 to 2 |
| Dye my cloak | 1000 | cloak and armour take the colour, kept at reset | dyer | unknown colour | screenshot | 2 to 5 |
| Wizard's flourish | 2000 | pillar of light, lightning ring, fireworks | effects | no hero | screenshot | 4 to 9 |
| Arena bout | 2500 | walks to the arena and spars; waits while the arena beast is up | arena, swings | hero never arrives | screenshot | 5 to 11 |
| Open the coven | 3000 | walks to the hedge-hut and is sworn in; once, kept at reset | Coven | already in an order | screenshot | 6 to 14 |
| Feast in my name | 5000 | festival in the square in their name | festivals | never (waits out a raid) | screenshot | 10 to 23 |
| Name a street | 10000 | signpost with their name for 90 days | new | one each; 16 posts in all | screenshot | 20 to 45 |

The old rewards (Spotlight 100, Delving 150, Fishing 150, Join 150, Patch 300, Rally 500, Reclaim 500, Roll 750,
Teleport 1000) are untouched.

Cut on 18 Dec to fit the channel's cap of 50: Scout ahead, Light a candle, Muster the party. Renamed so nothing reads
like a Jesters Village reward: Arena bout, Wizard's flourish, Feast in my name, Court fool's joke, Mystery trunk.

## Bits

| cheer | new show | what it replaces for a plain cheer | Power-up button (unchanged) |
|---|---|---|---|
| 1 to 49 | Fireworks Pop | nothing (cheers under 250 did nothing) | |
| 50 to 149 | Lanterns | nothing | |
| 150 to 499 | Bard's Song | Town Heal from 250 | Town Heal, 250 |
| 500 to 999 | Grand Festival | Blessed Supplies | Blessed Supplies, 500 |
| 1000 to 4999 | Dragon's Shadow: a wyrm flies over, lands, leaves; no attack | Fortune's Favour, Festival of Plenty | Fortune 1000, Festival 2500 |
| 5000 and up | Summon the Host | Summon was at 7500 | Summon, 7500 |

**Judgement call for you:** a plain cheer is now only a show, because the old tiers handed every hero gold and
potions, and your rule is that no reward gives free gold. The five Power-up buttons you priced on Twitch still do
exactly what they did. Say if you want cheers to keep the old effects too.

## Welcomes

| event | what is seen | tested |
|---|---|---|
| Follow | a welcome at the gate with their name; a hero without a familiar gets one, otherwise a named pup for 90 s | screenshot |
| Subscribe | their name on a banner north of the square (12 at most, 90 days) | screenshot |
| Resubscribe | banner, and a small red hat on their familiar | hat confirmed on the pet; hard to see from far |
| Raid | the raiders arrive as visitors, with lanterns, fireworks and a song | screenshot |
| Hype train | song, fireworks, lanterns | screenshot |

## Local test commands (owner or a local test user only)

```
!testreward fetch            (fetch tavern rename cry serenade dye spell duel coven feast street)
!testreward dye crimson
!testevent follow            (follow sub resub raid hype)
!testbits 10                 (10, 60, 200, 600, 1200; 5000 and up summons the Host)
```

## Found on the way
Fireworks, coin showers and sparkles had **never been visible** anywhere in the game: the particles were made with
nothing to draw. Fixed, so festivals and raid victories now show them too.

## Not verified
- Nothing was tested against real Twitch: no redemption, cheer, follow, sub or raid has come from Twitch.
- The points refund and fulfil calls to Twitch.
- The waiting and refund timers over their full length.
- The reward prices against real viewers' point balances.
