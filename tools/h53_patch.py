#!/usr/bin/env python3
"""H53: Wire keep_works + mill_works + homes_works labels and C-294 upgrade events into app.js"""
import sys

appjs = sys.argv[1]
with open(appjs, 'r', encoding='utf-8') as f:
    content = f.read()

edits = 0

# 1. WORKS_LABELS: add 3 new families
old_wl = '    church_works: "Church Works", tavern_works: "Tavern Works" };'
new_wl = ('    church_works: "Church Works", tavern_works: "Tavern Works",\n'
          '    keep_works: "Keep Works", mill_works: "Mill Works", homes_works: "Homes Works" };')
assert content.count(old_wl) == 1, f"WORKS_LABELS match count: {content.count(old_wl)}"
content = content.replace(old_wl, new_wl)
edits += 1

# 2. FEATURE_LABELS: add 12 new features (keep/mill/homes)
old_fl = '    brew_house: "Brew House", bench_yard: "Bench Yard", skittle_alley: "Skittle Alley", smokehouse: "Smokehouse"\n  };'
new_fl = ('    brew_house: "Brew House", bench_yard: "Bench Yard", skittle_alley: "Skittle Alley", smokehouse: "Smokehouse",\n'
          '    record_room: "Record Room", treasury: "Treasury", hall_garden: "Hall Garden", court_bench: "Court Bench",\n'
          '    millrace: "Millrace", grain_loft: "Grain Loft", mill_pond: "Mill Pond", bakehouse: "Bakehouse",\n'
          '    kitchen_gardens: "Kitchen Gardens", chimneys: "Chimneys", drains: "Drains", shutters: "Shutters"\n'
          '  };')
assert content.count(old_fl) == 1, f"FEATURE_LABELS match count: {content.count(old_fl)}"
content = content.replace(old_fl, new_fl)
edits += 1

# 3. LORE_FROZEN: add C-294 upgrade events (keep_works, mill_works, homes_works)
# Find the tavern_works closing in works_upgrade_events and add after it
# The tavern_works entry ends with }}}} or similar — find it by the last feature
old_tavern_end = '"smokehouse":{"to_2":{"crier":"'
tavern_idx = content.find(old_tavern_end)
assert tavern_idx > 0, "Could not find tavern_works.smokehouse in LORE_FROZEN"

# Find the closing of tavern_works after smokehouse — need to find the right }}}
# Count from smokehouse to find the closing of tavern_works
# smokehouse:{to_2:{...},to_3:{...}} -> }} closes smokehouse, then } closes tavern_works
# Then we insert the 3 new families before the closing of works_upgrade_events

# Strategy: find "tavern_works" in the LORE_FROZEN section, then find its family closing,
# then add new families. Let's find "tavern_works" and walk forward.

# Actually, let's find the exact boundary. The structure is:
# "works_upgrade_events":{"church_works":{...},"commons_works":{...},...,"tavern_works":{...},"wall_works":{...}}
# Wait, I need to check the order. Let me find the actual text near the end of works_upgrade_events.

# Find where works_upgrade_events ends
wue_start = content.find('"works_upgrade_events":{')
assert wue_start > 0, "Could not find works_upgrade_events in LORE_FROZEN"

# The last family in LORE_FROZEN.works_upgrade_events is wall_works
# Find "wall_works":{ and then its closing
# The structure goes: ...,"wall_works":{"gate":{...},"tower":{...}}}
# That last }} closes wall_works then works_upgrade_events

# Find wall_works specifically in the LORE_FROZEN area (after LORE_SRC_SHA)
lore_start = content.find('const LORE_FROZEN = ')
assert lore_start > 0

# Find "wall_works" after lore_start
wall_key = '"wall_works":{"gate":'
wall_idx = content.find(wall_key, lore_start)
assert wall_idx > 0, f"Could not find wall_works in LORE_FROZEN"

# From wall_works, walk forward to find its closing. The structure is:
# "wall_works":{"gate":{"to_2":{"crier":"...","plaque":"..."},"to_3":{"crier":"...","plaque":"..."}},"tower":{"to_2":{"crier":"...","plaque":"..."},"to_3":{"crier":"...","plaque":"..."}}}
# So we need to track brace depth from "wall_works":{
# Starting from the { after "wall_works":
colon_idx = content.find(':{', wall_idx)
brace_start = colon_idx + 1  # the opening {
depth = 0
i = brace_start
while i < len(content):
    if content[i] == '{': depth += 1
    elif content[i] == '}':
        depth -= 1
        if depth == 0:
            break
    i += 1
wall_end = i  # position of the closing } of wall_works value

# After wall_end, the next char should be } closing works_upgrade_events
# Insert the 3 new families before the closing of works_upgrade_events
# i.e. insert after wall_end: ,"keep_works":{...},"mill_works":{...},"homes_works":{...}

