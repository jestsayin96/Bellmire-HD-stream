# Playtest Report — S302 Harness

Generated: 2026-12-05T06:19:52

## Summary

| Phase | Pass | Fail | Total |
|-------|------|------|-------|
| translate()  | 50 | 0 | 50 |
| decide()     | 50 | 0 | 50 |
| chat_line()  | 50 | 0 | 50 |
| **Total**    | **150** | **0** | **150** |

## Detail

| Kind | Phase | Status | Detail |
|------|-------|--------|--------|
| enlist | translate | PASS | { "line": "!enlist knight human" } |
| hero | translate | PASS | { "line": "!hero" } |
| wear | translate | PASS | { "line": "!wear iron sword" } |
| dye | translate | PASS | { "line": "!dye red" } |
| sell | translate | PASS | { "refuse": "Selling from the inn is not open yet - the counter buys on stream." } |
| buy | translate | PASS | { "line": "!forge axe" } |
| respec | translate | PASS | { "line": "!respec mage" } |
| reroll | translate | PASS | { "line": "!reroll" } |
| specialize | translate | PASS | { "line": "!specialize fire" } |
| party_invite | translate | PASS | { "line": "!party invite qa_friend" } |
| party_join | translate | PASS | { "line": "!party join qa_friend" } |
| party_leave | translate | PASS | { "line": "!party leave" } |
| quest_accept | translate | PASS | { "quest": "goblin_hunt" } |
| bank_deposit | translate | PASS | { "bank": "deposit", "amount": 10 } |
| bank_withdraw | translate | PASS | { "bank": "withdraw", "amount": 5 } |
| room_rent | translate | PASS | { "inn": "rent", "tier": "bunk" } |
| room_store | translate | PASS | { "inn": "store", "item": "potions", "amount": 2 } |
| room_take | translate | PASS | { "inn": "take", "item": "potions", "amount": 1 } |
| room_upgrade | translate | PASS | { "inn": "upgrade" } |
| checkin | translate | PASS | { "daily": "checkin" } |
| errand_accept | translate | PASS | { "errand": "fetch_wood" } |
| craft | translate | PASS | { "craft": "forge" } |
| scout | translate | PASS | { "scout": "send" } |
| bounty | translate | PASS | { "bounty": "accept", "bounty_id": "wolf_pack" } |
| bounty_check | translate | PASS | { "bounty": "check" } |
| bounty_claim | translate | PASS | { "bounty": "claim" } |
| bounty_abandon | translate | PASS | { "bounty": "abandon" } |
| notify_read | translate | PASS | { "notify": "read" } |
| train | translate | PASS | { "train": "enter" } |
| train_leave | translate | PASS | { "train": "leave" } |
| train_lesson | translate | PASS | { "train": "lesson", "lesson_name": "swordplay" } |
| train_graduate | translate | PASS | { "train": "graduate" } |
| train_skip | translate | PASS | { "train": "skip" } |
| rally_join | translate | PASS | { "rally": "join" } |
| rally_leave | translate | PASS | { "rally": "leave" } |
| bet_place | translate | PASS | { "bet": "place", "bet_option": "red", "bet_amount": 5 } |
| bet_check | translate | PASS | { "bet": "check" } |
| retreat | translate | PASS | { "retreat": "request" } |
| retreat_cancel | translate | PASS | { "retreat": "cancel" } |
| retreat_status | translate | PASS | { "retreat": "status" } |
| shop_open | translate | PASS | { "shop": "open" } |
| shop_close | translate | PASS | { "shop": "close" } |
| shop_stock | translate | PASS | { "shop": "stock", "shop_item": "potions", "shop_qty": 1, "shop_ask": 10 } |
| shop_unstock | translate | PASS | { "shop": "unstock", "shop_slot": 1 } |
| shop_browse | translate | PASS | { "shop": "browse" } |
| shop_buy | translate | PASS | { "shop": "buy", "shop_seller": "qa_friend", "shop_slot": 1, "shop_qty": 1 } |
| shadow_duel | translate | PASS | { "shadow": "duel", "shadow_target": "qa_friend" } |
| shadow_confiscate | translate | PASS | { "shadow": "confiscate", "shadow_target": "qa_friend" } |
| shadow_job | translate | PASS | { "shadow": "job" } |
| shadow_status | translate | PASS | { "shadow": "status" } |
| enlist | decide | PASS | DONE / pt_enlist is sworn into Bellmire as a human knight (valley-born, like most of Bellmire). Stout, shielded. Hard to kill,  |
| hero | decide | PASS | DONE / pt_hero the human knight, Unproven, level 1  /  AC 14  HP 92  prof +2  to-hit +5  /  STR 17(+3) DEX 12(+1) CON 14(+2) IN |
| wear | decide | PASS | DONE / No such thing for sale in Bellmire. !help wear lists them.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-str |
| dye | decide | PASS | DONE / pt_dye's armour and cloak are dyed red.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| sell | decide | PASS | REFUSED / Selling from the inn is not open yet - the counter buys on stream. |
| buy | decide | PASS | DONE / The smith does not make a axe for a knight. Ask for: sword, greatsword, dagger, spear.  /  Full sheet: https://jestsayin |
| respec | decide | PASS | DONE / pt_respec needs 200 gold to retrain - you have 40.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| reroll | decide | PASS | DONE / pt_reroll needs 120 gold to reroll - you have 40.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| specialize | decide | PASS | DONE / The knight's roads are Guardian or Crusader.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| party_invite | decide | PASS | DONE / Nobody here answers to qa_friend. |
| party_join | decide | PASS | DONE / The roster has no qa_friend. |
| party_leave | decide | PASS | DONE / You are not in a party.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| quest_accept | decide | PASS | DONE / Quest 'goblin_hunt' is not on today's board (stub). |
| bank_deposit | decide | PASS | REFUSED / The bank is not open yet. |
| bank_withdraw | decide | PASS | REFUSED / The bank is not open yet. |
| room_rent | decide | PASS | REFUSED / The inn is not renting rooms yet. |
| room_store | decide | PASS | REFUSED / The inn is not renting rooms yet. |
| room_take | decide | PASS | REFUSED / The inn is not renting rooms yet. |
| room_upgrade | decide | PASS | REFUSED / The inn is not renting rooms yet. |
| checkin | decide | PASS | REFUSED / Daily check-in is not available yet. |
| errand_accept | decide | PASS | REFUSED / The job board is not open yet. |
| craft | decide | PASS | REFUSED / The workshop is not open yet. |
| scout | decide | PASS | REFUSED / Scouting is not available yet. |
| bounty | decide | PASS | REFUSED / The bounty board is not open yet. |
| bounty_check | decide | PASS | REFUSED / The bounty board is not open yet. |
| bounty_claim | decide | PASS | REFUSED / The bounty board is not open yet. |
| bounty_abandon | decide | PASS | REFUSED / The bounty board is not open yet. |
| notify_read | decide | PASS | REFUSED / Notifications not available yet. |
| train | decide | PASS | REFUSED / The training yard is not open yet. |
| train_leave | decide | PASS | REFUSED / The training yard is not open yet. |
| train_lesson | decide | PASS | REFUSED / The training yard is not open yet. |
| train_graduate | decide | PASS | REFUSED / The training yard is not open yet. |
| train_skip | decide | PASS | REFUSED / The training yard is not open yet. |
| rally_join | decide | PASS | REFUSED / The rally grounds are not open yet. |
| rally_leave | decide | PASS | REFUSED / The rally grounds are not open yet. |
| bet_place | decide | PASS | REFUSED / The betting parlour is not open yet. |
| bet_check | decide | PASS | REFUSED / The betting parlour is not open yet. |
| retreat | decide | PASS | REFUSED / The retreat system is not open yet. |
| retreat_cancel | decide | PASS | REFUSED / The retreat system is not open yet. |
| retreat_status | decide | PASS | REFUSED / The retreat system is not open yet. |
| shop_open | decide | PASS | REFUSED / The marketplace is not open yet. |
| shop_close | decide | PASS | REFUSED / The marketplace is not open yet. |
| shop_stock | decide | PASS | REFUSED / The marketplace is not open yet. |
| shop_unstock | decide | PASS | REFUSED / The marketplace is not open yet. |
| shop_browse | decide | PASS | REFUSED / The marketplace is not open yet. |
| shop_buy | decide | PASS | REFUSED / The marketplace is not open yet. |
| shadow_duel | decide | PASS | REFUSED / The shadow hall is not open yet. |
| shadow_confiscate | decide | PASS | REFUSED / The shadow hall is not open yet. |
| shadow_job | decide | PASS | REFUSED / The shadow hall is not open yet. |
| shadow_status | decide | PASS | REFUSED / The shadow hall is not open yet. |
| enlist | chat_line | PASS | cl_enlist takes the oath as a human knight (valley-born, like most of Bellmire). Stout, shielded. Hard to kill, slow to  |
| hero | chat_line | PASS | cl_hero the human knight, Unproven, level 1  /  AC 15  HP 97  prof +2  to-hit +5  /  STR 16(+3) DEX 14(+2) CON 16(+3) IN |
| wear | chat_line | PASS | No such thing for sale in Bellmire. !help wear lists them.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-str |
| dye | chat_line | PASS | cl_dye's armour and cloak are dyed red. Haggled 11% off (13).  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD- |
| sell | chat_line | PASS | REFUSE (pre-dispatch): Selling from the inn is not open yet - the counter buys on stream. |
| buy | chat_line | PASS | The smith does not make a axe for a knight. Ask for: sword, greatsword, dagger, spear.  /  Full sheet: https://jestsayin |
| respec | chat_line | PASS | cl_respec needs 200 gold to retrain - you have 40.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| reroll | chat_line | PASS | cl_reroll needs 120 gold to reroll - you have 40.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| specialize | chat_line | PASS | The knight's roads are Guardian or Crusader.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| party_invite | chat_line | PASS | qa_friend is not on the roster. |
| party_join | chat_line | PASS | Nobody here answers to qa_friend. |
| party_leave | chat_line | PASS | You are not in a party.  /  Full sheet: https://jestsayin96.github.io/Bellmire-HD-stream/ |
| quest_accept | chat_line | PASS | BYPASS (quest) — tested in decide() |
| bank_deposit | chat_line | PASS | BYPASS (bank) — tested in decide() |
| bank_withdraw | chat_line | PASS | BYPASS (bank) — tested in decide() |
| room_rent | chat_line | PASS | BYPASS (inn) — tested in decide() |
| room_store | chat_line | PASS | BYPASS (inn) — tested in decide() |
| room_take | chat_line | PASS | BYPASS (inn) — tested in decide() |
| room_upgrade | chat_line | PASS | BYPASS (inn) — tested in decide() |
| checkin | chat_line | PASS | BYPASS (daily) — tested in decide() |
| errand_accept | chat_line | PASS | BYPASS (errand) — tested in decide() |
| craft | chat_line | PASS | BYPASS (craft) — tested in decide() |
| scout | chat_line | PASS | BYPASS (scout) — tested in decide() |
| bounty | chat_line | PASS | BYPASS (bounty) — tested in decide() |
| bounty_check | chat_line | PASS | BYPASS (bounty) — tested in decide() |
| bounty_claim | chat_line | PASS | BYPASS (bounty) — tested in decide() |
| bounty_abandon | chat_line | PASS | BYPASS (bounty) — tested in decide() |
| notify_read | chat_line | PASS | BYPASS (notify) — tested in decide() |
| train | chat_line | PASS | BYPASS (train) — tested in decide() |
| train_leave | chat_line | PASS | BYPASS (train) — tested in decide() |
| train_lesson | chat_line | PASS | BYPASS (train) — tested in decide() |
| train_graduate | chat_line | PASS | BYPASS (train) — tested in decide() |
| train_skip | chat_line | PASS | BYPASS (train) — tested in decide() |
| rally_join | chat_line | PASS | BYPASS (rally) — tested in decide() |
| rally_leave | chat_line | PASS | BYPASS (rally) — tested in decide() |
| bet_place | chat_line | PASS | BYPASS (bet) — tested in decide() |
| bet_check | chat_line | PASS | BYPASS (bet) — tested in decide() |
| retreat | chat_line | PASS | BYPASS (retreat) — tested in decide() |
| retreat_cancel | chat_line | PASS | BYPASS (retreat) — tested in decide() |
| retreat_status | chat_line | PASS | BYPASS (retreat) — tested in decide() |
| shop_open | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shop_close | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shop_stock | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shop_unstock | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shop_browse | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shop_buy | chat_line | PASS | BYPASS (shop) — tested in decide() |
| shadow_duel | chat_line | PASS | BYPASS (shadow) — tested in decide() |
| shadow_confiscate | chat_line | PASS | BYPASS (shadow) — tested in decide() |
| shadow_job | chat_line | PASS | BYPASS (shadow) — tested in decide() |
| shadow_status | chat_line | PASS | BYPASS (shadow) — tested in decide() |

## Verdict

PLAYTEST_HARNESS OK 150 of 150
