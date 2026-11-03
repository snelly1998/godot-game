# Optional: regenerate the backstage weapon sprites. Needs Python 3 + Pillow.
# Run from the project folder:  python3 tools/gen_weapons.py art
# Each sheet has 4 square frames, like the chair's: lying on the floor,
# upright (carried, swung, thrown), then the same two once it's dented.
# Upright frames have the grip at the bottom middle (that's where the
# wrestler's hands are, see Wrestler.chair_hold()).
import sys
from PIL import Image
OUT = sys.argv[1]
OUTLINE = (20, 16, 24, 255)

def rect(img, x0, y0, x1, y1, col):
    for y in range(max(0, y0), min(img.size[1], y1 + 1)):
        for x in range(max(0, x0), min(img.size[0], x1 + 1)):
            img.putpixel((x, y), col)

def outline(img):
    out = img.copy(); px = img.load(); w, h = img.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                        out.putpixel((x, y), OUTLINE); break
    return out

def sheet(name, size, upright, dented=None):
    """upright(img, dent) draws it standing, grip at the bottom middle.
    The lying frames are the same drawing turned on its side."""
    frames = []
    for dent in (False, True):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        upright(img, dent and dented)
        frames.append(img)
    def lying(img):
        # Turn it on its side and drop it to the bottom of the frame.
        turned = img.rotate(90, expand=False)
        box = turned.getbbox() or (0, 0, size, size)
        flat = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        flat.paste(turned.crop(box), ((size - (box[2] - box[0])) // 2, size - 1 - (box[3] - box[1])))
        return flat
    out = Image.new("RGBA", (size * 4, size), (0, 0, 0, 0))
    for i, img in enumerate([lying(frames[0]), frames[0], frames[1], lying(frames[1])]):
        out.paste(outline(img), (i * size, 0))
    out.save(f"{OUT}/{name}.png")

# Lead pipe: 32 px of dull grey steel, threaded caps on both ends, rust.
STEEL = (120, 124, 132, 255); STEEL_L = (178, 182, 190, 255); STEEL_D = (72, 74, 82, 255)
RUST = (140, 80, 45, 255)
def pipe(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    for y in range(bottom - 31, bottom + 1):
        bend = 1 if dent and bottom - 22 < y < bottom - 10 else 0
        rect(img, cx - 1 + bend, y, cx + 1 + bend, y, STEEL)
        img.putpixel((cx - 1 + bend, y), STEEL_L)
        img.putpixel((cx + 1 + bend, y), STEEL_D)
    for y in (bottom - 31, bottom - 30, bottom - 1, bottom):
        rect(img, cx - 2, y, cx + 2, y, STEEL_D)
    for y in (bottom - 19, bottom - 12):
        img.putpixel((cx, y), RUST)

# Kendo stick (shinai): bamboo with dark joints, a white wrapped handle,
# a leather tip and a red cord.
BAMBOO = (214, 186, 120, 255); BAMBOO_D = (160, 128, 70, 255); BAMBOO_L = (240, 220, 165, 255)
WRAP = (235, 232, 220, 255); WRAP_D = (180, 175, 165, 255); CORD = (190, 40, 40, 255); TIP = (110, 70, 40, 255)
def kendo(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    top = bottom - 39
    for y in range(top, bottom + 1):
        x = cx + (1 if dent and y < top + 12 else 0)  # Splintered and bent near the tip.
        if y > bottom - 9:
            rect(img, x - 1, y, x + 1, y, WRAP if y % 2 else WRAP_D)
        else:
            rect(img, x - 1, y, x, y, BAMBOO)
            img.putpixel((x - 1, y), BAMBOO_L)
            if (y - top) % 8 == 0:
                rect(img, x - 1, y, x, y, BAMBOO_D)
    rect(img, cx - 2, bottom - 9, cx + 2, bottom - 9, TIP)   # guard
    rect(img, cx - 1, top, cx + 1, top + 2, TIP)              # leather tip
    for y in range(top + 3, bottom - 9, 5):
        img.putpixel((cx + 1, y), CORD)

# Trash can: ridged galvanized steel with a lid and handles.
CAN = (150, 156, 164, 255); CAN_L = (196, 202, 210, 255); CAN_D = (96, 100, 108, 255)
def trash_can(img, dent):
    bottom = img.size[1] - 2; cx = img.size[0] // 2
    for y in range(bottom - 17, bottom + 1):
        half = 6 if y > bottom - 15 else 7
        rect(img, cx - half, y, cx + half - 1, y, CAN)
        img.putpixel((cx - half, y), CAN_L)
        img.putpixel((cx + half - 1, y), CAN_D)
        if (bottom - y) % 4 == 2:
            rect(img, cx - half + 1, y, cx + half - 2, y, CAN_D)
    rect(img, cx - 8, bottom - 19, cx + 7, bottom - 18, CAN_L)    # lid
    rect(img, cx - 2, bottom - 21, cx + 1, bottom - 20, CAN_D)    # lid handle
    for x in (cx - 8, cx + 7):
        img.putpixel((x, bottom - 12), CAN_D)                     # side handles
    if dent:
        rect(img, cx - 2, bottom - 11, cx + 1, bottom - 7, CAN_D)
        rect(img, cx - 1, bottom - 10, cx, bottom - 8, (70, 74, 80, 255))

# Fire extinguisher: red cylinder, silver valve, black hose and nozzle.
RED = (200, 34, 34, 255); RED_L = (240, 90, 80, 255); RED_D = (130, 20, 24, 255)
SILVER = (200, 204, 212, 255); BLACK = (30, 30, 34, 255)
def extinguisher(img, dent):
    bottom = img.size[1] - 2; cx = img.size[0] // 2
    for y in range(bottom - 16, bottom + 1):
        rect(img, cx - 3, y, cx + 2, y, RED)
        img.putpixel((cx - 3, y), RED_L)
        img.putpixel((cx + 2, y), RED_D)
    rect(img, cx - 2, bottom - 17, cx + 1, bottom - 17, RED)       # rounded shoulder
    rect(img, cx - 1, bottom - 20, cx, bottom - 18, SILVER)         # valve
    rect(img, cx - 3, bottom - 21, cx + 2, bottom - 21, SILVER)     # handle
    for y in range(bottom - 19, bottom - 8):
        img.putpixel((cx + 3, y), BLACK)                            # hose
    rect(img, cx + 3, bottom - 9, cx + 4, bottom - 7, BLACK)        # nozzle
    rect(img, cx - 2, bottom - 11, cx + 1, bottom - 8, (235, 230, 220, 255))  # label
    if dent:
        rect(img, cx - 3, bottom - 5, cx - 2, bottom - 3, RED_D)

sheet("item_pipe", 36, pipe, True)
sheet("item_kendo", 44, kendo, True)
sheet("item_trash_can", 24, trash_can, True)
sheet("item_extinguisher", 24, extinguisher, True)

# Staple gun (Staple Gun match): a chunky yellow-and-black hand tool, the
# grip at the bottom, the business end at the top.
YELLOW = (230, 190, 40, 255); YELLOW_D = (170, 130, 20, 255); YELLOW_L = (255, 230, 120, 255)
def staple_gun(img, dent):
    bottom = img.size[1] - 2; cx = img.size[0] // 2
    rect(img, cx - 1, bottom - 7, cx + 1, bottom, BLACK)                # grip
    rect(img, cx - 4, bottom - 15, cx + 3, bottom - 8, YELLOW)          # body
    rect(img, cx - 4, bottom - 15, cx + 3, bottom - 15, YELLOW_L)
    rect(img, cx - 4, bottom - 9, cx + 3, bottom - 8, YELLOW_D)
    rect(img, cx - 5, bottom - 17, cx + 4, bottom - 16, BLACK)          # head
    rect(img, cx + 2, bottom - 7, cx + 3, bottom - 4, BLACK)            # trigger lever
    img.putpixel((cx - 3, bottom - 12), SILVER)
    img.putpixel((cx + 1, bottom - 12), SILVER)
    if dent:
        rect(img, cx - 4, bottom - 12, cx - 3, bottom - 10, YELLOW_D)

# Barbed wire: dark grey wire with silver barbs, wound round whatever it's on.
WIRE = (70, 72, 78, 255); BARB = (205, 208, 215, 255)
def wound(img, x0, x1, top, bottom):
    for y in range(top, bottom + 1, 3):
        rect(img, x0, y, x1, y, WIRE)
        img.putpixel((x0 - 1, y), BARB)
        img.putpixel((x1 + 1, y + 1 if y + 1 <= bottom else y), BARB)

# Barbed wire bat: a wooden baseball bat, thicker at the top, wrapped in wire.
WOOD = (196, 150, 92, 255); WOOD_D = (140, 98, 52, 255); WOOD_L = (226, 190, 130, 255)
def barbed_bat(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    top = bottom - 34
    for y in range(top, bottom + 1):
        half = 2 if y < top + 16 else 1
        if y > bottom - 3:
            half = 2  # knob
        x = cx + (1 if dent and y < top + 10 else 0)
        rect(img, x - half, y, x + half - 1, y, WOOD)
        img.putpixel((x - half, y), WOOD_L)
        img.putpixel((x + half - 1, y), WOOD_D)
    rect(img, cx - 1, bottom - 8, cx, bottom - 3, (40, 30, 30, 255))  # tape on the handle
    wound(img, cx - 2, cx + 1, top + 1, top + 17)

# Barbed wire board: a plank of wood wrapped in wire.
def barbed_board(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    top = bottom - 38
    for y in range(top, bottom + 1):
        x0, x1 = cx - 3, cx + 2
        if dent and y < top + 8:
            x1 -= 1  # split at the end
        rect(img, x0, y, x1, y, WOOD_D if (y - top) % 9 == 0 else WOOD)
        img.putpixel((x0, y), WOOD_L)
    wound(img, cx - 3, cx + 2, top + 2, bottom - 8)

sheet("item_staple_gun", 24, staple_gun, True)
sheet("item_barbed_bat", 40, barbed_bat, True)
sheet("item_barbed_board", 44, barbed_board, True)

# The managers' weapons (scripts/manager.gd slides them into the ring).
# Mortimer Gloom's urn: a gold urn with a lid, held by its base.
GOLD = (230, 190, 70, 255); GOLD_L = (255, 230, 140, 255); GOLD_D = (160, 120, 30, 255)
def urn(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    widths = [2, 2, 3, 4, 4, 4, 3, 2, 1, 2, 2, 1]  # Base up to the lid.
    for k, half in enumerate(widths):
        y = bottom - k
        if dent and k in (4, 5):
            half -= 1
        rect(img, cx - half, y, cx + half - 1, y, GOLD)
        img.putpixel((cx - half, y), GOLD_L)
        img.putpixel((cx + half - 1, y), GOLD_D)
    img.putpixel((cx, bottom - len(widths)), GOLD_D)  # The knob on the lid.

# Lenny Loud's megaphone: a white cone with a red rim, handle at the bottom.
WHITE = (235, 235, 240, 255); WHITE_D = (180, 180, 190, 255); RED = (200, 40, 40, 255)
def megaphone(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    rect(img, cx - 1, bottom - 3, cx, bottom, BLACK)  # Handle.
    for k in range(14):
        y = bottom - 4 - k
        half = 1 + k // 3
        if dent and k > 9:
            half -= 1
        rect(img, cx - half, y, cx + half - 1, y, RED if k >= 12 else WHITE)
        img.putpixel((cx + half - 1, y), WHITE_D if k < 12 else RED)

# Mr. Asama's cane: black, with a curved handle at the top and a silver tip.
CANE = (34, 30, 28, 255)
def cane(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    for y in range(bottom - 30, bottom + 1):
        x = cx + (1 if dent and bottom - 20 < y < bottom - 12 else 0)
        img.putpixel((x, y), CANE)
    rect(img, cx - 4, bottom - 32, cx, bottom - 31, CANE)  # The crook.
    img.putpixel((cx - 4, bottom - 30), CANE)
    img.putpixel((cx, bottom), SILVER)

# A sledgehammer: a long wooden handle and a steel head.
def sledgehammer(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    for y in range(bottom - 32, bottom + 1):
        rect(img, cx - 1, y, cx, y, WOOD)
        img.putpixel((cx - 1, y), WOOD_L)
    top = bottom - 38
    rect(img, cx - 5, top, cx + 4, top + 6, STEEL)
    rect(img, cx - 5, top, cx + 4, top, STEEL_L)
    rect(img, cx - 5, top + 6, cx + 4, top + 6, STEEL_D)
    if dent:
        rect(img, cx + 3, top + 1, cx + 4, top + 2, STEEL_D)

sheet("item_urn", 20, urn, True)
sheet("item_megaphone", 24, megaphone, True)
sheet("item_cane", 36, cane, True)
sheet("item_sledgehammer", 44, sledgehammer, True)

# A bag of thumbtacks: a clear plastic bag full of silver tacks, a red
# twist-tie at the neck (where it's held). Dented: torn, a few missing.
BAG = (200, 215, 230, 150); BAG_L = (235, 242, 250, 200); TIE = (200, 40, 40, 255)
TACK = (205, 210, 220, 255); TACK_L = (250, 252, 255, 255); TACK_D = (120, 124, 136, 255)
def thumbtacks(img, dent):
    cx = img.size[0] // 2; bottom = img.size[1] - 2
    rect(img, cx - 1, bottom - 1, cx, bottom, BAG_L)        # The scrunched neck...
    rect(img, cx - 2, bottom - 2, cx + 1, bottom - 2, TIE)  # ...and the tie.
    widths = [2, 3, 4, 5, 5, 5, 5, 5, 4]
    for k, half in enumerate(widths):
        y = bottom - 3 - k
        rect(img, cx - half, y, cx + half - 1, y, BAG)
        img.putpixel((cx - half, y), BAG_L)
    for k, (x, y) in enumerate([(-3, 4), (0, 5), (2, 4), (-1, 7), (1, 8), (3, 7), (-4, 8), (-2, 10), (2, 10), (0, 11)]):
        if dent and k % 3 == 0:
            continue
        px, py = cx + x, bottom - y
        img.putpixel((px, py), TACK_L if k % 2 else TACK)
        img.putpixel((px, py + 1), TACK_D)
    if dent:
        rect(img, cx + 3, bottom - 11, cx + 4, bottom - 9, (0, 0, 0, 0))  # The tear.

sheet("item_thumbtacks", 16, thumbtacks, True)

# Spilled thumbtacks, seen from above (they lie flat on the mat): two
# frames, 0 a fresh spill and 1 once most are stuck in someone's back.
def tacks_spill(name, w, h):
    import random
    rnd = random.Random(7)
    out = Image.new("RGBA", (w * 2, h), (0, 0, 0, 0))
    spots = []
    while len(spots) < 70:
        x, y = rnd.uniform(-1, 1), rnd.uniform(-1, 1)
        if x * x + y * y <= 1.0:  # An oval heap, thicker in the middle.
            spots.append((int(w / 2 + x * (w / 2 - 2)), int(h / 2 + y * (h / 2 - 2))))
    for f in (0, 1):
        for k, (x, y) in enumerate(spots):
            if f == 1 and k % 3:
                continue
            px = f * w + x
            # A round head with a glint (some brass ones), and its shadow
            # (dark, so they show up on a white canvas).
            out.putpixel((px, y), TACK_L if k % 4 == 0 else (GOLD if k % 5 == 0 else TACK))
            if x + 1 < w:
                out.putpixel((px + 1, y), TACK_D)
            if y + 1 < h:
                out.putpixel((px, y + 1), OUTLINE)
    out.save(f"{OUT}/{name}.png")

tacks_spill("item_tacks", 44, 28)
