# every animation name the scripts hand to Rig.play must exist in the Universal table (item 5)
import re, glob
u = open('scripts/universal_body.gd', encoding='utf-8').read()
a = u.index('const CLIPS := {'); table = u[a:u.index('}', a)]
have = set(re.findall(r'"([A-Za-z0-9_]+)":', table))
used = {}
pat = re.compile(r'"((?:1H|2H|Idle|Walking|Running|Spellcast|Hit|Death|Sit|Unarmed|Block|Jump|Lie|Work|Holding)[A-Za-z0-9_]*'
                 r'|Cheer|Interact|PickUp|Use_Item|Chopping|Chop|Digging|Dig|Hammering|Hammer|Pickaxing|Pickaxe|Sawing|Spellcasting|Blocking)"')
for f in glob.glob('scripts/*.gd'):
    if f.endswith(('universal_body.gd', 'bestiary.gd', 'monster.gd')):
        continue
    for m in pat.finditer(open(f, encoding='utf-8', errors='replace').read()):
        used.setdefault(m.group(1), set()).add(f.split('\\')[-1].split('/')[-1])
missing = {k: sorted(v) for k, v in used.items() if k not in have}
print('clip names used:', len(used), ' resolved:', len(used) - len(missing))
for k, v in sorted(missing.items()):
    print('  MISSING', k, v)
