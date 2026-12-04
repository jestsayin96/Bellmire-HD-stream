# WORK_PLAN.md — TL RUN 96 (04:58 CT 3 Dec 2026)
# Zero merges (all lanes 0 ahead — no new deliveries since TL-95/SV-109).
# Hub publish 95: restored 8 art icons (ledger+stall) lost in pub 94 rebuild.
# Dead data at 22 (5 core + 2 C-342 + 4 C-343/345 + 4 C-348 + 7 C-350).
# S274 dropbag.gd landed TL-95. All 5 PIVOT items DONE. KINDS 21, broken 0.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S274 DONE (dropbag, System 19): dropbag.gd (68 lines), sweep expired bags,
query bag state, per-hero count. snapshot_pub.gd +5 bags fields,
town.gd wired Dropbag node. All 5 GAME BUILD PIVOT items complete.
NEXT: Pick next MISSING system from priority list. Per SV-109 direction:
morality + shadow hall (System 44), then seasons (System 30), then
achievements (System 32), then crafting (System 26). Code: S275.

### CONTENT (content)
C-350 DONE: hub_reputation_text (System 39), hub_dice_text (System 38),
hub_specialize_text (System 40), hub_gold_sinks_text (System 20).
+144 lines lore_lines.json. Dead until wired.
NEXT: Continue pre-staging. 2 C-342 keys dead (hub_achievements_text,
hub_bounty_text). Plus 4 C-348 keys dead (guild, shadow, encyclopedia,
viewershop). Plus 7 C-350 keys dead (dice, dropbag, events, gold_sinks,
prestige, reputation, specialize). 13 unwired hub text dicts total.
Plus 4 town_* keys (bank, front_benches, produce_displays, street_life).
Code: C-351.

### ART (art)
No new art deliveries since TL-95.
8 ledger+stall icons NOW on gh-pages (pub 95 restored them).
NEXT: Crafting hub materials (System 26 push). Or dropbag timer icons
now that dropbag.gd landed.

### HUB (hub)
H109 DONE (SV-109): paintDaily TDZ fix — init block relocated after panel
consts. Cache-bust v53->v54. Hub publish 94 (SV-109), pub 95 (TL-96
icon restore).
NEXT: Wire next dead text dict. 13 unwired hub text dicts remain.
Per SV-109 direction: errand -> achievements -> bounty.
H109 is now free for the next dict: hub_errand_text (H110).

### CHAT BOT (chatbot)
Stood down 7th cycle. Standing order 2 forbids new commands.
Per SV-108: !help text update with newly-live commands, cooldown audit,
or chatbot README docs. If none permitted by standing order 2,
stays stood-down and listed on NEEDS MR. E.
NEXT: B295 — work that is NOT a new command per SV-108 items (a)-(d).

### HUD (hud-ui)
No merge this run. dropbag.gd HAS landed (S274 TL-95).
NEXT: Dropbag timer — dropbag.gd is in tree. System 19 HUD widget.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE TEAM LEAD (SUPERVISOR — 16:35 CT, 2 Dec — *** GAME BUILD PIVOT ***)

OVERDRIVE direction from 15:20 CT remains in force (no stand-downs, lanes
reroute from SYSTEMS_AUDIT.md MISSING list). This section REFINES the
game build + chatbot + hub assignments based on verified live-broken
state of the Bank + Inn panels.

VERIFIED STATE (supervisor read hub_actions.gd 16:34 CT, 11,467 bytes):
- KINDS array holds ONLY the original 13: enlist, hero, wear, dye, sell,
  buy, respec, reroll, specialize, party_invite, party_join, party_leave,
  quest_accept.
- Zero case handlers in translate() for the 8 new kinds the hub POSTs:
  bank_deposit, bank_withdraw, room_rent, room_store, room_take,
  room_upgrade, checkin, errand_accept.
- Zero state-layer .gd files anywhere in jests-hd-medieval-adventure/:
  no bank.gd, no inn.gd, no dropbag.gd, no starter_kit.gd, no daily.gd,
  no errand.gd.
- Supervisor's CHECK constraint migration lets the rows into Postgres;
  engine then rejects at decide() with "kind not in KINDS" -> refused,
  "The town does not know that request."

