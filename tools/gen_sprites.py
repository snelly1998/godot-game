# Optional: regenerate the placeholder art. Needs Python 3 + Pillow (pip install pillow).
# Run from the project folder:  python3 tools/gen_sprites.py art
# Generates placeholder pixel-art sprite sheets for the wrestlers + a crowd strip.
import sys, math, random
from PIL import Image
OUT = sys.argv[1]
S = 48
SKIN = (232, 176, 132, 255); SKIN_D = (186, 128, 92, 255)
HAIR = (60, 40, 30, 255); OUTLINE = (20, 16, 24, 255)

def disc(img, cx, cy, r, col):
    for y in range(int(cy - r) - 1, int(cy + r) + 2):
        for x in range(int(cx - r) - 1, int(cx + r) + 2):
            if 0 <= x < S and 0 <= y < S and (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                img.putpixel((x, y), col)

def seg(img, a, b, w, col):
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 2) + 1
    for i in range(n + 1):
        t = i / n
        disc(img, a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, w / 2.0, col)

def outline(img):
    out = img.copy(); px = img.load()
    for y in range(S):
        for x in range(S):
            if px[x, y][3] == 0:
                for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < S and 0 <= ny < S and px[nx, ny][3] > 0:
                        out.putpixel((x, y), OUTLINE); break
    return out

BASE = dict(
    head=(25, 10), neck=(24, 17), hip=(24, 30),
    bsh=(22, 19), bel=(19, 25), bha=(21, 30),
    fsh=(26, 19), fel=(30, 24), fha=(31, 18),
    bhip=(23, 31), bkn=(20, 38), bft=(19, 45),
    fhip=(25, 31), fkn=(28, 38), fft=(29, 45),
)
def P(**kw):
    d = dict(BASE); d.update(kw); return d  # Extra keys: eye=(dx, dy) or None, hair="top"/"right".
