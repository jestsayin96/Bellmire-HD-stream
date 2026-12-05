# Icons-27 - Bets and Town Events (hub_bets_text, hub_events_text)

4 Dec 2026, ART lane. 11 icons, 128px, in assets/icons/{bets,events} and web/icons/{bets,events}. Generator: tools/art/hubicons27.py (derived from hubicons26.py). Contact sheet and front/side/back in renders/art/hub27_icons/.
Chosen because these two hub panels had NO icon set (checked web/icons by name and docs/art ICON docs: no bets, no events). The WORK_PLAN "NEXT: bank/market_hall/stables/guild ladder" is stale: all of those ladders already exist in assets/buildings (town_bank, town_market t1-t4, town_stables, town_guild t1-t3).

The thing itself, no figures. Wear tracks outcome:
- bet_open = chest bound with hemp and a wax seal, coin stacks either side, chalk slate on a post ("the town holds the stake").
- bet_won = chest lid up, gold heaped over the rim, coins spilled. bet_lost = same chest dark and bare, lid fallen open behind, one coin rolled away.
- bet_push = level scale, equal coin stacks in each pan ("your stake is returned"). bet_closed = barred shutters, padlock, chalked notice.
- ev_festival = maypole with six ribbons. ev_raid = palisade with two stakes broken, arrow in a post, torn banner, dropped shield. ev_fire = charred frame, fallen beam, ash, flames and embers.
- ev_dragon = scorched ground, three claw gouges with ember edges, one fang, scales (no creature). ev_market = striped awning stall with apples, loaf, jug, crate. ev_quiet = bell on a post, no rope pulled, grass at the foot ("Nothing is happening in town.").

Checks: blank + border asserted in the generator on every 256 and 128 render, and again by re-opening all 22 saved 128px PNGs (assets + web copies): zero blank, zero border pixels, all 128px. Span > 0.6 of frame; subject-fraction gate (plinth hidden) > 0.05 on all 11 (ev_quiet failed at 0.047 and was scaled 1.3).
Looked at: front/side/back for the four lowest subject-fraction icons (quiet, fire, dragon, raid), then bet_lost, fire and dragon again after fixes. Found by looking and fixed: flames blew out to pale-yellow cones (deeper orange, emission 2.2), ash read white (darkened), bet_lost with its lid up read as a chair (lid now fallen open flat), dragon fang was a bright white cone (bone-tan, shorter).
SAID PLAINLY: ev_fire flames are still plain cones and ev_dragon's fang is still a cone; they read as the event at 128px by silhouette and colour, not as modelled fire or tooth. bet_open and bet_closed differ clearly, but bet_lost vs bet_won depends on the heap of gold and the open lid. ev_quiet is the thinnest subject (fraction 0.069).

Wiring (hub build): bet_open <- open list entries, bet_won <- won, bet_lost <- lost, bet_push <- push, bet_closed <- closed_now / err_closed; ev_festival/raid/fire/dragon/market <- kind_festival/raid/fire/dragon/market, ev_quiet <- kind_other and now_none / past_empty.
