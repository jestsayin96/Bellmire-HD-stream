# Icons-25 - Name in Town, The Fallen, Daily check-in (hub_morality_text, hub_fallen_text, hub_daily_text)

4 Dec 2026, ART lane. 11 icons, 128px, in assets/icons/{morality,fallen,daily} and web/icons/{morality,fallen,daily}. Generator: tools/art/hubicons26.py (derived from hubicons25.py).
Chosen because these three hub panels had NO icon set at all (checked web/icons by name: no morality, fallen, daily, ladder, encyclopedia-by-name hits). All building tier ladders (incl. bank, stables, guild, market, bathhouse, mage tower) were already shipped.

The things, no figures. Wear tracks standing: shadow = door barred with crossed planks, cold lantern; shady = door left ajar, one plank, cold lantern;
neutral = blank signboard, nothing on it; good = oak door, lit lantern, bread and jug on the step; virtuous = lit brass lanterns, green wreath, brass plate (rare rim).
fallen_stone = headstone with chalk tally; fallen_empty = bare staked plot and a spade ("No one has fallen. Yet.").
daily_ready = ledger open, today unmarked; daily_done = ticked + red wax seal; daily_missed = gap in the line, candle guttered out and dull; daily_streak = chalk tally board.

Checks: blank + border asserted on every 256 and every 128 downsample (all 11 passed); span > 0.6 of frame; subject-fraction gate (plinth hidden) all > 0.05.
Front/side/back looked at for the worst four by subject fraction (neutral, fallen_empty, daily_ready, daily_done), then daily_done/missed, mor_shady, fallen_empty after fixes.
Found by looking: first ledgers had candle/inkpot hanging off the plinth edge and the book overhanging the rim (fixed: moved in, book shortened).
SAID PLAINLY: the three ledger icons are small and low (subject fraction ~0.09) and differ from each other by a small seal / candle only; they read at 256 but are the weakest of the set at 128. mor_shady vs mor_shadow differ by door state only.

Wiring (hub build): morality tiers mor_shadow/shady/neutral/good/virtuous <- hub_morality_text tier_* keys; fallen_stone <- fallen list entries, fallen_empty <- fallen.empty;
daily_ready/done/missed <- ready / done_today / streak_broken; daily_streak <- streak / milestone.
