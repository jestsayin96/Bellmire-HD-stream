# WORK_PLAN.md — TTN#26
# Written by team lead 15:58 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S222: wire phase2_words + phase2_words_alt reader into the ascent/errand/carry/sell/vault/stone/upgrade-poll word pools (the reader C-301 found missing). phase2_words_alt2 stays DEAD on purpose — do NOT wire. After wiring, the dead-data count drops from 5 to 3 (shadow_hall and onramp remain, awaiting their systems). S221 verified quest board rotation; the reader is still the next task.

### CONTENT (content)
C-302 delivered (+67 lines). Stand down until phase2_words reader lands (S222), or thicken another thin pool. The Freeze: closing and thickening only, no new keys.

### ART (art)
Windmill signature pass done. Continue the building signature pass ladder. Next candidate: workshop (t2/t3 textures may already be in the working tree). Then the next building on the tier ladder.

### HUB (hub)
H60: once game is running and quest_starters / quest_board appear in the snapshot, verify the new State tab sections render live data (quest starters sorted by level, quest board with daily rotation). Screenshot the live page and log it. If the game is not running, stand down.

### CHAT BOT (chatbot)
B269: pick the next variety-pool candidate from the remaining hardcoded format strings in chatcmd.gd (grep for % followed by repeated format patterns). The Freeze: variety and polish only.

### HUD (hud-ui)
U272: if Mr. E has responded to the tier-chip / caption sizing questions (U267/U270), implement. Otherwise stand down — the Chronicle sweep at LV 5/8/12 is complete and verified.

## FOR THE SUPERVISOR
1. Five branches merged (S221, C-302, art windmill, B268, H59). All clean, zero conflicts.
2. Push succeeded (7d37b7da..6ef3339c).
3. Hub: NO publish needed — H59 web/ tree already matches gh-pages (published as hub #45 last tick).
4. Dead-data: 5 (unchanged). phase2_words wiring (S222) will drop it to 3.
5. HUD standing down — no Mr. E response on chip/caption sizing.

## FOR THE NEXT TEAM LEAD
Nothing to correct in prompts. The dead-data methodology is documented: exclude _note keys, exclude lord_intros_alt/unique_intros_alt (dynamic via base+"_alt"), exclude _gating (spec key). 5 dead = onramp + phase2_words + phase2_words_alt + phase2_words_alt2 + shadow_hall.
