# BOUNTY ICONS (System 28) - Icons-13

Generator: tools/art/hubicons14.py. Run: blender -b -noaudio -P tools/art/hubicons14.py -- <repo> icons|views [keys]

13 icons, 128px (256px masters in renders/art/hub14_icons/), one per bounty.gd CATALOGUE id. Key = `bounty_<catalogue id>`.
Outputs: assets/icons/bounty/<key>.png and web/icons/bounty/<key>.png (hub copy).

| key | bounty | rim | opaque | subject frac |
|---|---|---|---|---|
| bounty_slay_ten | Bounty: Pest Control | common | 0.196 | 0.06 |
| bounty_slay_fifty | Bounty: Dungeon Sweep | uncommon | 0.211 | 0.11 |
| bounty_slay_hundred | Bounty: Beast Breaker | rare | 0.224 | 0.12 |
| bounty_clear_three | Bounty: Shallow Diver | common | 0.208 | 0.12 |
| bounty_clear_ten | Bounty: Depths Walker | uncommon | 0.254 | 0.17 |
| bounty_clear_thirty | Bounty: Underking | rare | 0.228 | 0.15 |
| bounty_errand_five | Bounty: Willing Worker | common | 0.195 | 0.09 |
| bounty_errand_twenty | Bounty: Town Hand | uncommon | 0.200 | 0.12 |
| bounty_craft_five | Bounty: Forge Starter | common | 0.189 | 0.08 |
| bounty_craft_twenty | Bounty: Workshop Regular | uncommon | 0.191 | 0.11 |
| bounty_scout_three | Bounty: Wide Eyes | common | 0.193 | 0.07 |
| bounty_scout_ten | Bounty: Trailblazer | uncommon | 0.219 | 0.08 |
| bounty_streak_five | Bounty: Faithful | common | 0.190 | 0.08 |

Wear rule: wear tracks bounty tier. Tier 1 (common rim): torn paper on a bare wooden post, wood and bone. Tier 2 (uncommon rim): clean paper, iron nails, red wax seal, iron and brass. Tier 3 (rare rim): cut-stone post, gilt border, gold seal, steel and gold. Plainness: no figures, only the notice and what the bounty is about.

Proof: every icon passed opaque > 4%, empty border, span > 0.6 of frame, subject-without-plinth > 5% (gates assert and fail loudly). Contact sheet and front/side/back views looked at for Beast Breaker, Underking, Depths Walker, Trailblazer. Known soft spots: the Underking crown floats above its pit by design; Depths Walker steps read as a slab from the side.

Existing bounty_open / bounty_claimed / bounty_lapsed (hub4_icons) are unchanged.

WIRING (game build / hub): map bounty id -> `bounty_<id>` icon (bounty.gd board() entries carry `id`). Hub: web/icons/bounty/ is new; icons/ from origin/main:web/icons picks it up once merged. Only tiers present in the catalogue are drawn (tier 3 exists for slay_hundred, clear_thirty only).
