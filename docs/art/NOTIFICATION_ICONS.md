# NOTIFICATION ICONS (System 36) - Icons-15

Generator: tools/art/hubicons15.py. Run: blender -b -noaudio -P tools/art/hubicons15.py -- <repo> icons|views [keys]

15 icons, 128px (256px masters in renders/art/hub15_icons/), one per notifications.gd TYPES entry. Key = `notify_<type>`.
Outputs: assets/icons/notify/<key>.png and web/icons/notify/<key>.png (hub copy).

| key | notice | rim | opaque | subject frac |
|---|---|---|---|---|
| notify_general | Notice: General | common | 0.219 | 0.108 |
| notify_gold_earned | Notice: Gold Earned | common | 0.176 | 0.072 |
| notify_errand_done | Notice: Errand Done | common | 0.228 | 0.114 |
| notify_party_change | Notice: Party Change | common | 0.216 | 0.105 |
| notify_craft_done | Notice: Craft Done | common | 0.164 | 0.082 |
| notify_item_found | Notice: Item Found | uncommon | 0.192 | 0.107 |
| notify_scout_done | Notice: Scout Back | uncommon | 0.190 | 0.094 |
| notify_quest_done | Notice: Quest Done | uncommon | 0.164 | 0.072 |
| notify_bounty_done | Notice: Bounty Paid | uncommon | 0.219 | 0.116 |
| notify_bounty_failed | Notice: Bounty Lapsed | uncommon | 0.220 | 0.102 |
| notify_raid_survived | Notice: Raid Survived | uncommon | 0.187 | 0.072 |
| notify_level_up | Notice: Level Up | rare | 0.169 | 0.104 |
| notify_achievement | Notice: Deed Earned | rare | 0.223 | 0.106 |
| notify_season_reward | Notice: Season Reward | rare | 0.212 | 0.101 |
| notify_death | Notice: Fallen | rare | 0.205 | 0.121 |

Wear rule: wear tracks how much the event MATTERS. Tier 1 / common rim (general, gold_earned, errand_done, party_change, craft_done): worn wood, straw, bronze. Tier 2 / uncommon rim (item_found, scout_done, quest_done, bounty_done, bounty_failed, raid_survived): iron, brass, red wax, oak. Tier 3 / rare rim (level_up, achievement, season_reward, death): gilt metal or cut stone. Plainness: no figures, only the thing the notice is about (a letter, a purse, a signpost, a tombstone).

Proof: every icon passed opaque > 4%, empty border, span > 0.6, subject-without-plinth > 5% (gates assert and fail loudly). First run FAILED the gate on item_found (subject 0.050); fixed by scaling the chest 1.45x, craft_done 1.3x, quest_done 1.15x. Contact sheet and front/side/back views looked at for the four smallest-subject icons (craft_done, quest_done, gold_earned, raid_survived).
Known soft spots: gold_earned purse reads a little like a pot from the side; quest_done flag is thin edge-on (side view); craft_done is still the smallest subject (anvil is low).

WIRING (game build / hub): map notification `type` -> `notify_<type>` (notifications.gd TYPES; unknown types fall to `general`). Hub: web/icons/notify/ is new. Icons for unread vs read are NOT separate - hub can dim read items in CSS.
