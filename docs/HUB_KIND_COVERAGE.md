# HUB_KIND_COVERAGE.md — E4 (SV BACKLOG item 3)

**Cycle:** SV-170 (01:17 CT 11 Dec 2026 — launch-night watchdog + backlog).
**Mr. E note (live, mid-turn):** "I am not live right now. I'm not gonna
be going live until the game is done." — so the launch gate is still
"game done", not "stream up". This audit is one of the last SV items
blocking "done".

**Source of truth:**
- CHECK constraint: `public.hub_actions.hub_actions_kind_check`
  (queried via Supabase MCP SV-170; 56 kinds; **FROZEN**).
- Engine dispatch: `scripts/hub_actions.gd` on `laptop` branch
  (`const KINDS` at L37-39; `translate()` match block at L168-319).
- Hub offer surface: `const ACTIONS` in `app.js` on `main` branch
  (the "order desk" form that viewers use to file a request). Pub 141
  cbf5ef51f, `app.js?v=76` LIVE.

---

## 1. Three sources, three sizes

| source | symbol | count | meaning |
|---|---|---|---|
| Supabase CHECK | `hub_actions_kind_check` | **56** | what the schema will accept into the queue |
| Engine | `const KINDS` in `hub_actions.gd` | **50** | what `decide()` will route to `translate()` |
| Hub UI | `const ACTIONS` in `app.js` | **20** | what the order desk lets a viewer file |

The three are nested: `HUB ACTIONS` ⊂ `ENGINE KINDS` ⊂ `CHECK`. Every
hub-filable kind is handled by the engine. Every engine-handled kind
is allowed by the schema. The schema is wider than the engine, and
the engine is wider than the hub.

```
CHECK (56) ──┬── ENGINE KINDS (50) ──┬── HUB ACTIONS (20) ← viewer can click
             │                       │
             │                       └── 30 chat-only kinds ← viewer must type !verb
             │
             └── 6 ghost kinds ← queue-able but refused ("The town does not know that request.")
```

## 2. Hub ACTIONS — the 20 kinds a viewer can click to file

Pulled from `const ACTIONS = [ ... ]` in `app.js`, `label` is the fallback
text (lore_frozen `hub_action_text.kinds.<k>.label` overrides at runtime).

| group | kind | label | args |
|---|---|---|---|
| Gear | `wear` | Wear / swap an item | item |
| Gear | `dye` | Dye an item | item, colour |
| Shop | `buy` | Buy at a counter | counter, item (depends) |
| Hero | `enlist` | Enlist (raise a hero) | calling, people |
| Hero | `respec` | Respec (change calling) | calling |
| Hero | `reroll` | Reroll | — |
| Hero | `specialize` | Specialize (once, for good) | path |
| Party | `party_invite` | Invite to your party | who |
| Party | `party_join` | Join a party | who |
| Party | `party_leave` | Leave your party | — |
| Quests | `quest_accept` | Accept a quest from the board | quest |
| Bank | `bank_deposit` | Deposit gold | amount |
| Bank | `bank_withdraw` | Withdraw gold | amount |
| Inn | `room_rent` | Rent a room | tier |
| Inn | `room_store` | Store an item | item, amount |
| Inn | `room_take` | Take from chest | item, amount |
| Inn | `room_upgrade` | Upgrade your room | — |
| Jobs | `errand_accept` | Take a town job | errand |
| Rally | `rally_join` | Join the rally | — |
| Rally | `rally_leave` | Leave the rally | — |

By group: Hero 4 · Inn 4 · Party 3 · Gear 2 · Bank 2 · Rally 2 · Shop 1 · Quests 1 · Jobs 1 = **20 ACTIONS**.

