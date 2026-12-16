import glob, os
from PIL import Image, ImageDraw
fs = sorted(glob.glob('renders/fx/spell_*.png')) + sorted(glob.glob('renders/fx/fx_*.png'))
for p in range(0, len(fs), 6):
    sheet = Image.new('RGB', (1920, 360 * len(fs[p:p+6])))
    for i, f in enumerate(fs[p:p+6]):
        im = Image.open(f)
        ImageDraw.Draw(im).text((8, 8), os.path.basename(f)[:-4] + '   0.15s  0.5s  1.1s', fill='white')
        sheet.paste(im, (0, i * 360))
    sheet.save('renders/fx/sheet_%d.png' % (p // 6))
