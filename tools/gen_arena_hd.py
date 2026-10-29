# Realistic pixel art for the arena: the crowd strip, the ring canvas and the
# apron skirt. Needs Python 3 + Pillow + numpy.  python3 tools/gen_arena_hd.py art
import sys, math, random
import numpy as np
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "art"
OUTLINE = (20, 16, 24)


def tones(c):
    c = np.array(c, float)
    return [tuple(int(v) for v in np.clip(x, 0, 255)) for x in
            (c ** 1.3 / 255 ** 0.3 * 0.45, c ** 1.12 / 255 ** 0.12 * 0.7, c, c + (255 - c) * 0.22)]


def put(px, w, h, x, y, col):
    if 0 <= x < w and 0 <= y < h:
        px[x, y] = col + (255,)


def ellipse_shaded(px, w, h, cx, cy, rx, ry, col, light=(-0.55, -0.7)):
    t = tones(col)
    for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            u, v = (x + 0.5 - cx) / rx, (y + 0.5 - cy) / ry
            q = u * u + v * v
            if q <= 1:
                nz = math.sqrt(1 - q)
                lam = max(0.0, -u * light[0] * -1 * -1 + 0) if False else max(0.0, u * light[0] + v * light[1] + nz * 0.45)
                band = 0 if lam < 0.2 else 1 if lam < 0.45 else 2 if lam < 0.8 else 3
                put(px, w, h, x, y, t[band])


# --- The crowd: a strip of fans from the chest up, two rows deep. -----------
SKINS = [(236, 186, 150), (214, 160, 120), (180, 124, 88), (140, 94, 64), (98, 66, 46), (248, 210, 176)]
HAIRS = [(30, 24, 22), (60, 42, 30), (110, 76, 46), (200, 160, 90), (150, 60, 30), (90, 90, 96), (230, 220, 200)]
SHIRTS = [(200, 50, 56), (50, 84, 190), (232, 200, 64), (50, 150, 84), (140, 70, 170), (230, 230, 230),
          (36, 36, 44), (230, 120, 40), (90, 160, 210), (180, 30, 90)]


def fan(img, x, base_y, rng):
    px = img.load(); w, h = img.size
    skin = rng.choice(SKINS); hair = rng.choice(HAIRS); shirt = rng.choice(SHIRTS)
    head_y = base_y + rng.randint(-2, 2)
    # Shoulders and chest: sloped shoulders, lit from the upper left.
    st = tones(shirt)
    sw = rng.randint(10, 12)
    for yy in range(head_y + 6, min(h, head_y + 30)):
        for xx in range(x - sw, x + sw + 1):
            d = (xx - x) / sw
            top = head_y + 6 + int(7 * d * d)
            if yy < top:
                continue
            band = 3 if d < -0.5 and yy < top + 3 else 2 if d < 0.3 else 1 if d < 0.8 else 0
            if abs(d) > 0.72 and yy > top + 4:   # Arms down the sides.
                band = max(0, band - 1)
            put(px, w, h, xx, yy, st[band])
    pose = rng.random()
    sk = tones(skin)
    if pose < 0.35:  # Arms folded across the chest.
        for yy in range(head_y + 18, head_y + 22):
            for xx in range(x - sw + 2, x + sw - 1):
                put(px, w, h, xx, yy, sk[2 if yy < head_y + 20 else 1])
    elif pose < 0.55:  # Clapping: hands together in front.
        for yy in range(head_y + 15, head_y + 20):
            for xx in range(x - 2, x + 3):
                put(px, w, h, xx, yy, sk[2 if xx < x + 1 else 1])
    if rng.random() < 0.35:  # A print or a stripe on the shirt.
        pc = rng.choice(SHIRTS)
        for yy in range(head_y + 13, head_y + 17):
            for xx in range(x - 3, x + 3):
                put(px, w, h, xx, yy, tones(pc)[2 if xx < x + 1 else 1])
    # Neck.
    for yy in range(head_y + 4, head_y + 9):
        for xx in range(x - 2, x + 3):
            put(px, w, h, xx, yy, tones(skin)[1 if xx > x else 2])
    # Head.
    ellipse_shaded(px, w, h, x + 0.5, head_y, 4.6, 5.6, skin)
    # Hair: a cap, maybe long down the sides, maybe a cap hat.
    ht = tones(hair)
    kind = rng.random()
    for yy in range(head_y - 7, head_y + 8):
        for xx in range(x - 6, x + 7):
            u, v = (xx + 0.5 - x - 0.5) / 4.9, (yy + 0.5 - head_y) / 5.9
            if u * u + v * v > 1:
                continue
            cap = v < -0.35 + 0.15 * abs(u)
            long_ = kind < 0.3 and abs(u) > 0.62 and v < 0.9
            bald = kind > 0.9
            if (cap and not bald) or long_:
                band = 3 if (u < -0.2 and v < -0.6) else 2 if u < 0.3 else 1
                if (xx * 7 + yy * 3) % 5 == 0:
                    band = max(0, band - 1)
                put(px, w, h, xx, yy, ht[band])
    if rng.random() < 0.12:  # Baseball cap.
        cc = tones(rng.choice(SHIRTS))
        for yy in range(head_y - 6, head_y - 2):
            for xx in range(x - 4, x + 6):
                put(px, w, h, xx, yy, cc[2 if yy < head_y - 4 else 1])
        for xx in range(x - 5, x + 8):
            put(px, w, h, xx, head_y - 2, cc[0])
    # Face: eyes and the shade under the brow (they face the ring, a little down).
    put(px, w, h, x - 1, head_y, (40, 28, 26)); put(px, w, h, x + 2, head_y, (40, 28, 26))
    put(px, w, h, x, head_y + 3, tones(skin)[0])
    put(px, w, h, x + 1, head_y + 3, tones(skin)[0])
    # Arms up, cheering, for some.
    if rng.random() < 0.3:
        side = rng.choice((-1, 1))
        st_ = tones(skin)
        ax = x + side * (sw - 2)
        for yy in range(head_y - 10, head_y + 9):
            for k in range(3):
                put(px, w, h, ax + side * (k - 1) + (1 if yy < head_y - 4 else 0) * side, yy, st_[2 if k == 0 else 1])
        for yy in range(head_y - 13, head_y - 9):
            for k in range(-1, 3):
                put(px, w, h, ax + side * k, yy, st_[2 if k < 1 else 1])


