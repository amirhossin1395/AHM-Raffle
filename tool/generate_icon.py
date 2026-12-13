# ©️2026 AHM
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
OUT = Path("assets/icon/icon.png")
OUT.parent.mkdir(parents=True, exist_ok=True)

# Deep midnight-blue gradient background.
im = Image.new("RGB", (SIZE, SIZE))
pix = im.load()
for y in range(SIZE):
    t = y / (SIZE - 1)
    c = (int(12 + 10*t), int(25 + 18*t), int(57 + 28*t))
    for x in range(SIZE):
        pix[x, y] = c
im = im.convert("RGBA")
d = ImageDraw.Draw(im)

# Soft inset frame.
d.rounded_rectangle((54, 54, 970, 970), radius=220, outline=(255,255,255,30), width=10)

# Golden raffle ticket body.
ticket = (190, 245, 835, 705)
d.rounded_rectangle(ticket, radius=92, fill=(246, 184, 67, 255))
# Ticket side perforation and subtle edge.
d.line((330, 278, 330, 672), fill=(127, 79, 24, 150), width=9)
for cy in range(310, 660, 54):
    d.ellipse((306, cy-12, 354, cy+12), fill=(22, 39, 78, 255))

# Central winning star.
cx, cy = 585, 475
pts = []
import math
for i in range(10):
    angle = -math.pi/2 + i*math.pi/5
    radius = 150 if i % 2 == 0 else 68
    pts.append((cx + math.cos(angle)*radius, cy + math.sin(angle)*radius))
d.polygon(pts, fill=(255, 250, 230, 255))
d.ellipse((545, 435, 625, 515), fill=(23, 47, 91, 255))

# Brand wordmark.
try:
    font = ImageFont.truetype("DejaVuSans-Bold.ttf", 112)
except OSError:
    font = ImageFont.load_default()
word = "AHM"
bbox = d.textbbox((0, 0), word, font=font)
d.text(((SIZE-(bbox[2]-bbox[0]))/2, 770), word, font=font, fill=(255,255,255,255), stroke_width=2)

im.save(OUT, format="PNG", optimize=True)
print(f"Generated {OUT}")
