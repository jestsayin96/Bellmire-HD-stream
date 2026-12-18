# Power-ups, supporters and new rewards (Phase B, 18 Dec)

Code: `scripts/supporters.gd`. Saved in `user://supporters.json`, which the world reset does not touch.
Tested in the isolated folder with faked events (no Twitch, no real bits): all 13 Power-ups, the six new rewards,
sub / resub / gift, the goal tower. No script errors; no gold or XP changed. ![sheet](phase_b/sheet.png)

## Power-ups you create by hand on Twitch
The game matches on the TITLE, so type it exactly. "Text" = turn on viewer input. Prices are suggestions.

| title | bits | text | what is seen |
|---|---|---|---|
| Bellmire: Bless a Hero | 100 | no | golden light and sparks on their hero, 10 min |
| Bellmire: Name a Tavern Drink | 100 | yes | the drink on the tavern's board, and on the hub |
| Bellmire: Coloured Nameplate | 100 | yes (colour) | name over their hero in that colour, a season |
| Bellmire: Plaque in the Hall | 200 | no | their name on the donor wall, a season |
| Bellmire: Town Crier | 200 | yes | a crier reads it out; one message every 20 s |
| Bellmire: Hero Crown | 200 | no | a crown over their hero, a season |
| Bellmire: Choose the Weather | 300 | yes (rain, snow, fog, sun) | 10 minutes, every pane |
| Bellmire: Phoenix Feather | 300 | no | lost bag and fallen hero come back; held if nothing is lost |
| Bellmire: Name the Rally Boss | 300 | yes | the arena beast's name, this fight or the next |
| Bellmire: Hero Frame | 300 | no | gold frame on their hub card |
| Bellmire: Choose the Next Lord | 500 | yes (lord's name) | that lord rises on the next boss floor of its rank |
| Bellmire: Festival Theme | 500 | yes (harvest, winter, masked) | a themed festival in the square |
| Bellmire: Lord of the Manor | 5000 | no | seat by the guild hall, banner, title, a season |

Any other Power-up keeps the old town-wide tier for its bits.

**Power-ups cannot be refunded** (Twitch documents no way). A perk that cannot happen at once is held and retried.

## New channel-point rewards (made only when you set `rewards_resync=true`)
Light a candle 100 · Jester's joke 300 · Reroll my bounty 400 · Skip the queue 800 · Request a tune 1000 · Hero title 1500.

## Automatic
Bell tower: rises a quarter at a time to 7,500 bits (all cheers and Power-ups), then chimes on the hour.
Subscribers: banner; resubs get the crier and a parade; one story chapter a month; a monthly feast seated by tier.
Gifts: Patron title; frame at 5, plaque at 10, Great Patron at 25; five or more at once is a Harvest Festival.
First cheer and first sub: a hero-card frame reward.

## Sign-in you must do
Power-ups need the broadcaster token to hold `bits:read`. The game already asks for it for cheers, so **no new
sign-in should be needed**. Not verified against real Twitch.

## Test commands (your account or a local tester)
`!testpower <key> [words]`, `!testreward <key> [words]`, `!testevent sub|resub|gift|...`

## Not done, or not checked
- Nothing has come from real Twitch. The event fields follow Twitch's reference page.
- "Claim or choose in the hub" covers changing a nameplate colour or hero title. Other choices are typed on Twitch.
- The typed-text filter is a short word list and blocks links. It will not catch everything.
- Hero frames show on the hub only. The hub panel was checked with made-up data, not signed in.