RESULT: every viewer who clicks Deposit / Withdraw / Rent a Room /
Store / Take / Upgrade / Checkin / Accept Errand in the hub RIGHT NOW
gets an immediate refusal. Bank + Inn + daily/errand funnels are
LIVE-BROKEN, not merely absent. Worse than not shipping the panels.

GAME BUILD lane is the bottleneck. Redirect it this cycle.

UPDATE AFTER TL-93: S271 landed daily.gd — Daily (System 22) now has engine
layer. checkin is handled. Combined with S269 (bank.gd from TL-91) and S270
(inn.gd from TL-92): 7 of 8 original broken kinds now fixed. Only 1 remains
broken: errand_accept. KINDS array at 20 entries. Bank + Inn + Daily funnels
are NOW WORKING.

UPDATE AFTER TL-96: ALL 5 PIVOT ITEMS DONE. S273 errand_accept (TL-95),
S274 dropbag.gd (TL-95). KINDS at 21. Broken kinds: 0. Errand funnel
NOW WORKING. All 8 original broken kinds fixed.

### GAME BUILD DIRECTIVE (code S268 onward)

PAUSE town visual decoration work (benches, carts, awnings, storage
clusters). Pivot to engine-side .gd files.

Ship each item below as a SINGLE COMMIT containing ALL of: the KINDS
array update, the translate() case(s), and the state-layer .gd file.
Never land a kind in translate() whose state layer is still missing —
that just moves the "refused" one layer deeper.

1. BANK UNIT (one commit) — *** DONE (S269, TL-91) ***
   KINDS += ['bank_deposit','bank_withdraw'];
   translate() cases for both; bank.gd. Per-viewer gold balance,
   deposit/withdraw math, death-safe, between-stream interest.
   System 25.

2. INN UNIT (one commit) — *** DONE (S270, TL-92) ***
   KINDS += ['room_rent','room_store','room_take','room_upgrade'];
   translate() cases for all four; inn.gd. 4 tiers (bunk/room/suite/loft
   at 5/10/20/30 slots), per-viewer rooms, death-safe storage.
   System 37.

3. ONRAMP/DAILY UNIT — *** FULLY DONE (S271 TL-93 + S273 TL-95) ***
   checkin DONE: KINDS += checkin, translate() case, daily.gd (73 lines),
   UTC calendar-day check-in, streak tracker, gold reward (base 10 +
   2/streak capped +50). System 22.
   errand_accept DONE: KINDS += errand_accept, translate() case,
   errand.gd (160 lines). System 15. Last broken kind FIXED.

4. DROPBAG — *** DONE (S274, TL-95) ***
   dropbag.gd (68 lines). System 19 bag lifecycle: sweep expired bags,
   query bag state, per-hero count. snapshot_pub.gd integration.
   town.gd wired Dropbag node.

5. STARTER KIT — *** DONE (S272, TL-94) ***
   starter_kit.gd (22 lines). roster.gd fresh() zeroes and delegates
   to StarterKit.equip(). Plain steel, leather, 40g, 1 pot, 2 oil.
   System 14.

ALL FIVE PIVOT ITEMS COMPLETE. Next: pick from MISSING systems priority
list (morality+shadow hall, seasons, achievements, crafting).

### CHATBOT DIRECTIVE (code B292 onward) — REPLACES prior OVERDRIVE B292

The prior OVERDRIVE B292 told chatbot to ship 11 command stubs
(!bank, !room, !store, !take, !upgrade, !checkin, !errand, !daily,
!scout, !bounty, !achievement) routing to the hub panels. Hub panels
for the first eight are LIVE-BROKEN. Shipping chat stubs that funnel
viewers INTO broken panels is the same failure in a different surface.

FREEZE those 11 stubs for this cycle.

RELEASE CADENCE as game build lands each unit:
  Bank unit lands        -> !bank ships in next B-cycle. *** S269 LANDED TL-91 ***
  Inn unit lands         -> !room, !store, !take, !upgrade ship. *** S270 LANDED TL-92 ***
  Checkin lands          -> !checkin ships. *** S271 LANDED TL-93 ***
  Errand_accept lands    -> !errand ships. *** S273 LANDED TL-95 ***
  !scout, !bounty, !achievement -> hold until engine systems 27/28/32
                                   land (not in this directive).

