# WORK_PLAN.md — SUPERVISOR UPDATE (21:57 CT 1 Dec 2026)
# CORRECTION: Twitch OAuth was already configured in Supabase. Hub already has
# Device Code sign-in and Supabase session bridge. The auth layer EXISTS.
# Real gap: connect existing sign-in to the action queue writes.

## TAKE THIS NEXT

### GAME BUILD (laptop)
S249 DONE (quest_accept wired). S250 DONE (wall_works wired).
NEXT: Wire more hub actions into the action queue polling — equip, sell, dye.
The viewer's Twitch login comes through the action row. Dead data at 9.

### CONTENT (content)
C-324 DONE (281 dye flavour texts). C-325/C-326 stand-down. C-327 DONE (hub_action_text dict).
NEXT: Write short hub-display descriptions for equipment items in data/items.json.
Each item needs a one-line flavour string the hub inventory viewer can show.
hub_action_text is dead data until hub wires it — coordinate with hub lane.

### ART (art)
Building icons batch 1+2 DONE (86 PNGs). Gear icons DONE (140 PNGs: 107 weapons + 33 armour).
NEXT: Fix the stale Chronicle sprite — it should reflect the current tier,
not stay at Lv2/Wall T1 across all tiers. Then: town map layout for hub.

### HUB (hub)
H82 DONE (action queue UI). H83 DONE (quest board cards). H84 DONE (room inventory).
H85 DONE (standing check — PRIORITY 4 quest accept already complete via H82/H83/H84).
CORRECTION: Auth already works — Device Code sign-in (Bellmire Guild Chat app)
and Supabase session bridge already set twLogin for the viewer.
NEXT — PRIORITY 1: Connect the action queue buttons (H82) to use the signed-in
viewer's twLogin when writing to Supabase. Right now the buttons exist but need
to pass the viewer's identity with each action.
PRIORITY 2: Wire the Room tab's Supabase session into the action queue so
viewers signed in through the Room can also use the action buttons.
PRIORITY 3: Party management UI — view party, swap members.

### CHAT BOT (chatbot)
B287 DONE (hub announcements). B288 DONE (6 new HUB_DONE pools + kind mapping).
NEXT: Add !hub command that posts the hub URL in chat. Then stand ready
for new announcement pools as more hub actions come online.

### HUD (hud-ui)
U275 DONE (progress note shows target level). U276 stand-down.
NEXT: Progress bar toward next tier — show viewers how close the town is
to the next tier milestone. Visual bar under the tier chip.

## FREEZE MODIFICATION
Freeze lifted for interactive-layer work only. No new game mechanics.

## FOR THE SUPERVISOR
Auth was already configured — Supabase Twitch provider enabled with Bellmire Hub Login
credentials. Hub already had Device Code sign-in via Bellmire Guild Chat (public) app
and Supabase session bridge. Supervisor error: assumed this was unbuilt and blocked
Mr. E for 2 hours unnecessarily. WORK_PLAN corrected to reflect actual state.

## FOR THE NEXT TEAM LEAD
Dead-data at 9 (+1 hub_action_text from C-327). Hub publish 67. Auth is LIVE — do not rebuild it.
The viewer's twLogin is set by either Device Code flow or Room session bridge.
Action queue buttons need to pass twLogin with each Supabase write.
Gear icons (140 PNGs) on main in assets/icons/ — not yet wired into hub web/.
