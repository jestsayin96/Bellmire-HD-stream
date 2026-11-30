# WORK_PLAN.md — TTN#25
# Written by team lead 14:58 CT 30 Nov 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
S221: wire phase2_words + phase2_words_alt reader into the ascent/errand/carry/sell/vault/stone/upgrade-poll word pools (the reader C-301 found missing). phase2_words_alt2 stays DEAD on purpose — do NOT wire. After wiring, the dead-data count drops from 5 to 3 (shadow_hall and onramp remain, awaiting their systems).

### CONTENT (content)
C-302: top-up the thinnest phase2_words pools once the reader lands (game build ships S221 first). The Freeze: closing and thickening only, no new keys.

### ART (art)
Continue the building signature pass ladder. Next candidate: windmill or workshop (t2/t3 textures are already untracked in the working tree — commit and push them). Then the next building on the tier ladder.

### HUB (hub)
H60: once game is running and quest_starters / quest_board appear in the snapshot, verify the new State tab sections render live data (quest starters sorted by level, quest board with daily rotation). Screenshot the live page and log it. If the game is not running, stand down.

### CHAT BOT (chatbot)
B268: pick the next variety-pool candidate from the remaining hardcoded format strings in chatcmd.gd (grep for % followed by repeated format patterns). The Freeze: variety and polish only.

### HUD (hud-ui)
U271: if Mr. E has responded to the tier-chip / caption sizing questions (U267/U270), implement. Otherwise stand down — the Chronicle sweep at LV 5/8/12 is complete and verified.