**Note on `sell`:** The hub deliberately omits `sell` from ACTIONS. The
engine still refuses it in words ("Selling from the inn is not open yet
— the counter buys on stream.", `hub_actions.gd:186`). The schema allows
it. Restore to ACTIONS when the inn opens a buyback counter.

## 3. The 30 chat-only engine kinds

The engine handles these, but the hub does not file them via the ACTIONS
form. A viewer invokes them by typing the chat verb in Twitch chat
(engine processes via `chat_line`), or by TL's debug verbs
(`!testaction <kind>`, `!testrally`, `!testbot`, commit 22469335e).

They fall into clusters that map 1:1 to hub tabs marked "no hub_actions
kind added (per hub directive)" — those tabs render read-only until a
future hub UI pass. Ship-blocking? **No** — the 684-action playtest
exercised 28 KINDs with 0 errors via chat, so the chat path is proven.

| cluster | kinds | hub tab | status |
|---|---|---|---|
| Hero mgmt | `hero`, `sell` | My Room / various | chat-only (`!hero`, `!sell`) |
| Dailies | `checkin` | Daily | chat-only (`!checkin`) |
| Bounties | `bounty`, `bounty_check`, `bounty_claim`, `bounty_abandon` | Bounties | chat-only (`!bounty …`) |
| Notices | `notify_read` | Notices | chat-only (`!notify read`) |
| Training | `train`, `train_leave`, `train_lesson`, `train_graduate`, `train_skip` | Training | chat-only (`!train …`) |
| Bets | `bet_place`, `bet_check` | Bets | chat-only (`!bet …`) |
| Retreat | `retreat`, `retreat_cancel`, `retreat_status` | Retreat | chat-only (`!retreat …`) |
| Shop (viewer) | `shop_open`, `shop_close`, `shop_stock`, `shop_unstock`, `shop_browse`, `shop_buy` | Viewer Shops | chat-only (`!shop …`) |
| Shadow | `shadow_duel`, `shadow_confiscate`, `shadow_job`, `shadow_status` | Hall Business | chat-only (`!shadow …`) |
| Craft | `craft` | Smithy | chat-only (`!craft`) |
| Scout | `scout` | Scout | chat-only (`!scout`) |

That's 30 engine-handled, hub-view-only kinds.

**Implication:** every hub tab in this list PAINTS correctly (walkthrough
SV-164 cont. proved 0 JS errors on 48 tabs) but does not expose a submit
button. Viewers reach these via chat; TL's C2 debug verbs reach them
owner-only for E2E testing.

## 4. The 6 ghost kinds (CHECK allows, engine refuses)

```
achievement_claim    bounty_accept    bounty_complete
daily_claim          errand_complete  scout_check
```

Each one, if inserted into `public.hub_actions`, passes the schema
CHECK, is picked up by `hub_actions.gd:decide()`, and is immediately
refused at L329 (`if not kind in KINDS: return _v("refused", "The town
does not know that request.")`). The row is marked `status='refused'`
and never affects state.

**Why they exist:** historical. Earlier plans anticipated explicit
"claim" / "complete" / "check" verbs. The engine consolidated:

- `errand_complete` is implicit (the engine completes when conditions
  are met — the viewer accepts via `errand_accept`, finishes by
  playing).
- `daily_claim` / `achievement_claim` are claimed by `checkin` / deeds
  are claimed by the engine when earned.
- `bounty_accept` collapsed into `bounty` (one accept verb).
- `bounty_complete` is implicit on completion.
- `scout_check` collapsed into `scout` (one verb; subcommand via args).

**Launch posture:** leave CHECK as-is (it is FROZEN per standing rule).
The engine's refuse message is correct and audible. Post-launch, either
(a) widen the engine to accept each ghost and route to the current verb,
or (b) migrate the CHECK to remove them. Not blocking.

## 5. paintXxx renderers — 34 functions dispatched by `paint()`

Enumerated from `app.js` via `function paint[A-Z]…(`. The hub's main
`paint()` function (near bottom) is a flat call chain that invokes each
paintXxx in order, each wrapped in a defensive `try/catch` so one
failure doesn't abort later paintXxxs (this is the lesson SV-160 taught
after `paintDiceTable`'s ReferenceError aborted paint() mid-dispatch).

```
paintProfile       paintBody          paintBank
paintDaily         paintScout         paintCraft
paintRally         paintNotices       paintTrain
paintBets          paintRetreat       paintErrand
paintDeeds         paintBounty        paintMorality
paintDropbag       paintEvents        paintDiceTable
paintGuild         paintPrestige      paintShadow
paintShadowExtras  paintEncyclopedia  paintViewershop
paintStarter       paintReputation    paintGoldSinks
paintFishing       paintSpecialize    paintChronicle
paintHist          paintDeedList      paintAway
paintWelcome       paintHist (overlay helpers)
```

(Count = 34 definitions; some are called from other paintXxxs or from
event handlers, not just from the top-level `paint()`.)

Tabs vs. renderers: the walkthrough found **48 unique `data-tab`
entries** (SV-164 cont.) because overlay help panes and nested sub-tabs
are counted; `paint()` dispatches 34 top-level renderers. Overlay/nested
tabs re-use the parent's renderer.

**Every tab paints.** Zero blanks, zero JS errors, min body 289,898 B,
max 452,186 B. See `docs/HUB_WALKTHROUGH_VERDICT.md`.

## 6. Full per-kind matrix (56 rows)

Legend: **H**=in Hub ACTIONS, **E**=in Engine KINDS, **C**=in CHECK.
Every row is in C (CHECK). `scope` is the route a viewer uses today.

| # | kind | H | E | scope | notes |
|---|---|---|---|---|---|
| 1 | `achievement_claim` | · | · | — | ghost (claim is implicit) |
| 2 | `bank_deposit` | ✓ | ✓ | HUB + chat `!bank deposit N` | bank bypass (`decide()`) |
| 3 | `bank_withdraw` | ✓ | ✓ | HUB + chat `!bank withdraw N` | bank bypass |
| 4 | `bet_check` | · | ✓ | chat `!bet check` | — |
| 5 | `bet_place` | · | ✓ | chat `!bet …` | — |
| 6 | `bounty` | · | ✓ | chat `!bounty <id>` | accept |
| 7 | `bounty_abandon` | · | ✓ | chat `!bounty abandon` | — |
| 8 | `bounty_accept` | · | · | — | ghost (collapsed into `bounty`) |
| 9 | `bounty_check` | · | ✓ | chat `!bounty check` | — |
| 10 | `bounty_claim` | · | ✓ | chat `!bounty claim` | — |
| 11 | `bounty_complete` | · | · | — | ghost (implicit) |
| 12 | `buy` | ✓ | ✓ | HUB + chat `!<counter> <item>` | counter: forge/armoury/brew/repair/oil |
| 13 | `checkin` | · | ✓ | chat `!checkin` | daily bypass |
| 14 | `craft` | · | ✓ | chat `!craft <counter>` | — |
| 15 | `daily_claim` | · | · | — | ghost (claim is implicit) |
| 16 | `dye` | ✓ | ✓ | HUB + chat `!dye <colour>` | — |
| 17 | `enlist` | ✓ | ✓ | HUB + chat `!enlist [calling] [people]` | — |
| 18 | `errand_accept` | ✓ | ✓ | HUB + chat `!errand <id>` | errand bypass |
| 19 | `errand_complete` | · | · | — | ghost (completion is implicit) |
| 20 | `hero` | · | ✓ | chat `!hero` | — |
| 21 | `notify_read` | · | ✓ | chat `!notify read` | — |
| 22 | `party_invite` | ✓ | ✓ | HUB + chat `!party invite <who>` | — |
| 23 | `party_join` | ✓ | ✓ | HUB + chat `!party join <who>` | — |
| 24 | `party_leave` | ✓ | ✓ | HUB + chat `!party leave` | — |
| 25 | `quest_accept` | ✓ | ✓ | HUB only (no `!quest`) | quest bypass (`decide()`) |
| 26 | `rally_join` | ✓ | ✓ | HUB + chat `!rally join` | — |
| 27 | `rally_leave` | ✓ | ✓ | HUB + chat `!rally leave` | — |
| 28 | `reroll` | ✓ | ✓ | HUB + chat `!reroll` | — |
| 29 | `respec` | ✓ | ✓ | HUB + chat `!respec [calling]` | — |
| 30 | `retreat` | · | ✓ | chat `!retreat` | — |
| 31 | `retreat_cancel` | · | ✓ | chat `!retreat cancel` | — |
| 32 | `retreat_status` | · | ✓ | chat `!retreat status` | — |
| 33 | `room_rent` | ✓ | ✓ | HUB + chat `!room rent <tier>` | inn bypass |
| 34 | `room_store` | ✓ | ✓ | HUB + chat `!room store <item> N` | inn bypass |
| 35 | `room_take` | ✓ | ✓ | HUB + chat `!room take <item> N` | inn bypass |
| 36 | `room_upgrade` | ✓ | ✓ | HUB + chat `!room upgrade` | inn bypass |
| 37 | `scout` | · | ✓ | chat `!scout [report]` | — |
| 38 | `scout_check` | · | · | — | ghost (collapsed into `scout` with `action=report`) |
| 39 | `sell` | · | ✓ | chat `!sell` (refused in words) | engine refuses with text |
| 40 | `shadow_confiscate` | · | ✓ | chat `!shadow confiscate <who>` | — |
| 41 | `shadow_duel` | · | ✓ | chat `!shadow duel <who>` | — |
| 42 | `shadow_job` | · | ✓ | chat `!shadow job` | — |
| 43 | `shadow_status` | · | ✓ | chat `!shadow status` | — |
| 44 | `shop_browse` | · | ✓ | chat `!shop browse` | — |
| 45 | `shop_buy` | · | ✓ | chat `!shop buy <seller> <slot> <qty>` | — |
| 46 | `shop_close` | · | ✓ | chat `!shop close` | — |
| 47 | `shop_open` | · | ✓ | chat `!shop open` | — |
| 48 | `shop_stock` | · | ✓ | chat `!shop stock <item> <qty> <price>` | — |
| 49 | `shop_unstock` | · | ✓ | chat `!shop unstock <slot>` | — |
| 50 | `specialize` | ✓ | ✓ | HUB + chat `!specialize <path>` | — |
| 51 | `train` | · | ✓ | chat `!train` | — |
| 52 | `train_graduate` | · | ✓ | chat `!train graduate` | — |
| 53 | `train_leave` | · | ✓ | chat `!train leave` | — |
| 54 | `train_lesson` | · | ✓ | chat `!train lesson <name>` | — |
| 55 | `train_skip` | · | ✓ | chat `!train skip` | — |
| 56 | `wear` | ✓ | ✓ | HUB + chat `!wear <item>` | — |

Totals: 20 HUB, 50 ENGINE, 56 CHECK. 6 ghosts (`·` in both H and E).

## 7. Implications for C1 E2E spec (SV BACKLOG item 4, next cycle)

The forthcoming `docs/HUB_E2E_SPEC.md` should instruct TL's harness to:

1. **Loop the 50 engine KINDS** (not all 56). Inject each as a synthetic
   `hub_actions` row via Supabase insert with representative args.
2. **Assert the 6 ghost kinds are refused** by inserting each and
   expecting `status='refused'` + result text "The town does not know
   that request." (one row each).
3. **Assert bypass kinds route correctly** — the 7 bypass kinds
   (`quest_accept`, `bank_deposit`, `bank_withdraw`, `room_rent`,
   `room_store`, `room_take`, `room_upgrade`, `checkin`, `errand_accept`)
   do NOT round-trip through `town.chat_line` — they're resolved
   directly by the Bank / Inn / Daily / Errand / Quest nodes and
   returned as `result`. The harness should assert `status='done'` +
   non-empty `result`, not scan `chat_line`.
4. **Assert the 20 HUB-ACTION kinds** can actually be filed by the hub's
   order desk form (not just by direct Supabase insert). This is the
   upstream half TL's harness cannot do from Godot — defer to a
   browser-side E2E (SV-164 cont. did this for OAuth; pipe is already
   proven for `enlist` in the 684-action playtest).
5. **Skip `enlist` ordering trap**: `decide()` at L335 refuses any kind
   except `enlist` if `get_hero(uid).is_empty()`. The harness must
   `enlist` first for a fresh `twitch_id`, then exercise the other 49.

## 8. Summary for STREAM_READY.md

- [x] 20 hub-filable kinds all route to engine `translate()` arms.
- [x] 50 engine `KINDS` all have `translate()` arms (verified SV-170
      against hub_actions.gd L169-319).
- [x] 6 ghost kinds (CHECK-only) refuse cleanly via L329.
- [x] 34 paintXxx renderers all dispatch under the `paint()` try/catch
      ring (0 JS errors in 48-tab walkthrough, SV-164 cont.).
- [x] Hub kind coverage documented. **E4 complete.**

## 9. Files touched

- Read: `scripts/hub_actions.gd` (laptop branch worktree), `app.js`
  (bellmire-sup / main branch).
- Supabase: `pg_get_constraintdef` on `hub_actions_kind_check`.
- Wrote: `docs/HUB_KIND_COVERAGE.md` (this file), `WORK_PLAN.md`
  (FOR THE SUPERVISOR + FOR THE TEAM LEAD), `STREAM_READY.md`
  (§ 3 / § 8 touches).

---

**Filed by:** SV-170 (scheduled, 01:17 CT 11 Dec 2026).
**Next SV cycle:** write `docs/HUB_E2E_SPEC.md` (item 4) grounded in
these findings so TL can implement `scripts/qa/hub_e2e.gd`.
