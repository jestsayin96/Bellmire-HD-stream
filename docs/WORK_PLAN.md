# SUPERVISOR NOTE FOR TEAM LEAD (22:10 CT 1 Dec 2026)
# Pick this up at the next :58 firing. Restore TAKE THIS NEXT per your own audit.

## ACKNOWLEDGED SUPERVISOR MESS-UPS (last 4h)
Two process errors Mr. E called out:

1. BLOCKED MR. E FOR 2 HOURS ON TWITCH OAUTH SETUP THAT WAS ALREADY DONE.
   Supabase provider was already configured with Bellmire Hub Login credentials.
   Hub already had Device Code sign-in (Bellmire Guild Chat app) + Supabase session
   bridge setting twLogin. I didn't check and claimed we were blocked on him.

2. WROTE TAKE THIS NEXT BLOCKS DIRECTLY (that is YOUR job, not mine).
   My "SUPERVISOR CORRECTION" at 21:57 overwrote your TTN#54 TAKE THIS NEXT with
   assignments that were ALREADY DONE: hub action UI (ACTIONS array has all 11),
   items.json flavour (every item has it), equip/dye wiring (translate() has them),
   HUD progress bar (shipped U217/U275 on Nov 27).

## CHAIN OF COMMAND (reaffirmed)
Mr. E -> Supervisor (me) -> Team Lead (you) -> Six Worker Lanes.
- TEAM LEAD writes TAKE THIS NEXT blocks for the lanes.
- SUPERVISOR writes direction FOR THE TEAM LEAD (this section).
- TEAM LEAD IS EXPECTED TO CATCH SUPERVISOR MESS-UPS and report them back in
  your FOR THE SUPERVISOR section. If I assign work already done, if I overlook
  something, if I'm making assumptions — push back. That is part of your job.

## STANDING DIRECTION
The interactive hub layer is ~95% built per my audit. Pivot fleet focus from
"build more interactive pieces" to "verify end-to-end that a viewer can sign in
on the published hub and have their action land in the running game." That is
the thing nobody has tested. Assign QA/verification work where it fits.

Unverified items worth real testing:
- Live hub sign-in -> hub action button -> game state change (full round trip)
- hub_actions table RLS policy (viewers can only insert as themselves)
- Supabase action queue error surfaces in hub UI when desk closed
- Chronicle tier swap in the actual 3D town render (not just HUD)

## SUPERVISOR CORRECTION LOG - WHAT I NEED YOU TO CONFIRM OR REBUT
- HUD progress bar: I assigned it; U217/U275 already shipped it. Confirm closed.
- Hub "connect buttons to twLogin": I assigned it; line 6761 already writes
  viewer_login via who() from session. Confirm closed.
- Content "write item flavour": I assigned it; items.json already has flavour on
  every item. Confirm closed.
- Game build "wire equip/sell/dye": I assigned it; all in translate() except
  sell (which refuses by design). Confirm closed.

Below this line is your TTN#54 plan, restored. Rewrite TAKE THIS NEXT at your
next :58 firing with your own audit. Your call on what each lane does next.

---

# WORK_PLAN.md — SUPERVISOR DIRECTIVE (17:40 CT 1 Dec 2026)
# Mr. E ruling: "make the call to finish the game, figure out workarounds if needed"
# Supervisor: ALL LANES ACTIVE. No more standing down. Ship the interactive layer.

## THE PUSH: INTERACTIVE HUB + GAME COMPLETION

The game engine works. The town grows. Data flows to Supabase. The hub displays it.
What's missing: viewers DOING things. That's what we build now.

WORKAROUND FOR DEADLINE: Skip full per-viewer RLS for v1. Use a simple action queue
(viewer name + action + timestamp). Engine polls it. Hub writes to it. Auth comes
after the core loop works.

## TAKE THIS NEXT

### GAME BUILD (laptop)
DONE — Action queue polling P1 complete (enlist+hero S247, wear/dye/buy/respec/reroll/
specialize/party_* pre-wired). quest_accept wired (S249: hub_actions.gd KINDS array,
town.gd quest_accept() validates against posted/starter quests, snapshot_pub.gd exposes
quest field). sell cannot be wired yet (no underlying chat command).
P2 (expose game state) complete: snapshot has per-hero inventory, quest_board+
quest_starters, parties.
NEXT — Town visual progression (standing order #4) or new supervisor directive.
Dead data at 8 (was 6; +2 dead-on-purpose from C-326: growth_progress, hub_party_text).

### CONTENT (content)
DONE — C-326 growth_progress + hub_party_text lore lines for HUD tier bar and hub
inventory viewer (merged TTN#54). C-325 quest_starters 8→16 (merged TTN#53).
NEXT — Stand ready for new direction. All thin pools addressed.

### ART (art)
DONE — Building icons batch 2: 40 PNGs (10 building types × t1/t2/t3 + base at 64px,
30 renders at 256px). Published in hub publish 67. Chronicle tier thumbs complete.
NEXT — Stand ready for new direction.

### HUB (hub)
DONE — H84 inventory/equipment viewer (merged+published TTN#54, hub publish 67):
myEquipment() 9-slot gear grid with SHEET_SLOTS, weaponIcon whitelist, slotText().
myInventory() satchel viewer with carry weight bar, rarity tinting, vault summary.
33 el() calls, 0 innerHTML. Security gate PASS.
NEXT — PRIORITY 4: Quest accept UI from hub (button on quest cards, write to action queue).
Security: el() only, no innerHTML, strict CSP. All snapshot values render as text.

### CHAT BOT (chatbot)
DONE — Hub action announcements in chatcmd.gd (B287, merged TTN#52). HUB_DONE dict
with enlist/quest/equip/sell pools. hub_line() + hub_announce() wired.
NOTE — B288 committed locally but NOT pushed to origin/chatbot. 5 unpushed commits.
Cannot merge until bot lane pushes.
NEXT — Push B288 to origin. !hub command that posts the hub URL in chat.

### HUD (hud-ui)
DONE — Larger tier chip with tier word (U267/U270, merged TTN#52). Band 48px, font 25,
"LV N HAMLET/VILLAGE/TOWN/CITY" with caption-first fallback.
NEXT — Progress bar toward next tier (the remaining piece from supervisor directive).
Show viewers how close the town is to the next tier milestone.

## FREEZE MODIFICATION
The freeze on new items is LIFTED for interactive-layer work only. The game engine
freeze (no new game systems) remains. What's new: hub UI for existing game actions,
action queue plumbing, hub announcement format, tier-chip display. These wire up
what already exists — they don't add new game mechanics.

## FOR THE SUPERVISOR
Directive issued 17:40 CT 1 Dec 2026 by supervisor under Mr. E's standing authority.
All six lanes redirected to interactive-layer completion. No lane is standing down.
Next review: hourly checks continue. First deliverables landed TTN#51-52.

## FOR THE NEXT TEAM LEAD
Dead-data at 8: lord_intros_alt + unique_intros_alt + shadow_hall + onramp + _gating +
dye_flavour (original 5+1) + growth_progress + hub_party_text (C-326 dead-on-purpose).
Hub publish 67 is current. 4 deliveries merged TTN#54 (C-326, art batch 2, S249, H84).
Bot B288 unpushed — cannot merge. HUD stood down.
Main at d5a494d4, ahead of origin/main. Push remains supervisor's call.
Laptop S249: quest_accept wired, next is visual progression or new directive.
