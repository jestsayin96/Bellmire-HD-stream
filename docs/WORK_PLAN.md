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
specialize/party_* pre-wired). sell and quest_accept cannot be wired yet (no underlying
chat commands). P2 (expose game state) also complete: snapshot already has per-hero
inventory, quest_board+quest_starters, parties. D248 audit confirmed all gates green.
NEXT — Town visual progression (standing order #4) or new supervisor directive.
Dead data at 6 (stable).

### CONTENT (content)
DONE — C-325 quest_starters 8→16 for hub quest cards (merged TTN#53). 8 new starters
(qs_dry_the_lane through qs_nail_the_wards), levels 7-12, tied to real works features.
NEXT — Stand ready for new direction. All thin pools addressed.

### ART (art)
DONE — Chronicle tier thumbs (town_t1/t2/t3 at 320×160 + _sm at 128×64, merged TTN#53).
Building icons (46 PNGs) + tier thumbs (6 PNGs) now published in hub publish 66.
NEXT — Stand ready for new direction. Chronicle tier thumbs complete.

### HUB (hub)
DONE — H83 quest board display improvements (merged TTN#53, published hub 66): qb-card
layout with QUEST_CAT_ICON, REWARD_BAND_LABEL, works building icons, descriptions.
Building icons (46) + chronicle thumbs (6) now live on published hub.
NEXT — PRIORITY 3: Inventory/party viewer from snapshot data.
Security: el() only, no innerHTML, strict CSP. All snapshot values render as text.

### CHAT BOT (chatbot)
DONE — Hub action announcements in chatcmd.gd (B287, merged TTN#52). HUB_DONE dict
with enlist/quest/equip/sell pools. hub_line() + hub_announce() wired.
NEXT — !hub command that posts the hub URL in chat. Stand ready for new announcement
pools as more hub actions come online.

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
Dead-data at 6: lord_intros_alt + unique_intros_alt + shadow_hall + onramp + _gating + dye_flavour.
Hub publish 66 is current. 3 deliveries merged TTN#53 (C-325, art tier thumbs, H83).
Building icons + chronicle thumbs now live on hub. All 53 new asset files published.
Main at 38b57aa2, ahead of origin/main. Push remains supervisor's call.
Laptop D248: action queue P1+P2 complete, next is visual progression or new directive.
