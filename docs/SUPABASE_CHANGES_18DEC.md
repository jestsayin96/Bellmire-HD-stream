# Changes to the live Supabase database (project paaukwaffaamazgrndbv)

Source: my session logs on this PC (every SQL or migration call that writes) and a read-only check of the table.
The logs hold one write through the database tool. Older migrations (Nov to 15 Dec) do not appear in them.

## 1. Schema: migration `20261218063046 hub_actions_add_familiar_and_order_kinds`
Table `public.hub_actions`, constraint `hub_actions_kind_check`: added `pet_pick, pet_name, order_join, order_job,
order_leave`. You approved it. Without it those hub buttons fail for every viewer.

**Can it be undone: yes.** Five of my test rows use the new kinds (ids 97, 98, 105, 106, 110), so they go first.
If a viewer has used one of those buttons since, the last statement fails and nothing changes (it is one transaction).

```sql
begin;
delete from public.hub_actions where id in (97,98,105,106,110) and viewer_login = 'jestsayin96';
alter table public.hub_actions drop constraint hub_actions_kind_check;
alter table public.hub_actions add constraint hub_actions_kind_check check (kind = any (array[
    'wear','dye','sell','buy','respec','reroll','specialize','party_invite','party_join','party_leave','enlist','hero',
    'quest_accept','bank_deposit','bank_withdraw','room_rent','room_store','room_take','room_upgrade','checkin',
    'errand_accept','errand_complete','daily_claim','achievement_claim','bounty_accept','bounty_complete','bounty',
    'bounty_check','bounty_claim','bounty_abandon','scout','scout_check','craft','notify_read','train','train_leave',
    'train_lesson','train_graduate','train_skip','rally_join','rally_leave','bet_place','bet_check','retreat',
    'retreat_cancel','retreat_status','shop_open','shop_close','shop_stock','shop_unstock','shop_browse','shop_buy',
    'shadow_duel','shadow_confiscate','shadow_job','shadow_status','dice_throw','bail','guild_found','guild_join',
    'guild_leave','guild_deposit','guild_withdraw','starter_claim','shadow_join','shadow_leave']::text[]));
commit;
```
The list above is the one in migration `20261215023527`, read back from the database.

## 2. Data: 20 test request rows (ids 91 to 112), all under your own login
Sent through the hub page, signed in as you, not through the database tool. All still `queued`; the game marks
anything older than 10 minutes `expired` before it reads new requests, so none of them will run.

**Can they be removed: yes. Can the removal be undone: no.**

```sql
delete from public.hub_actions where id between 91 and 112 and viewer_login = 'jestsayin96' and status = 'queued';
```

I have run neither block.
