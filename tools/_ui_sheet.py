"""Shrink a tour's pictures into docs/ui_round_28dec/<name> and make a contact sheet: python tools/_ui_sheet.py <capdir> <name>"""
import sys, glob, os
from PIL import Image, ImageDraw
src, name = sys.argv[1], sys.argv[2]
out = os.path.join('docs', 'ui_round_28dec', name)
os.makedirs(out, exist_ok=True)
files = sorted(glob.glob(os.path.join(src, '*.jpg')))
for f in files:
    im = Image.open(f).convert('RGB')
    w = 1280 if f.endswith('_1440.jpg') else 960
    im.resize((w, round(im.height * w / im.width))).save(os.path.join(out, os.path.basename(f)), quality=80)
for res in ('1080', '1440'):
    pick = [f for f in files if f.endswith('_%s.jpg' % res)]
    if not pick:
        continue
    cols = 4
    sheet = Image.new('RGB', (cols * 640, ((len(pick) + cols - 1) // cols) * 360))
    for i, f in enumerate(pick):
        im = Image.open(f).convert('RGB').resize((640, 360))
        ImageDraw.Draw(im).text((6, 348), os.path.basename(f), fill=(255, 0, 255))
        sheet.paste(im, ((i % cols) * 640, (i // cols) * 360))
    sheet.save(os.path.join(src, 'sheet_%s.jpg' % res), quality=85)