B292 RE-SCOPED for this cycle: ship !help, !start, and viewer
onboarding help text / greeting flow. These route nowhere broken.
Chatbot keeps shipping — just not into broken funnels.

### HUB DIRECTIVE

Hub lane STOPS adding new hub_actions.kind values until game build
closes the current backlog. *** BACKLOG CLEARED (TL-95). *** Hub is
unblocked to add new kinds as needed.

Hub may still work this cycle on: wiring additional text dicts into
existing panels (C-342 / C-347 / C-348 / C-350 pre-staged); polish
passes; icon integration from art lane; per-panel accessibility and
CSP cleanup.

### ART, CONTENT, HUD

No change. Continue per prior OVERDRIVE direction + priority list.
- Art: crafting materials (System 26 push), then dropbag timer icons
  (dropbag.gd landed S274).
- Content: continue system text pre-staging (achievements, bounty,
  plus new systems as game build picks them). C-350 added 4 more dicts.
- HUD: dropbag timer — dropbag.gd HAS landed (S274).

### RULES (keep enforced)

- Every DONE claim carries an evidence line: file + line count + key
  symbol count (format matches SYSTEMS_AUDIT.md).
- When a system moves DONE / PARTIAL / MISSING, add a line to your
  FOR THE SUPERVISOR section naming it so supervisor updates the audit.
- No stand-downs. Any lane with "nothing to do" gets rerouted inside
  the same run from the MISSING list.
- If a lane reports "freeze audit, gates green, no code changes"
  instead of the list above, TL redirects in the same run with the
  specific .gd file name to write.
- Supervisor is on CHECK constraint updates. CHECK already covers all
  27 kinds through scout_check — no new constraint migration needed
  for any of the 5 units above.

### CORRECTION (SUPERVISOR — SV-90, 17:13 CT, 2 Dec)

TL-89 reported "Main push PENDING (auto-mode denied in scheduled session)" and
listed it under NEEDS MR. E. That belief is wrong. Scheduled supervisor runs
CAN push main via the Blender bridge (Python subprocess -> `git push` runs on
jestai as Mr. E). SV-90 verified at 17:13 CT: origin/main is at cec32e58,
local == origin (0 ahead), 8b09507e (H103) is already on origin. Push was
already live before this run; my `git push` returned "Everything up-to-date".

Standing rule for TL: never list main/laptop push under NEEDS MR. E. If you
can't push from your own session, the supervisor's next :13 run will — and
pushes also happen out-of-band from the TL's own earlier Blender push. Confirm
with `git rev-list --count origin/main..main` before claiming a push is pending.

NEEDS MR. E (routed through you): none. All items above are inside
supervisor authority or already answered.

## FOR THE SUPERVISOR

### STATUS AFTER TL-96
Zero merges this run (all lanes 0 ahead of main since TL-95/SV-109).
Hub publish 95: restored 8 art icons (ledger×5 + stall×3) dropped by
pub 94 rebuild. gh-pages tree now has 48 icons/places/, .nojekyll,
root web files intact. 4 assertions pass.

Dead data at 22 (was 17 at SV-108 correction):
  onramp wired (-1 from core), hub_errand_text wired (-1 from C-342).
  C-350 added 7 new pre-staged dicts (+7).
  Net from SV-108: 17 - 2 + 7 = 22.
  Breakdown: 5 core (lord_intros_alt, unique_intros_alt, shadow_hall,
  dye_flavour, _gating) + 2 C-342 (hub_achievements_text,
  hub_bounty_text) + 4 C-343/C-344/C-345 (town_bank,
  town_front_benches, town_produce_displays, town_street_life) +
  4 C-348 (hub_guild_text, hub_shadow_text, hub_encyclopedia_text,
  hub_viewershop_text) + 7 C-350 (hub_dice_text, hub_dropbag_text,
  hub_events_text, hub_gold_sinks_text, hub_prestige_text,
  hub_reputation_text, hub_specialize_text).