c294_json = ',"keep_works":{"record_room":{"to_2":{"crier":"The rolls have a room. Shelves, a lock and a clerk who can find things.","plaque":"Shelved."},"to_3":{"crier":"The archive is vaulted and dry. Every deed in town has a copy and a number.","plaque":"Copied and numbered."}},"treasury":{"to_2":{"crier":"The strongbox has a room and a door. The reeve sleeps in his own bed again.","plaque":"A room of its own."},"to_3":{"crier":"The vault is shut with two keys. It takes two men to open it and neither likes the other.","plaque":"Two keys, two men."}},"hall_garden":{"to_2":{"crier":"The dooryard has beds now. The bench was carried out by clerks and not carried back.","plaque":"Beds dug."},"to_3":{"crier":"The close garden is laid out. A gardener, a sundial and a rule about the grass.","plaque":"Keep off the grass."}},"court_bench":{"to_2":{"crier":"The reeve has a bench. The quarrels are heard in order and the shouting is down by half.","plaque":"Order kept."},"to_3":{"crier":"The hall has a court. A dais, a gallery and a verdict that stays given.","plaque":"In session."}}},"mill_works":{"millrace":{"to_2":{"crier":"The ditch is a race. Planks down both sides and a gate the miller can lift alone.","plaque":"Planked."},"to_3":{"crier":"The race is stone and has a spillway. The wheel has stopped worrying about the weather.","plaque":"Stone to the wheel."}},"grain_loft":{"to_2":{"crier":"The sacks have a loft. A hoist, a lock and no more mice in the oats.","plaque":"Hoisted."},"to_3":{"crier":"The loft is a grain exchange. Bins, a tally clerk and farmers who come to haggle and stay for the beer.","plaque":"Tallied."}},"mill_pond":{"to_2":{"crier":"The dam is timber. The pond holds through summer and the boys have been told to stay out.","plaque":"Dammed."},"to_3":{"crier":"The pond is a mere. Stone dam, a keeper, and swans that nobody ordered.","plaque":"Stone dam."}},"bakehouse":{"to_2":{"crier":"The oven is brick. The baker\\u0027s hands no longer burn and there is a queue at dawn.","plaque":"Brick oven."},"to_3":{"crier":"The bakehouse has two ovens and apprentices. The queue is gone. The bread is not.","plaque":"Two ovens."}}},"homes_works":{"kitchen_gardens":{"to_2":{"crier":"The gardens are fenced. The hens stay out and the cabbages stay in.","plaque":"Fenced."},"to_3":{"crier":"The garden plots are walled. Every house has a fruit tree and every tree has a quarrel.","plaque":"Walled and planted."}},"chimneys":{"to_2":{"crier":"The first chimneys are up. The roofs smoke at one end now, and the cooks can see.","plaque":"Flued."},"to_3":{"crier":"Brick stacks on every house. The sweep has a route and a boy to send up.","plaque":"Brick stacks."}},"drains":{"to_2":{"crier":"The gutters have edges and a culvert. The lanes are dry enough for shoes.","plaque":"Edged."},"to_3":{"crier":"The drains are covered. The grates are cleaned on Fridays and the street smells of nothing.","plaque":"Covered."}},"shutters":{"to_2":{"crier":"The window gaps have shutters. A house can be shut at night without a rag and a prayer.","plaque":"Shuttered."},"to_3":{"crier":"There is glass in the windows. The sun comes in and the draught is shown out.","plaque":"Glazed."}}}'

# Fix the apostrophe - use the actual character, not unicode escape
c294_json = c294_json.replace('\\u0027', "'")

content = content[:wall_end+1] + c294_json + content[wall_end+1:]
edits += 1

# 4. Update LORE_SRC_SHA
old_sha = 'const LORE_SRC_SHA  = "h52_works_upgrade_events";'
new_sha = 'const LORE_SRC_SHA  = "h53_keep_mill_homes_works_c294";'
assert content.count(old_sha) == 1, f"LORE_SRC_SHA match count: {content.count(old_sha)}"
content = content.replace(old_sha, new_sha)
edits += 1

# 5. Update the comment at line 793 to mention C-294
old_comment = '  // Data: snapshot t.works_upgrades (array) > LORE_FROZEN.works_upgrade_events (C-290 / C-293).'
new_comment = '  // Data: snapshot t.works_upgrades (array) > LORE_FROZEN.works_upgrade_events (C-290 / C-293 / C-294).'
if content.count(old_comment) == 1:
    content = content.replace(old_comment, new_comment)
    edits += 1

with open(appjs, 'w', encoding='utf-8') as f:
    f.write(content)

print(f"OK: {edits} edits applied")