def outline(img):
    a = np.array(img); al = a[..., 3] > 0
    out = a.copy()
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb = np.roll(np.roll(al, dy, 0), dx, 1)
        edge = (~al) & nb
        out[edge] = OUTLINE + (255,)
    return Image.fromarray(out, "RGBA")


def crowd():
    rng = random.Random(7)
    W, H = 512, 80
    back = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    x = 6
    while x < W - 6:
        fan(back, x, 14, rng)
        x += rng.randint(18, 24)
    back = outline(back)
    # Back row in shadow.
    a = np.array(back).astype(float); a[..., :3] *= 0.62
    back = Image.fromarray(a.astype(np.uint8), "RGBA")
    front = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    x = 16
    while x < W - 6:
        fan(front, x, 32, rng)
        x += rng.randint(18, 24)
    out = back
    out.alpha_composite(outline(front))
    # Seat backs along the bottom: the row in front of them.
    a = np.array(out)
    a[66:, :] = (34, 32, 40, 255)
    a[66, :] = (70, 68, 80, 255)
    a[67, :] = (50, 48, 58, 255)
    for sx in range(0, W, 22):
        a[66:, sx] = (24, 22, 28, 255)
    out = Image.fromarray(a, "RGBA")
    out.save(f"{OUT}/crowd.png")


# --- The ring canvas: off-white, a little worn, a band round the edge. ------
def mat():
    rng = np.random.default_rng(3)
    N = 256
    y, x = np.mgrid[0:N, 0:N]
    base = np.array([214, 212, 216], float)
    img = np.ones((N, N, 3)) * base
    weave = ((x % 2) ^ (y % 2)) * 3.0 - 1.5
    img += weave[..., None]
    img += rng.normal(0, 2.2, (N, N))[..., None]
    # Scuffs and old stains, mostly near the middle where everyone works.
    for _ in range(26):
        cx, cy = rng.normal(N / 2, N / 5, 2)
        r = rng.uniform(3, 14)
        d = np.hypot(x - cx, y - cy) / r
        k = np.clip(1 - d, 0, 1) ** 1.5 * rng.uniform(5, 13)
        img -= k[..., None] * np.array([0.9, 1.0, 1.1])
    # A band round the edge, like the ring's tape line.
    e = np.minimum(np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y))
    img[(e >= 6) & (e <= 8)] *= 0.82
    img[e < 3] *= 0.9
    img = np.clip(np.round(img / 3) * 3, 0, 255).astype(np.uint8)
    Image.fromarray(img, "RGB").save(f"{OUT}/ring_mat.png")


# --- The apron skirt: grey cloth with folds (tinted by the venue's color). --
def apron():
    W, H = 256, 48
    y, x = np.mgrid[0:H, 0:W]
    v = 0.78 + 0.16 * np.sin(x / W * math.tau * 22) + 0.06 * np.sin(x / W * math.tau * 61 + 1.3)
    v = np.round(v * 6) / 6
    v[y < 4] = 1.0          # Padded top edge.
    v[y == 4] = 0.55
    v[y > H - 4] *= 0.7     # Hem.
    img = np.clip(v * 230, 0, 255).astype(np.uint8)
    Image.fromarray(np.stack([img] * 3, -1), "RGB").save(f"{OUT}/ring_apron.png")


if __name__ == "__main__":
    crowd(); mat(); apron()
    print("crowd.png ring_mat.png ring_apron.png")
