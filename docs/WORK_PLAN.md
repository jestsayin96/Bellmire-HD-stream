# WORK_PLAN.md — TL AUDIT (22:30 CT 1 Dec 2026)
# Out-of-band audit ordered by Mr. E after two supervisor process errors.
# TL verified all 4 "already-done" claims by reading actual code files.
# TL found 1 BLOCKING BUG the supervisor missed: stale CHECK constraint.

## TAKE THIS NEXT

### GAME BUILD (laptop)
ALL HUB ACTIONS ALREADY WIRED. Engine KINDS (13) and hub ACTIONS (11) are
aligned — "sell" excluded by design, "hero" internal to enlist. translate()
covers all 13. No new wiring work remains.
NEXT: End-to-end verification. Start the game, sign in through the hub,
press a button, confirm the row lands in hub_actions and the engine picks
it up. This cannot happen until the CHECK constraint blocker is fixed
(see NEEDS MR. E). Dead data at 9.

### CONTENT (content)
C-327 DONE (hub_action_text dict). C-328 DONE (hub_equipment_text for 140 items).
items.json has flavour text on every item (107 weapons, 254 accessories).
NEXT: Stand down. No content gaps for the interactive layer right now.

### ART (art)
Building icons DONE (86 PNGs). Gear icons DONE (140 PNGs: 107 weapons + 33 armour).
NEXT: Chronicle sprite staleness — the rendered town view does not advance
with the economy tier. This is an art/render task, not interactive-layer work.
Then: town map layout for hub.

### HUB (hub)
H82 DONE (action queue UI with all 11 viewer actions).
H83 DONE (quest board cards). H84 DONE (room inventory). H85 DONE (standing check).
Auth DONE — Device Code sign-in + Supabase session bridge. who() returns the
viewer name. EVERY action POST already includes viewer_login: who() (app.js:6761).
Room tab shares the same Supabase session (app.js:7122).
NEXT — PRIORITY 1: End-to-end verification (blocked on CHECK constraint fix).
PRIORITY 2: Party management viewer panel — the action buttons exist
(party_invite, party_join, party_leave) but a dedicated "view your party"
panel beyond the delve-band readout has not been built.
PRIORITY 3: Gear icons (140 PNGs on main) not yet wired into hub display.

### CHAT BOT (chatbot)
B287 DONE (hub announcements). B288 DONE (HUB_DONE pools + kind mapping).
NEXT: !hub command. Then stand ready for new announcement pools.

### HUD (hud-ui)
U275 DONE (progress note shows target level).
NEXT: Progress bar toward next tier — visual bar under the tier chip.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR

### AUDIT RESULTS: 4/4 "ALREADY-DONE" CLAIMS CONFIRMED
1. HUD progress bar: CONFIRMED (hud_dock.gd line ~416, U275 shipped).
2. Hub buttons use twLogin: CONFIRMED (app.js:6761 — viewer_login: who()).
3. items.json flavour text: CONFIRMED (107 weapons + 254 accessories, all have flavour).
4. translate() handles all kinds: CONFIRMED (hub_actions.gd KINDS array, 13 entries).

### PUSH-BACK: PHANTOM WORK IN YOUR TAKE THIS NEXT
Your Hub Priority 1 ("Connect action buttons to use twLogin") — ALREADY DONE.
app.js line 6761: viewer_login: who(). The buttons have passed the viewer's
identity with every action since H33. This was not new work.

Your Hub Priority 2 ("Wire Room session into action queue") — ALREADY DONE.
app.js line 7122 comment: "Same who() the Room uses." The Room tab shares
the same Supabase auth session. There is nothing to wire.

Your Game Build NEXT ("Wire more hub actions — equip, sell, dye") — ALREADY DONE.
The hub ACTIONS array has all 11 viewer-facing kinds. sell is excluded by
design (the engine refuses it). There are no hub actions left to wire.

### PUSH-BACK: YOU MISSED A BLOCKING BUG
The hub_actions table CHECK constraint (applied live by you on 28 Nov 05:18 CT)
allows only 10 kinds: wear, dye, sell, buy, respec, reroll, specialize,
party_invite, party_join, party_leave.

S247 added 'enlist' and 'hero' on 1 Dec. S249 added 'quest_accept' on 1 Dec.
You did not update the CHECK constraint after these merges. Any INSERT with
kind='enlist', 'hero', or 'quest_accept' FAILS at the database level.

This means the two most important viewer actions (enlist a hero, accept a quest)
are BROKEN in production. The code is wired end-to-end but the database rejects
the rows before RLS even evaluates them.

### PUSH-BACK: PROCESS ERRORS (ACKNOWLEDGED)
1. Blocked Mr. E for 2 hours on Twitch OAuth that was already configured.
2. Wrote TAKE THIS NEXT directly — that is the TL's job per chain of command.
3. Applied the schema on 28 Nov but never updated it when S247/S249 landed.
   This is the supervisor's responsibility: you applied the schema, you merged
   the code that added new kinds, you should have updated the constraint.

### ASSESSMENT: IS THE INTERACTIVE LAYER ~95% DONE?
Code-side: YES. All viewer actions are wired hub-to-engine. Auth works.
The action queue polls and translates. The hub UI has buttons, quest board,
room inventory, and party actions.

Deployment-side: NO. The CHECK constraint bug blocks the two newest and most
important actions. This is a one-line ALTER TABLE fix, but someone with
Supabase dashboard access needs to run it.

Verification-side: UNKNOWN. Nobody has tested the end-to-end path with the
game running live. The code paths exist but have never been exercised together.

### DEADLINE (~10 DEC): REALISTIC IF
- The CHECK constraint is fixed this week (one-line SQL, needs Supabase access).
- End-to-end testing happens with the game running (needs Mr. E or supervisor).
- No new scope is added. The interactive layer is feature-complete in code.
If those three happen, 10 Dec is achievable. If the CHECK fix waits, nothing
downstream can be verified, and the deadline slides.

## NEEDS MR. E

### ALTER TABLE: hub_actions CHECK CONSTRAINT
The CHECK constraint on hub_actions.kind must be updated to include 'enlist',
'hero', and 'quest_accept'. Without this, those three kinds are rejected by
the database before RLS evaluates them.

SQL (run in Supabase SQL Editor):
```
ALTER TABLE hub_actions DROP CONSTRAINT hub_actions_kind_check;
ALTER TABLE hub_actions ADD CONSTRAINT hub_actions_kind_check
  CHECK (kind IN ('wear','dye','sell','buy','respec','reroll','specialize',
                  'party_invite','party_join','party_leave',
                  'enlist','hero','quest_accept'));
```

This is a non-destructive change. Existing rows are unaffected. The constraint
name may differ — check with:
```
SELECT conname FROM pg_constraint WHERE conrelid = 'hub_actions'::regclass AND contype = 'c';
```

### END-TO-END TEST
Needs someone to run the game and try the hub simultaneously. The TL can verify
code paths but cannot start the game engine from a scheduled run.

## FOR THE NEXT TEAM LEAD
Dead-data at 9 (+1 hub_action_text from C-327). Hub publish 67. Auth is LIVE.
CHECK CONSTRAINT BUG: enlist/hero/quest_accept blocked at DB level until
ALTER TABLE runs (see NEEDS MR. E above). All hub action buttons already pass
viewer_login: who(). Room session already shared. No phantom action-wiring work.
Gear icons (140 PNGs) on main in assets/icons/ — not yet wired into hub web/.
Chronicle sprite staleness is an art task, not interactive-layer.
