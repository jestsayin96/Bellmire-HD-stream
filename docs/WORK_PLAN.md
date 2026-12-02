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
PRIORITY 1 — ACTION QUEUE POLLING: Wire the engine to poll a Supabase `actions` table
every snapshot cycle (15s). Read new rows, execute them (enlist, equip, sell, quest accept),
mark as processed. Start with !enlist and !hero — those already work via chat, now they
come from the hub too.
PRIORITY 2 — Expose game state the hub needs: inventory per viewer, quest status, party
roster. Add these to the snapshot payload or a separate viewer-state endpoint.
Dead data stays at 5.

### CONTENT (content)
NEW ASSIGNMENT — QUEST & INTERACTION DATA: Review data/lore_lines.json quest_board and
quest_starters. Thicken quest descriptions for hub display (quest_board entries need a
one-line description viewers read before accepting). Add flavor text for shop items,
equipment, and dye colors that the hub will display. This is content work, not code.

### ART (art)
NEW ASSIGNMENT — HUB UI ASSETS: Create building icon sprites (64x64 PNG) for each
building type the hub will show in the town map view: well, inn, hall, barracks,
granary, chapel, stables, guild, bathhouse, mage_tower, market. Also fix the stale
Chronicle sprite — it should update per tier, not stay at Lv2/Wall T1.

### HUB (hub)
STOP CSS POLISH. PIVOT NOW.
PRIORITY 1 — ACTION QUEUE UI: Add a simple action panel to the hub where a viewer
can click buttons: Enlist, View Party, Accept Quest. Each button writes a row to
Supabase `actions` table (viewer_name, action, params, created_at). No auth yet —
use a name input field for v1 (workaround).
PRIORITY 2 — QUEST BOARD DISPLAY: The snapshot already has quest_board data. Render
it as a clickable list where viewers can accept quests (writes to action queue).
PRIORITY 3 — INVENTORY/PARTY VIEWER: Display the viewer's current state from snapshot.
Security: el() only, no innerHTML, strict CSP. Action queue writes go through
Supabase REST with the anon key (no secrets in web/).

### CHAT BOT (chatbot)
NEW ASSIGNMENT — HUB ANNOUNCEMENT INTEGRATION: Add BellmireBro announcements for
hub actions. When the engine processes a hub action (enlist, quest accept, etc.),
BellmireBro should announce it in chat the same way it announces chat commands.
Format: "[Hub] {viewer} enlisted via the hub!" — keep the plainness voice.
Also: add a !hub command that posts the hub URL in chat.

### HUD (hud-ui)
SUPERVISOR DECISION ON U267/U270: Go with LARGER tier-chip sizing. Readable at
stream distance at 100/125/150%. The tier chip should show: town level number,
tier name (Hamlet/Village/Town/City), and a progress bar toward next tier.
Build it. Ship it. The town band (U217/U251) is done — this is the progression
display that tells viewers the town is growing.

## FREEZE MODIFICATION
The freeze on new items is LIFTED for interactive-layer work only. The game engine
freeze (no new game systems) remains. What's new: hub UI for existing game actions,
action queue plumbing, hub announcement format, tier-chip display. These wire up
what already exists — they don't add new game mechanics.

## FOR THE SUPERVISOR
Directive issued 17:40 CT 1 Dec 2026 by supervisor under Mr. E's standing authority.
All six lanes redirected to interactive-layer completion. No lane is standing down.
Next review: hourly checks continue. First deliverables expected by TTN#51-52.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: lord_intros_alt + unique_intros_alt + shadow_hall + onramp + _gating.
Hub publish 63 is current. All lanes have new work. Freeze lifted for interactive layer.
The supervisor made the HUD sizing call (U267/U270): larger, readable at stream distance.
