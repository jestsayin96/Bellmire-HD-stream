import glob, os
from PIL import Image, ImageDraw
for cls in ['knight', 'barbarian', 'rogue', 'ranger', 'mage']:
    fs = sorted(f for f in glob.glob(f'renders/anim/{cls}_*.png'))
    sheet = Image.new('RGB', (1920, 408 * ((len(fs) + 1) // 2)))
    for i, f in enumerate(fs):
        im = Image.open(f)
        ImageDraw.Draw(im).text((6, 6), os.path.basename(f)[:-4] + '  0 25 50 75 98%', fill='white')
        sheet.paste(im, ((i % 2) * 960, (i // 2) * 408))
    sheet.save(f'renders/anim/sheet_{cls}.png')