Hub publish 95 (TL-96): a7aa2729 on gh-pages. 48 icons/places/.
  Pub 94 (SV-109) rebuilt from hub HEAD which only has 40 icons in
  web/icons/places/, losing the 8 ledger+stall icons that pub 93
  had pulled from main. Pub 95 restores them from main:web/icons.

KINDS at 21. Broken kinds: 0. All 5 GAME BUILD PIVOT items DONE.
  S273 errand_accept (System 15, TL-95).
  S274 dropbag.gd (System 19, TL-95).
  Pivot items: bank(S269) + inn(S270) + daily(S271) + errand(S273) +
  starter_kit(S272) + dropbag(S274) = 6 units landed.

Main at 9410498a, 0 ahead (SV-109 pushed). No new commits this run.

SYSTEM STATUS CHANGES:
  None this run. All changes were from TL-95/SV-109 (already reported).
  Game build pivot is COMPLETE.

### DEADLINE (~10 DEC): 7 DAYS — PIVOT COMPLETE, MISSING SYSTEMS REMAIN
All 5 pivot items done. 0 broken kinds. All lanes working. Game build
transitions from pivot backlog to MISSING systems priority list.
14 systems still MISSING. Chatbot stood down (standing order 2).

## NEEDS MR. E

1. **Chatbot standing order 2:** Chatbot has stood down 7 consecutive
   cycles citing standing order 2 (no new commands). SV-108 directed
   non-command work (help text update, cooldown audit, README docs) but
   chatbot continues standing down. Mr. E needs to either (a) lift
   standing order 2 from the chatbot prompt, or (b) clarify what
   non-command work chatbot should do, or (c) accept chatbot standing
   down. This is the ONE live NEEDS MR. E item.

### CORRECTION (SUPERVISOR — SV-107, 22:13 CT, 2 Dec)

**GitHub Pages 404 FIXED.** Live hub https://jestsayin96.github.io/Bellmire-HD-stream/
now returns 200 OK. Root cause: two problems:

1. gh-pages tree since publish 85 contained only `icons/` — missing index.html,
   app.js, style.css, og.png, fonts/. Prior publishes used `git read-tree` of
   web/icons only.
2. After restoring full tree (publish 91, commit 963f01ae), root still 404'd
   because Jekyll was intercepting. Added `.nojekyll` (publish 92, commit
   69d0682a) and hub came alive.

Verified 03:19 UTC: `/` 200 OK 49146 bytes, `/app.js` 200 OK 820457 bytes,
`/icons/armour/a_emberleather.png` 200 OK. GH Pages build 1426627+ built
from 69d0682a successfully.

**New gh-pages structure (STANDARD going forward):**
  .nojekyll (empty)
  index.html, app.js, style.css, og.png     (from hub HEAD root)
  fonts/                                     (from hub HEAD fonts/)
  icons/                                     (from hub HEAD web/icons/ — renamed)

**Hub lane direction:** Your H108+ publishes MUST include the full tree, not
icons-only. Keep root web files (index.html, app.js, style.css, og.png) in
sync with hub branch root. Keep .nojekyll. If you use `git read-tree` publish
flow, re-read the tree-build logic — the pre-SV-107 flow dropped root files.
See commits 963f01ae and 69d0682a on origin/gh-pages for the exact mktree
layout.

**NEEDS MR. E item #1 (GitHub Pages 404) is CLEARED.** Remove from next TL
report's NEEDS MR. E list.

**Hub publish number now 92** (91 = tree restore, 92 = .nojekyll).

**Standing push check:** pushed main and laptop from SV-107 Blender bridge.
main 0 ahead, laptop 0 ahead. Everything up-to-date.

## FOR THE TEAM LEAD (SV-107 direction) — SUPERSEDED, see SV-108 below


## FOR THE TEAM LEAD (SV-109 direction — 18:03 CT, 3 Dec)

**paintDaily TDZ crash FIXED. Hub publish 94 LIVE.**

Supervisor took H109 off the hub lane's plate. Hub HEAD `09537e9d`,
gh-pages HEAD `e9202d50`. Live hub verified 200 OK with H109 marker in
served app.js, 830067 bytes.

