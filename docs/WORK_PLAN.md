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
DONE — enlist + hero wired into hub_actions.gd (S247, merged TTN#52).
PRIORITY 1 — ACTION QUEUE POLLING: Wire engine to poll a Supabase `actions` table
every snapshot cycle (15s). Read new rows, execute them (equip, sell, quest_accept),
mark as processed. Enlist/hero translation is done; now wire the poll loop and the
remaining action kinds.
PRIORITY 2 — Expose game state the hub needs: inventory per viewer, quest status, party
roster. Add these to the snapshot payload or a separate viewer-state endpoint.
Dead data at 6 (+1 dye_flavour, unwired by design).

### CONTENT (content)
DONE — dye_flavour 281 entries added to lore_lines.json (C-324, merged TTN#52).
NEXT — Stand ready for hub display copy requests as hub UI evolves. Review any
remaining thin pools if the freeze allows. Dye_flavour wiring is engine/hub work,
not content lane.

### ART (art)
DONE — 46 building icon PNGs at 64px (merged TTN#52). On main:web but NOT yet
published to hub (hub branch has not picked them up — next hub commit should include).
NEXT — Chronicle sprite per-tier update (still pending from directive). Any remaining
hub UI assets as hub lanes request them.

### HUB (hub)
DONE — Action queue UI with Enlist + Accept buttons (H82, merged TTN#52, published hub 65).
PRIORITY 1 (action queue UI) substantially complete. Building icons are on main:web
but need a hub-branch commit to appear on the published site.
NEXT — PRIORITY 2: Quest board display improvements (richer quest cards with descriptions).
NEXT — PRIORITY 3: Inventory/party viewer from snapshot data.
Security: el() only, no innerHTML, strict CSP. Action queue writes through Supabase REST.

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
The +1 (dye_flavour) is explicitly unwired content from C-324 — engine/hub will wire it later.
Hub publish 65 is current. All six lanes delivered interactive-layer work in TTN#52.
Building icons (46 PNGs) are on main:web but NOT published — hub branch needs to pick them up.
Main is ~29 commits ahead of origin/main. Push remains supervisor's call.
The supervisor made the HUD sizing call (U267/U270): larger, readable at stream distance.
