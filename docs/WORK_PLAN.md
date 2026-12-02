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
