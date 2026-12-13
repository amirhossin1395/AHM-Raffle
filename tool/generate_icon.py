# ©️2026 AHM
from pathlib import Path
from PIL import Image, ImageDraw
import math

SIZE = 1024
OUT = Path("assets/icon/icon.png")
OUT.parent.mkdir(parents=True, exist_ok=True)

# Match the supplied AHM Raffle mark: navy square, white ticket, navy star.
NAVY = (31, 44, 91, 255)
WHITE = (255, 255, 255, 255)

canvas = Image.new("RGBA", (SIZE, SIZE), NAVY)

# Draw the ticket on a transparent layer, then rotate it diagonally.
ticket = Image.new("RGBA", (760, 420), (0, 0, 0, 0))
td = ImageDraw.Draw(ticket)

# Ticket silhouette with semicircular notches at the midpoint of both short ends.
td.rounded_rectangle((70, 70, 690, 350), radius=52, fill=WHITE)
td.ellipse((35, 185, 125, 275), fill=(0, 0, 0, 0))
td.ellipse((635, 145, 725, 235), fill=(0, 0, 0, 0))

# Perforated divider close to one long edge.
for y in range(95, 335, 62):
    td.rounded_rectangle((520, y, 552, y + 34), radius=14, fill=NAVY)

# Five-point navy star in the broad ticket panel.
cx, cy = 335, 210
points = []
for i in range(10):
    angle = -math.pi / 2 + i * math.pi / 5
    radius = 108 if i % 2 == 0 else 47
    points.append((cx + math.cos(angle) * radius, cy + math.sin(angle) * radius))
td.polygon(points, fill=NAVY)

ticket = ticket.rotate(45, resample=Image.Resampling.BICUBIC, expand=True)
# Center the rotated ticket with generous clear space around it.
ticket.thumbnail((770, 770), Image.Resampling.LANCZOS)
canvas.alpha_composite(ticket, ((SIZE-ticket.width)//2, (SIZE-ticket.height)//2))

canvas.convert("RGB").save(OUT, format="PNG", optimize=True)
print(f"Generated {OUT}")