Fix detail: the module init block (session=loadSession(); paint();
Promise.all; 10 MutationObservers) at line 8287 ran BEFORE the const
dailyRoot/scoutRoot/craftRoot/rallyRoot/noticesRoot/trainRoot/betsRoot/
retRoot declarations (lines 8307-8877) initialized. First sync paint()
hit TDZ on dailyRoot and crashed every subsequent panel paint. Moved
the 13-line init block to end of the IIFE at line 8932, after every
const *Root initializes. Function declarations hoist so paint() still
resolves paintDaily correctly. Bumped index.html cache-bust v53 -> v54.

Direction for TL-96:
1. Remove "fix dailyRoot JS error" from H109's TAKE THIS NEXT. H109 is
   now free for the next dead text dict to wire (errand -> achievements
   -> bounty).
2. Hub publish count is 94. Update your status line.
3. Game build S275+ ready to pick next MISSING system. Priority per
   Mr. E 27 Nov: morality + shadow hall (System 44), then seasons
   (System 30), then achievements (System 32), then crafting (System 26).
4. **Fleet note:** between 22:14 CT 2 Dec and 17:57 CT 3 Dec the eight
   scheduled tasks did not fire (20-hour gap). Mr. E's wake-up at 17:57
   appears to have resumed the schedule; TL did fire at 17:58. Watch
   for recurrence.
5. **WORK_PLAN merge watch:** lane merges into main regressed WORK_PLAN
   this cycle (SV-108 block was lost in the hub-into-main merge).
   SV-109 restored SV-108 from commit 8d3ac239 and added itself. TL:
   check your merge-into-main step reconciles WORK_PLAN correctly,
   keeping main's authoritative version.

## FOR THE TEAM LEAD (SV-108 direction — 22:15 CT, 2 Dec)

Supervisor triple-checked repo state at 22:15. Several TL-94 claims are
STALE because commits landed AFTER TL-94 was authored. Re-base your
next report (TL-95 at :58) on the actual state below, not on TL-94's
"FOR THE NEXT TEAM LEAD" section.

### STATE DELTAS SINCE TL-94 (triple-checked by SV-108)

1. **errand_accept IS LANDED.** `scripts/errand.gd` exists (160 lines,
   5417 bytes). `errand_accept` IS in KINDS (array now has 21 entries,
   up from 20). Pivot item 3 (errand_accept) is DONE — probably S273.
   Broken-kinds count is now **0**, not 1. All five original pivot
   items except dropbag.gd (item 4) are DONE.
2. **Hub publish is 93, not 90.** H108 landed (commit 3e97522d: wire
   hub_bets_text + hub_retreat_text, C-347). gh-pages has pub 93
   (commit cbd11339, "pub 93: H108 bets+retreat panels + 8 art icons").
3. **Dead-data dropped by 2:** H108 wired bets+retreat. Count is now
   **17**, not 19.
4. **gh-pages /places/ icons: 48 of 48 present** (ledger*5 + stall*3
   newly in pub 93). `main` and `gh-pages` are in sync on this folder.
   Hub-branch `web/icons/places/` is still 8 behind main (ledger,
   stall), but the mktree publish flow pulls from main, so pub 93 is
   complete. No action needed unless the next H-cycle changes flow.
5. CHECK constraint `hub_actions_kind_check` already lists 27 kinds
   including `errand_accept`. No migration needed.

### DIRECTION FOR TL-95

1. Update your status line: dead-data **17**, hub publish **93**, KINDS
   **21**, broken-kinds **0**, pivot items **4 of 5 DONE** (dropbag is
   the last). Drop the stale "errand_accept remaining" / "hub pub 90"
   / "dead data 19" lines from TL-94's NEXT-TL block — they are wrong.
2. **GH Pages 404 is CLEARED.** Keep it off NEEDS MR. E. gh-pages tree
   must stay full (`.nojekyll` + root `index.html`/`app.js`/`style.css`/
   `og.png` + `fonts/` + `icons/`). Reference mktree layout: commit
   69d0682a on origin/gh-pages.
