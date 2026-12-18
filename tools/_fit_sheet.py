"""Contact sheets from the fit test's pictures: python tools/_fit_sheet.py <pattern> <out.png> [cols]"""
import glob, sys, os
from PIL import Image, ImageDraw

files = sorted(glob.glob(os.path.join("renders", "audit", sys.argv[1])))
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 6
W, H = 240, 320
rows = (len(files) + cols - 1) // cols
sheet = Image.new("RGB", (cols * W, max(1, rows) * (H + 16)), (30, 30, 34))
d = ImageDraw.Draw(sheet)
for i, f in enumerate(files):
    x, y = i % cols * W, i // cols * (H + 16)
    sheet.paste(Image.open(f).convert("RGB").resize((W, H)), (x, y))
    d.text((x + 3, y + H + 2), os.path.basename(f)[4:-4][:40], fill=(235, 235, 235))
sheet.save(sys.argv[2])
print(len(files), "->", sys.argv[2])