POSES = [
    ("idle",      P()),
    ("walk_a",    P(bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    ("walk_b",    P(bkn=(23, 38), bft=(23, 45), fkn=(25, 38), fft=(25, 45))),
    ("run",       P(head=(29, 11), neck=(27, 18), hip=(23, 30), bsh=(25, 20), bel=(19, 24), bha=(15, 22),
                    fsh=(28, 19), fel=(32, 25), fha=(36, 21), bkn=(17, 36), bft=(11, 40), fkn=(31, 36), fft=(30, 45))),
    ("air",       P(bkn=(19, 35), bft=(20, 41), fkn=(29, 34), fft=(28, 41), fel=(31, 15), fha=(32, 9), bel=(18, 14), bha=(17, 8))),
    ("jab",       P(fel=(34, 18), fha=(42, 18))),
    ("lariat",    P(head=(28, 11), neck=(27, 18), fsh=(29, 19), fel=(37, 19), fha=(46, 18), bel=(19, 22), bha=(15, 20))),
    ("uppercut",  P(fel=(30, 12), fha=(30, 3), head=(24, 10), bkn=(21, 38), fkn=(28, 37))),
    ("kick",      P(head=(10, 24), neck=(15, 26), hip=(26, 30), bsh=(16, 26), bel=(12, 31), bha=(9, 35), fsh=(17, 25),
                    fel=(13, 20), fha=(10, 16), bhip=(26, 30), bkn=(35, 28), bft=(45, 27), fhip=(26, 31), fkn=(35, 32), fft=(45, 32))),
    ("elbow_drop",P(head=(38, 33), neck=(32, 35), hip=(16, 35), bsh=(31, 34), bel=(31, 39), bha=(36, 40), fsh=(32, 36),
                    fel=(30, 43), fha=(36, 44), bhip=(16, 35), bkn=(9, 33), bft=(3, 35), fhip=(16, 36), fkn=(9, 38), fft=(3, 39))),
    ("grab",      P(fel=(32, 23), fha=(38, 22), bel=(29, 26), bha=(36, 26), head=(27, 11), neck=(26, 18))),
    ("hurt",      P(head=(19, 12), neck=(21, 18), hip=(25, 30), fel=(30, 14), fha=(33, 9), bel=(16, 17), bha=(13, 12), fkn=(29, 38), fft=(32, 45))),
    ("block",     P(fel=(31, 20), fha=(27, 13), bel=(29, 22), bha=(29, 13))),
    ("dizzy",     P(head=(27, 14), neck=(25, 20), fel=(28, 27), fha=(27, 33), bel=(21, 27), bha=(21, 33), bkn=(23, 38), fkn=(26, 38))),
    ("knee",      P(fkn=(32, 26), fft=(30, 34), bkn=(21, 38), bft=(18, 45), fel=(30, 14), fha=(31, 7), bel=(18, 14), bha=(17, 7))),
    # Knockdowns. Head points the way the wrestler "faces".
    ("bounce",    P(head=(37, 31), neck=(31, 34), hip=(17, 35), bsh=(30, 33), bel=(31, 27), bha=(34, 22), fsh=(31, 34),
                    fel=(35, 29), fha=(39, 26), bhip=(17, 35), bkn=(10, 30), bft=(5, 25), fhip=(17, 36), fkn=(9, 34), fft=(3, 31),
                    eye=(0, -3), hair="right")),
    ("lie_up",    P(head=(38, 41), neck=(31, 43), hip=(17, 43), bsh=(30, 42), bel=(25, 40), bha=(21, 40), fsh=(31, 43),
                    fel=(34, 39), fha=(37, 36), bhip=(17, 43), bkn=(10, 42), bft=(3, 42), fhip=(17, 44), fkn=(10, 44), fft=(3, 45),
                    eye=(0, -3), hair="right")),
    ("lie_down",  P(head=(38, 42), neck=(31, 43), hip=(17, 43), bsh=(30, 42), bel=(28, 46), bha=(33, 46), fsh=(31, 43),
                    fel=(37, 45), fha=(43, 45), bhip=(17, 43), bkn=(10, 43), bft=(3, 41), fhip=(17, 44), fkn=(10, 45), fft=(3, 44),
                    eye=None, hair="top")),
    ("getup",     P(head=(28, 21), neck=(26, 27), hip=(22, 38), bsh=(24, 28), bel=(21, 34), bha=(22, 39), fsh=(27, 28),
                    fel=(30, 34), fha=(29, 38), bhip=(21, 38), bkn=(16, 45), bft=(9, 46), fhip=(23, 38), fkn=(29, 39), fft=(29, 46))),
    # Throws, from the thrower's side.
    ("clinch",    P(head=(27, 12), neck=(26, 19), hip=(23, 31), fsh=(28, 20), fel=(33, 25), fha=(38, 22), bsh=(25, 20),
                    bel=(30, 27), bha=(37, 25), bkn=(19, 38), bft=(17, 45), fkn=(29, 38), fft=(31, 45))),
    ("suplex_lift", P(head=(18, 13), neck=(20, 20), hip=(25, 32), fsh=(21, 21), fel=(22, 12), fha=(25, 4), bsh=(19, 21),
                    bel=(19, 12), bha=(21, 4), bhip=(24, 32), bkn=(22, 39), bft=(19, 45), fhip=(26, 32), fkn=(30, 39), fft=(31, 45))),
    ("bridge",    P(head=(9, 40), neck=(14, 34), hip=(26, 29), fsh=(15, 33), fel=(10, 37), fha=(5, 42), bsh=(16, 33),
                    bel=(11, 31), bha=(6, 35), bhip=(25, 29), bkn=(31, 35), bft=(33, 45), fhip=(27, 30), fkn=(34, 36), fft=(37, 45),
                    eye=(-2, 1), hair="none")),
    ("press_up",  P(head=(24, 11), fel=(29, 10), fha=(30, 2), bel=(20, 10), bha=(19, 2),
                    bkn=(20, 38), bft=(17, 45), fkn=(28, 38), fft=(31, 45))),
    ("press_throw", P(head=(30, 13), neck=(28, 19), hip=(23, 31), fsh=(29, 20), fel=(36, 20), fha=(43, 23), bsh=(27, 20),
                    bel=(34, 22), bha=(41, 26), bkn=(18, 39), bft=(14, 45), fkn=(30, 38), fft=(33, 45))),
    ("headlock",  P(head=(30, 17), neck=(28, 22), hip=(21, 31), fsh=(29, 22), fel=(35, 20), fha=(38, 26), bsh=(27, 23),
                    bel=(33, 27), bha=(37, 28), bkn=(18, 38), bft=(16, 45), fkn=(26, 38), fft=(28, 45))),
    ("ddt_fall",  P(head=(11, 27), neck=(15, 32), hip=(22, 42), fsh=(16, 33), fel=(24, 32), fha=(31, 34), bsh=(15, 33),
                    bel=(23, 35), bha=(30, 37), bhip=(22, 42), bkn=(30, 40), bft=(37, 45), fhip=(23, 43), fkn=(32, 42), fft=(40, 46))),
    ("toss",      P(head=(29, 13), neck=(27, 19), hip=(23, 31), fsh=(28, 20), fel=(34, 14), fha=(39, 9), bsh=(26, 20),
                    bel=(32, 16), bha=(37, 12), bkn=(19, 38), bft=(15, 45), fkn=(28, 38), fft=(31, 45))),
    ("whip",      P(head=(21, 11), neck=(22, 18), hip=(25, 31), fsh=(24, 19), fel=(33, 19), fha=(42, 20), bsh=(21, 19),
                    bel=(17, 24), bha=(15, 29), bkn=(21, 38), bft=(18, 45), fkn=(30, 38), fft=(34, 45))),
    # The wrestler being thrown: stiff and straight, so it reads well spinning.
    ("carried",   P(head=(24, 9), neck=(24, 16), hip=(24, 31), fsh=(26, 18), fel=(27, 25), fha=(27, 31), bsh=(22, 18),
                    bel=(21, 25), bha=(21, 31), bhip=(23, 31), bkn=(23, 38), bft=(23, 45), fhip=(25, 31), fkn=(25, 38), fft=(25, 45))),
    # Directional strikes.
    ("big_boot",  P(head=(21, 11), neck=(22, 18), hip=(23, 31), bsh=(20, 19), bel=(16, 24), bha=(13, 28), fsh=(24, 19),
                    fel=(28, 24), fha=(29, 30), bhip=(22, 31), bkn=(21, 38), bft=(20, 45), fhip=(25, 31), fkn=(34, 26), fft=(43, 21))),
    ("headbutt",  P(head=(30, 8), neck=(27, 15), hip=(23, 30), bsh=(25, 17), bel=(19, 23), bha=(16, 28), fsh=(28, 17),
                    fel=(29, 24), fha=(26, 29))),
    ("leg_sweep", P(head=(27, 20), neck=(24, 26), hip=(20, 36), bsh=(22, 27), bel=(18, 33), bha=(16, 39), fsh=(25, 27),
                    fel=(29, 32), fha=(28, 38), bhip=(19, 37), bkn=(13, 40), bft=(12, 45), fhip=(21, 37), fkn=(31, 42), fft=(42, 44))),
    ("stomp",     P(head=(23, 10), fel=(31, 16), fha=(32, 10), bel=(17, 16), bha=(16, 10),
                    bkn=(20, 38), bft=(18, 45), fhip=(25, 31), fkn=(32, 34), fft=(35, 45))),
    ("leg_drop",  P(head=(15, 11), neck=(16, 18), hip=(18, 30), bsh=(15, 19), bel=(10, 22), bha=(6, 24), fsh=(17, 19),
                    fel=(12, 24), fha=(8, 28), bhip=(18, 31), bkn=(28, 33), bft=(39, 33), fhip=(19, 31), fkn=(29, 31), fft=(40, 31))),
    # Weapons and ladders.
    ("chair_swing", P(head=(24, 11), fsh=(26, 19), fel=(31, 13), fha=(37, 9), bsh=(23, 19), bel=(28, 12), bha=(35, 8),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    ("climb",     P(head=(24, 10), fel=(29, 13), fha=(30, 6), bel=(19, 18), bha=(19, 12),
                    bkn=(20, 36), bft=(20, 42), fkn=(28, 33), fft=(28, 40), eye=None)),
]

def draw(pose, trunks, boots, mask):
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    p = pose
    tr_d = tuple(int(c * 0.7) for c in trunks[:3]) + (255,)
    # Back limbs (darker), torso, front limbs.
    seg(img, p["bsh"], p["bel"], 4, SKIN_D); seg(img, p["bel"], p["bha"], 4, SKIN_D)
    seg(img, p["bhip"], p["bkn"], 5, SKIN_D); seg(img, p["bkn"], p["bft"], 5, SKIN_D); seg(img, ((p["bkn"][0]+p["bft"][0])/2, (p["bkn"][1]+p["bft"][1])/2), p["bft"], 5, boots)
    seg(img, p["neck"], p["hip"], 10, SKIN)
    # trunks: lower part of torso + top of legs
    hx, hy = p["hip"]; nx, ny = p["neck"]
    L = math.hypot(nx - hx, ny - hy) or 1.0
    seg(img, (hx + (nx - hx) * 3 / L, hy + (ny - hy) * 3 / L), (hx, hy), 10, trunks)
    seg(img, p["bhip"], (p["bhip"][0] + (p["bkn"][0] - p["bhip"][0]) * 0.3, p["bhip"][1] + (p["bkn"][1] - p["bhip"][1]) * 0.3), 5, tr_d)
    seg(img, p["fhip"], p["fkn"], 5, SKIN); seg(img, p["fkn"], p["fft"], 5, SKIN); seg(img, ((p["fkn"][0]+p["fft"][0])/2, (p["fkn"][1]+p["fft"][1])/2), p["fft"], 5, boots)
    seg(img, p["fhip"], (p["fhip"][0] + (p["fkn"][0] - p["fhip"][0]) * 0.3, p["fhip"][1] + (p["fkn"][1] - p["fhip"][1]) * 0.3), 5, trunks)
    disc(img, p["head"][0], p["head"][1], 4.6, mask if mask else SKIN)
    hx, hy = p["head"]
    eye = p.get("eye", (2, -1))
    if mask:  # luchador mask: eye holes
        if eye:
            img.putpixel((int(hx + eye[0]), int(hy + eye[1])), (255, 255, 255, 255))
            img.putpixel((int(hx + eye[0] + 1), int(hy + eye[1])), (255, 255, 255, 255))
    else:
        hair = p.get("hair", "top")
        cells = [(dx, dy) for dx in range(-4, 3) for dy in (-4, -3)] if hair == "top" else \
                [(dx, dy) for dx in (3, 4) for dy in range(-3, 4)] if hair == "right" else []
        for dx, dy in cells:
            x, y = int(hx + dx), int(hy + dy)
            if 0 <= x < S and 0 <= y < S and img.getpixel((x, y))[3]: img.putpixel((x, y), HAIR)
        if eye:
            img.putpixel((int(hx + eye[0]), int(hy + eye[1])), OUTLINE)
    seg(img, p["fsh"], p["fel"], 4, SKIN); seg(img, p["fel"], p["fha"], 4, SKIN)
    return outline(img)

def sheet(name, trunks, boots, mask=None):
    out = Image.new("RGBA", (S * len(POSES), S), (0, 0, 0, 0))
    for i, (_, pose) in enumerate(POSES):
        out.paste(draw(pose, trunks, boots, mask), (i * S, 0))
    out.save(f"{OUT}/{name}.png")

sheet("wrestler_p1", (60, 120, 230, 255), (30, 40, 70, 255))
sheet("wrestler_p2", (220, 50, 50, 255), (60, 20, 20, 255), mask=(200, 40, 60, 255))
# Training punching bag: canvas-brown trunks, a blank sackcloth hood.
sheet("wrestler_bag", (150, 120, 80, 255), (90, 70, 50, 255), mask=(205, 185, 140, 255))
print("poses:", ", ".join(f"{i}={n}" for i, (n, _) in enumerate(POSES)))

# Crowd: a strip of little pixel fans (heads and shoulders).
random.seed(7)
W, H = 256, 40
crowd = Image.new("RGBA", (W, H), (0, 0, 0, 0))
x = 2
while x < W - 10:
    shirt = random.choice([(200,60,60),(60,90,200),(230,200,60),(60,160,90),(150,80,180),(230,230,230),(40,40,50),(230,120,40)])
    skin = random.choice([(232,176,132),(190,130,90),(140,90,60),(250,210,170)])
    by = random.randint(6, 12)
    for yy in range(by + 9, H):
        for xx in range(x, x + 10):
            crowd.putpixel((xx, yy), shirt + (255,))
    for yy in range(by, by + 9):
        for xx in range(x + 2, x + 8):
            crowd.putpixel((xx, yy), skin + (255,))
    if random.random() < 0.3:  # arm raised
        for yy in range(by - 6, by + 9):
            crowd.putpixel((x + 9, yy), skin + (255,)); crowd.putpixel((x + 10 if x + 10 < W else x + 9, yy), skin + (255,))
    x += random.randint(9, 12)
crowd.save(f"{OUT}/crowd.png")


# Items: steel chair, table, ladder. Each sheet is 2 frames: whole, then broken.
def item_outline(img):
    out = img.copy(); px = img.load(); w, h = img.size
    for y in range(h):
        for x in range(w):
            if px[x, y][3] == 0:
                for dx, dy in ((1,0),(-1,0),(0,1),(0,-1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and px[nx, ny][3] > 0:
                        out.putpixel((x, y), OUTLINE); break
    return out

def rect(img, x0, y0, x1, y1, col):
    for y in range(max(0, y0), min(img.size[1], y1 + 1)):
        for x in range(max(0, x0), min(img.size[0], x1 + 1)):
            img.putpixel((x, y), col)

def line(img, a, b, col):
    n = int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))) + 1
    for i in range(n + 1):
        t = i / n
        x, y = int(round(a[0] + (b[0] - a[0]) * t)), int(round(a[1] + (b[1] - a[1]) * t))
        if 0 <= x < img.size[0] and 0 <= y < img.size[1]:
            img.putpixel((x, y), col)

STEEL = (170, 175, 185, 255); STEEL_D = (110, 115, 125, 255)
WOOD = (150, 100, 60, 255); WOOD_D = (100, 65, 40, 255)
YELLOW = (230, 190, 40, 255); YELLOW_D = (170, 130, 20, 255)

def item_sheet(name, w, h, draw_whole, draw_broken):
    sheet = Image.new("RGBA", (w * 2, h), (0, 0, 0, 0))
    for i, fn in enumerate((draw_whole, draw_broken)):
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        fn(img)
        sheet.paste(item_outline(img), (i * w, 0))
    sheet.save(f"{OUT}/{name}.png")

def chair(img):  # Side view, facing right: backrest on the left.
    rect(img, 2, 1, 4, 10, STEEL); rect(img, 2, 10, 12, 11, STEEL)  # back + seat
    line(img, (3, 11), (2, 17), STEEL_D); line(img, (11, 11), (12, 17), STEEL_D)
    line(img, (4, 11), (10, 17), STEEL_D)  # cross brace
def chair_bent(img):
    line(img, (2, 6), (6, 12), STEEL); line(img, (3, 6), (7, 12), STEEL)
    rect(img, 6, 12, 12, 13, STEEL)
    line(img, (6, 13), (4, 17), STEEL_D); line(img, (12, 13), (13, 17), STEEL_D)
def table(img):
    rect(img, 1, 3, 38, 5, WOOD); rect(img, 1, 6, 38, 6, WOOD_D)
    for x in (4, 35):
        line(img, (x, 7), (x, 15), STEEL_D)
def table_broken(img):
    line(img, (1, 14), (17, 9), WOOD); line(img, (1, 15), (17, 10), WOOD_D)
    line(img, (22, 10), (38, 14), WOOD); line(img, (22, 11), (38, 15), WOOD_D)
    line(img, (19, 12), (20, 13), WOOD_D)
def ladder(img):
    for x in (2, 15):
        rect(img, x, 0, x + 1, 79, YELLOW)
    for y in range(4, 79, 8):
        rect(img, 4, y, 14, y + 1, YELLOW_D)

item_sheet("item_chair", 14, 18, chair, chair_bent)
item_sheet("item_table", 40, 16, table, table_broken)
item_sheet("item_ladder", 18, 80, ladder, ladder)
