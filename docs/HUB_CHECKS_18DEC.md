# Hub checks, 18 Dec (live page, owner signed in, game NOT running)

Nothing was executed by the game. Requests stay `queued` until a game reads them;
rows older than 10 minutes are marked `expired` by the game before it reads new ones.

## Fixed during the check
* The live table's `kind` list was missing `pet_pick, pet_name, order_join, order_job,
  order_leave`, so those hub buttons failed for every viewer. Added (migration
  `hub_actions_add_familiar_and_order_kinds`).

## Real requests sent (rows 91-112, all the owner's)
bounty_check, bounty x2 (duplicate accepted by the hub; the game is what refuses it),
bounty_abandon, pet_pick, pet_name, sell x2, buy, respec, bank_deposit, guild_found,
guild_join, order_join, order_job, order_leave, room_rent, checkin, dice_throw,
shop_stock (Exchange listing). All rows had the right kind, arguments and Twitch ID.
Queue at 20: the hub refuses the next one with "You have 20 requests waiting for the
town. Let some finish first." (checked, correct).

## Captured without sending
The other actions were driven on the live page with the POST replaced by a stand-in,
so no rows were written. Every action except Specialize produced a request.
Game-side parsing of these payloads: checked after the soak (see OVERNIGHT report).

## Looks wrong
1. Hub says paths open at level 10 (`SPEC_AT` in app.js); the game uses 5. Specialize
   could not be sent for a level-4 hero, and its status line keeps the old "Sent".
2. Exchange "Put it on the counter" gives no confirmation on that panel (the message
   is written to My Room's status line).
3. Take a bounty / town job / quest / craft / lesson are free-text boxes that need
   internal ids (e.g. `errand_five`). A viewer cannot know them.
4. "Sign in with Twitch" button still shows while signed in.
5. An old Recent-requests entry shows a literal "{name}" placeholder.
6. The town's snapshot was 25 h old, so panels show stale state (expected: game off).

Screenshots: renders/audit/fix22_hub_*.jpg (not committed).
