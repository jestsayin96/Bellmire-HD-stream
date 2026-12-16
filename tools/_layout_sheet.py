import glob, os
from PIL import Image, ImageDraw
def sheet(fs, out, cols=2):
    s = Image.new('RGB', (960 * cols, 540 * ((len(fs) + cols - 1) // cols)))
    for i, f in enumerate(fs):
        im = Image.open(f)
        ImageDraw.Draw(im).text((8, 8), os.path.basename(f)[:-4], fill='white')
        s.paste(im, ((i % cols) * 960, (i // cols) * 540))
    s.save(out)
d = 'renders/layout/'
sheet([d + 'town_%d.png' % i for i in range(6)], d + 'sheet_town.png', 3)
rest = sorted(f for f in glob.glob(d + '*.png') if 'town_' not in f and 'sheet' not in f)
for p in range(0, len(rest), 9):
    sheet(rest[p:p + 9], d + 'sheet_sites_%d.png' % (p // 9), 3)
    print(d + 'sheet_sites_%d.png' % (p // 9), [os.path.basename(x)[:-4] for x in rest[p:p + 9]])
