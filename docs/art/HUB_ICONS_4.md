# HUB ICONS 4 - Bounty, Deeds, Scout (Systems 28, 32, 27)
Written 2 Dec 2026 (CT) by the ART firing. WORK_PLAN's ART row said "crafting hub materials", but that is already drawn and shipped
(17 materials, 21 fishing, 57 recipe outputs, crafting_manifest.json; see SMITHY_LADDER_ICONS.md). Inn room t1-t4 and bank are also done.
The real gap: hub_bounty_text, hub_achievements_text and hub_scout_text have words and no picture. 8 new 128px icons.

generator: blender -b -noaudio -P tools/art/hubicons4.py -- <repo> icons|views [keys]

| key | name | rarity rim | opaque | subject fraction |
|---|---|---|---|---|
| bounty_open | Bounty (open) | uncommon | 0.223 | 0.098 |
| bounty_claimed | Bounty (claimed) | common | 0.220 | 0.096 |
| bounty_lapsed | Bounty (lapsed) | common | 0.220 | 0.086 |
| deed_earned | Deed earned | rare | 0.195 | 0.114 |
| deed_locked | Deed not yet earned | common | 0.222 | 0.146 |
| scout_ready | Scout ready | common | 0.206 | 0.104 |
| scout_away | Scout out | common | 0.204 | 0.090 |
| scout_back | Scout back | uncommon | 0.184 | 0.099 |

## Wear tracks state (rule 2)
* bounty_open: notice nailed fresh to a good post, a purse hung on a nail, coin at the foot. bounty_claimed: the same notice struck through in red, purse gone, coin paid out.
  bounty_lapsed: grey weathered post, notice faded and curled on one nail, a torn scrap, dead leaves.
* deed_earned: bronze medal on a red ribbon over a plain oak stand. deed_locked: a blank slate with an empty dent and a small iron lock.
* scout_ready: packed satchel, bedroll, staff and lit lantern waiting. scout_away: an empty post with a bare peg and footprints leading off. scout_back: pack slumped, report rolled and tied, mud, staff dropped.

## Checks
* each PNG asserted when rendered AND re-opened from BOTH dirs: 128x128, opaque > 0.04, border alpha < 5/255 (16/16 files).
* span gate and SUBJECT gate (plinth hidden) > 0.05. First pass FAILED scout_away (thin post, subject 0.049); rebuilt as a squat board post, now 0.09.
* LOOKED at the contact sheet and front/side/back. First look caught: both scout packs read as eggs, and the staff stuck out past the plinth. Rebuilt as a squared satchel with flap, buckle and bedroll, staff kept inside the ring.

## Honest limits
Rig-lit 3/4 views, not worn models. Footprints on scout_away are small at 64px. No world meshes: hub/chat icons only.

## Wiring (not art)
* hub: add the 8 keys to PLACE_ICONS (PNGs already in web/icons/places/; republish web/). bounty_open/claimed/lapsed = bounty status; deed_earned/locked = deed state; scout_ready/away/back = scout status.
