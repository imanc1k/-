"""Puts pictures into one sheet with captions. Usage: sheet.py OUT.jpg COLUMNS WIDTH picture=caption ..."""
import sys
from PIL import Image, ImageDraw, ImageFont
out, cols, w = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); items = [a.split('=', 1) for a in sys.argv[4:]]
font = next(f for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf') if __import__('os').path.exists(f)); f = ImageFont.truetype(font, w//26)
pics = [Image.open(p).convert('RGB') for p, _ in items]; h = round(w*pics[0].height/pics[0].width); gap = 6; rows = (len(items)+cols-1)//cols
sheet = Image.new('RGB', (cols*w+(cols-1)*gap, rows*h+(rows-1)*gap), (0, 0, 0)); d = ImageDraw.Draw(sheet)
for i, (p, (_, text)) in enumerate(zip(pics, items)):
    x, y = i % cols*(w+gap), i//cols*(h+gap); sheet.paste(p.resize((w, h), 3), (x, y)); d.text((x+w//40, y+w//50), text, font=f, fill=(255, 255, 255), stroke_width=max(w//320, 1), stroke_fill=(20, 8, 40))
sheet.save(out, quality=92)
