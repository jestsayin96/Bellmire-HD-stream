import sys
from PIL import Image, ImageDraw
who = sys.argv[1]
clips = ['Idle', 'Walking_A', '1H_Melee_Attack_Chop', '2H_Melee_Idle', 'Hit_A', 'Death_A']
views = ['game_front', 'game_side', 'level']
s = Image.new('RGB', (1800, 540 * len(clips)))
for r, c in enumerate(clips):
    for i, v in enumerate(views):
        im = Image.open(f'renders/heroes/{who}_{c}_{v}.png')
        ImageDraw.Draw(im).text((8, 8), f'{c}  {v}', fill='white')
        s.paste(im, (i * 600, r * 540))
s.crop((0, 0, 1800, 1620)).save(f'renders/heroes/sheet_{who}_a.png')
s.crop((0, 1620, 1800, 3240)).save(f'renders/heroes/sheet_{who}_b.png')
