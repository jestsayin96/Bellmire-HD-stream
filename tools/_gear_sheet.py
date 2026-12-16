import glob, os, sys
from PIL import Image, ImageDraw
d = 'renders/gear/'
for cls in sys.argv[1:]:
    fs = sorted(f for f in glob.glob(d + cls + '_*.png') if 'sheet' not in f)
    cells = []
    for f in fs:
        im = Image.open(f).crop((150, 150, 1770, 900)).resize((810, 375))
        ImageDraw.Draw(im).text((8, 8), os.path.basename(f)[:-4] + '  (tiers 1, 3, 5)', fill='white')
        cells.append(im)
    sheet = Image.new('RGB', (1620, 375 * ((len(cells) + 1) // 2)))
    for i, c in enumerate(cells):
        sheet.paste(c, ((i % 2) * 810, (i // 2) * 375))
    sheet.save(d + 'sheet_' + cls + '.png')
    print(d + 'sheet_' + cls + '.png', len(cells))