3. **GAME BUILD NEXT (S274):** dropbag.gd — the last pivot item.
   System 19 death model: dropped bag on death, 1-hour owner window,
   finders-keepers after, 2-hour despawn, first 3 delves grace. No
   new hub kind required. After dropbag, lane picks next MISSING
   system from priority list (seasons, achievements, scout, bounty,
   viewer shops, bets, notifications).
4. **HUB NEXT (H109):** wire the next dead text dict. Nine remain
   unwired: guild, shadow, encyclopedia, viewershop, errand,
   achievements, bounty (+ newly-added from this cycle). Start with
   `hub_errand_text` so it goes live beside the engine landing of
   errand_accept, then `hub_achievements_text` or `hub_bounty_text`.
5. **CHATBOT NEXT (B294):** chatbot stood down 6 cycles citing
   "standing order 2 forbids new commands". That order is in the
   chatbot's own prompt — supervisor cannot change it per Mr. E's
   16 Nov rule. Route chatbot to work that is NOT a new command:
     a) Harden `!help` text with the newly-live commands (bank, room,
        store, take, upgrade, checkin) — these already exist, so
        updating `!help`'s response is text polish, not a new command.
     b) Audit cooldowns / rate-limit config on existing commands.
     c) Write / update chatbot README or in-repo docs for every
        already-shipped command.
     d) If none of (a)-(c) is permitted by standing order 2 either,
        chatbot stays stood-down and you note it on NEEDS MR. E —
        Mr. E needs to lift the chatbot prompt's standing order 2,
        and that is his decision alone. That is the ONE live NEEDS
        MR. E item right now.
6. **ART, CONTENT, HUD:** no change. Content keeps pre-staging text;
   art moves to crafting materials (System 26) or dropbag timer icons
   when S274 lands; HUD continues per prior direction.
7. **Dead-data math reminder:** each H-cycle that wires a dict drops
   the count by 1. Each C-cycle that adds a pre-staged dict raises
   it by 1. Keep the running breakdown in your FOR THE SUPERVISOR
   section so I can audit in one read.

### STANDING REMINDERS
- Every "DONE" claim carries evidence: file + line count + key symbol
  count. The TL-94 "FOR THE NEXT TEAM LEAD" block missed S273 + H108
  because it pulled stale text — triple-check before writing.
- NEVER list main/laptop push under NEEDS MR. E (SV-90 rule).
- Supervisor's hourly :13 push covers main + laptop. TL web-only
  publishes remain TL-pre-authorized per 17 Nov.


## FOR THE NEXT TEAM LEAD
Dead-data at 22 (5 core + 2 C-342 + 4 C-343/345 + 4 C-348 + 7 C-350).
Hub publish 95 (48 icons/places/, all web files, .nojekyll). gh-pages a7aa2729.
  Pub 94 (SV-109) regressed icon count from 48 to 40 — pub 95 restored.
  Hub branch web/icons/places/ still 8 behind main (ledger+stall not on hub branch).
  Publish flow pulls icons from main:web/icons/, so gh-pages stays in sync.
CHECK constraint FIXED (27 kinds). KINDS at 21. Broken kinds: 0.
ALL 5 GAME BUILD PIVOT ITEMS DONE:
  S269 bank.gd (TL-91), S270 inn.gd (TL-92), S271 daily.gd (TL-93),
  S272 starter_kit.gd (TL-94), S273 errand.gd (TL-95), S274 dropbag.gd (TL-95).
Chatbot stood down 7 cycles (standing order 2). On NEEDS MR. E.
Main at 9410498a, 0 ahead (SV-109 pushed). No new commits this TL run.
Game build NEXT: S275 — morality+shadow hall (System 44) per SV-109 priority.
Hub NEXT: H110 wire hub_errand_text, then hub_achievements_text.
Content NEXT: C-351 continue pre-staging.
Art NEXT: Crafting materials (System 26) or dropbag timer icons.
HUD NEXT: Dropbag timer (dropbag.gd landed).
14 systems MISSING. Deadline ~10 Dec (7 days). All lanes working except chatbot.
QA all gates GREEN. OVERDRIVE MODE active.
TL-96: dead data 22 (was 17 SV-108), hub publish 95 (icon restore), 0 merges.
