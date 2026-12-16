import glob, re
from PIL import Image, ImageDraw
log = open(__import__('sys').argv[1], encoding='utf-8', errors='replace').read()
names = {}
for m in re.finditer(r"\[MON\] (\d+) (\S+) ", log):
    names.setdefault(int(m[1]), []).append(m[2])
for g, ks in names.items():
    sheet = Image.new('RGB', (1920, 1080))
    for i, pose in enumerate(['idle', 'walk', 'attack', 'die']):
        im = Image.open(f'renders/mon/g{g:02d}_{pose}.png')
        d = ImageDraw.Draw(im)
        d.text((6, 6), f'{pose}  front row: {", ".join(ks[:4])}', fill='white')
        d.text((6, 18), f'back row: {", ".join(ks[4:])}', fill='white')
        sheet.paste(im, ((i % 2) * 960, (i // 2) * 540))
    sheet.save(f'renders/mon/sheet_{g:02d}.png')
