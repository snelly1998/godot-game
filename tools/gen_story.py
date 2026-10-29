# Optional: regenerate the Story mode sprites. Needs Python 3 + Pillow.
# Run from the project folder:  python3 tools/gen_story.py art
# Street clothes instead of wrestling gear: the hero and the six muggers
# (same frame layout as the wrestlers, see art/README.txt), plus the
# pistol the leader pulls at the end of chapter 1.
import os, sys, math, tempfile
from PIL import Image

OUT = sys.argv[1]
# Borrow the poses and drawing helpers from the wrestler generator. It writes
# its own sheets as it loads, so point it at a scratch folder.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.argv = [sys.argv[0], tempfile.mkdtemp()]
import gen_sprites as g  # noqa: E402

S = g.S


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def dark(col, k=0.7):
    return tuple(int(c * k) for c in col[:3]) + (255,)


def draw(pose, look):
    """One frame: a person in pants, a top and shoes. `look` keys:
    skin, top, sleeves ("long"/"short"/"none"), pants, shoes, hair ("short",
    "slick", "none"), hair_color, hood (color), beanie (color), bandana (color),
    stripe (color down the middle of an open jacket), torso (width).
    For the managers: hair "long" (down past the shoulders) and "curly";
    skirt (color: a skirt or dress over bare legs), checks (a second jacket
    color in a check pattern), sparkle (sequins), glasses (shades), bowler
    (a round hat), thin_mustache, and prop (held in the front hand: "urn",
    "megaphone", "cane")."""
    skin = look.get("skin", g.SKIN)
    skin_d = dark(skin, 0.8)
    top, pants, shoes = look["top"], look["pants"], look.get("shoes", (30, 30, 34, 255))
    top_d, pants_d = dark(top), dark(pants)
    sleeves = look.get("sleeves", "long")
    torso = look.get("torso", 10)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    p = pose

    def arm(sh, el, ha, cloth, bare):
        if sleeves == "long":
            g.seg(img, sh, el, 4, cloth); g.seg(img, el, lerp(el, ha, 0.75), 4, cloth); g.disc(img, ha[0], ha[1], 1.8, bare)
        elif sleeves == "short":
            g.seg(img, sh, el, 4, bare); g.seg(img, el, ha, 4, bare); g.seg(img, sh, lerp(sh, el, 0.5), 4, cloth)
        else:
            g.seg(img, sh, el, 4, bare); g.seg(img, el, ha, 4, bare)

    def leg(hip, kn, ft, cloth):
        g.seg(img, hip, kn, 5, cloth); g.seg(img, kn, ft, 5, cloth)
        g.seg(img, lerp(kn, ft, 0.72), ft, 5, shoes)

    if look.get("hood"):  # The hood hangs behind the head.
        g.disc(img, p["head"][0] - 0.5, p["head"][1] + 0.5, 5.6, look["hood"])
    arm(p["bsh"], p["bel"], p["bha"], top_d, skin_d)
    leg(p["bhip"], p["bkn"], p["bft"], pants_d)
    g.seg(img, p["neck"], p["hip"], torso, top)
    if look.get("stripes"):  # A referee's shirt: black stripes across.
        for t in (0.25, 0.5, 0.75):
            a = lerp(p["neck"], p["hip"], t)
            g.seg(img, (a[0] - torso / 2 + 1, a[1]), (a[0] + torso / 2 - 1, a[1]), 1.4, look["stripes"])
    hx, hy = p["hip"]; nx, ny = p["neck"]
    L = math.hypot(nx - hx, ny - hy) or 1.0
    g.seg(img, (hx + (nx - hx) * 2 / L, hy + (ny - hy) * 2 / L), (hx, hy), torso, pants)  # Belt line.
    if look.get("stripe"):  # An open jacket: the shirt underneath shows down the front.
        g.seg(img, lerp(p["neck"], p["hip"], 0.1), lerp(p["neck"], p["hip"], 0.8), 3, look["stripe"])
    if look.get("tie"):
        g.seg(img, lerp(p["neck"], p["hip"], 0.15), lerp(p["neck"], p["hip"], 0.6), 1.5, look["tie"])
    leg(p["fhip"], p["fkn"], p["fft"], pants)
    if look.get("skirt"):  # Over the tops of both legs, flaring out a little.
        knee = lerp(p["bkn"], p["fkn"], 0.5)
        g.seg(img, p["hip"], lerp(p["hip"], knee, 0.8), torso, look["skirt"])
        g.seg(img, lerp(p["hip"], knee, 0.55), lerp(p["hip"], knee, 0.85), torso + 2, look["skirt"])
    if look.get("checks") or look.get("sparkle"):  # A loud jacket: every other pixel of the top.
        alt = look.get("checks") or look.get("sparkle")
        top_px = img.load()
        x0, y0 = int(min(p["neck"][0], p["hip"][0]) - torso), int(min(p["neck"][1], p["hip"][1]) - torso)
        x1, y1 = int(max(p["neck"][0], p["hip"][0]) + torso), int(max(p["neck"][1], p["hip"][1]) + torso)
        for y in range(max(0, y0), min(S, y1)):
            for x in range(max(0, x0), min(S, x1)):
                if top_px[x, y] == tuple(top):
                    if (look.get("checks") and (x // 2 + y // 2) % 2 == 0) or (look.get("sparkle") and (x * 7 + y * 3) % 5 == 0):
                        top_px[x, y] = alt
    g.disc(img, p["head"][0], p["head"][1], 4.6, skin)

    hx, hy = p["head"]
    eye = p.get("eye", (2, -1))
    pose_hair = p.get("hair", "top")
    upright = pose_hair == "top"

    def px(x, y, col, only_on_body=True):
        x, y = int(hx + x), int(hy + y)
        if 0 <= x < S and 0 <= y < S and (not only_on_body or img.getpixel((x, y))[3]):
            img.putpixel((x, y), col)

    hair = look.get("hair", "short")
    hair_col = look.get("hair_color", g.HAIR)
    cap = look.get("beanie") or look.get("hood")
    if cap:  # A beanie (or the hood pulled up) covers the top of the head.
        if upright:
            cells = [(dx, dy) for dx in range(-5, 4) for dy in (-5, -4, -3, -2)] + [(-4, -1), (-5, -1), (-4, 0), (-5, 0)]
        elif pose_hair == "right":
            cells = [(dx, dy) for dx in (2, 3, 4, 5) for dy in range(-4, 5)]
        else:
            cells = []
        for dx, dy in cells:
            px(dx, dy, cap)
    elif hair == "sides":  # Bald on top, long at the back (borrowed from gen_sprites).
        if upright:
            cells = [(dx, dy) for dx in (-5, -4, -3) for dy in range(-1, 5)]
        elif pose_hair == "right":
            cells = [(dx, dy) for dx in range(-1, 6) for dy in (3, 4, 5)]
        else:
            cells = []
        for dx, dy in cells:
            px(dx, dy, hair_col, False)
    elif hair in ("long", "curly"):
        if upright:
            cells = [(dx, dy) for dx in range(-4, 3) for dy in (-5, -4, -3)] + [(-5, dy) for dy in range(-3, 2)]
            if hair == "long":  # Down the back, past the shoulders.
                cells += [(dx, dy) for dx in (-6, -5, -4) for dy in range(-2, 8)] + [(-3, 6), (-3, 7)]
            else:  # A big curly mop: wider, and uneven round the edge.
                cells += [(dx, -6) for dx in range(-3, 2, 2)] + [(-6, -3), (-6, -1), (-5, 2), (-4, 3), (3, -4)]
        elif pose_hair == "right":
            cells = [(dx, dy) for dx in (3, 4) for dy in range(-3, 4)]
            if hair == "long":
                cells += [(dx, dy) for dx in range(5, 9) for dy in range(-3, 3)]
        else:
            cells = []
        for dx, dy in cells:
            px(dx, dy, hair_col, False)
    elif hair != "none":
        if upright:
            cells = [(dx, dy) for dx in range(-4, 3) for dy in (-4, -3)] + [(-4, -2), (-4, -1)]
            if hair == "slick":  # Combed back, longer at the back.
                cells += [(-5, dy) for dy in range(-3, 2)] + [(dx, -5) for dx in range(-3, 2)]
        elif pose_hair == "right":
            cells = [(dx, dy) for dx in (3, 4) for dy in range(-3, 4)]
        else:
            cells = []
        for dx, dy in cells:
            px(dx, dy, hair_col, hair != "slick")
    if eye:
        px(eye[0], eye[1], g.OUTLINE)
        if upright and look.get("brow"):  # A mean scowl.
            px(eye[0] - 1, eye[1] - 2, g.OUTLINE); px(eye[0], eye[1] - 1, g.OUTLINE); px(eye[0] + 1, eye[1] - 2, g.OUTLINE)
    if look.get("head_rag") and upright:  # A bandana tied over the top of the head.
        for dx in range(-4, 4):
            for dy in (-5, -4, -3):
                px(dx, dy, look["head_rag"])
        px(-5, -2, look["head_rag"], False); px(-6, -1, look["head_rag"], False)
    if upright and look.get("mustache"):  # Horseshoe mustache.
        m = look["mustache"]
        for dx in range(1, 5):
            px(dx, 1, m)
        for dy in (2, 3, 4):
            px(1, dy, m); px(4, dy, m)
    if upright and look.get("bandana"):  # Over the nose and mouth.
        for dx in range(-1, 5):
            for dy in (1, 2, 3):
                px(dx, dy, look["bandana"])
    if upright and look.get("stubble"):
        for dx in range(0, 4):
            px(dx, 3, look["stubble"])
    if upright and look.get("scar"):
        px(1, -3, (200, 90, 90, 255)); px(2, -2, (200, 90, 90, 255)); px(2, 0, (200, 90, 90, 255))
    if upright and look.get("headset"):  # Commentary headset: band over the top, an earcup and a mic by the mouth.
        hs = look["headset"]
        for dx in range(-3, 2):
            px(dx, -5, hs, False)
        for dx, dy in ((-2, -1), (-1, -1), (-2, 0), (-1, 0), (-2, 1), (-1, 1)):
            px(dx, dy, hs, False)
        for dx, dy in ((0, 2), (1, 2), (2, 3), (3, 3)):
            px(dx, dy, hs, False)
        px(4, 3, (150, 150, 160, 255), False)
    if upright and look.get("glasses"):  # Shades.
        for dx in range(0, 5):
            px(dx, -1, look["glasses"], False)
    if upright and look.get("thin_mustache"):
        for dx in range(1, 5):
            px(dx, 1, look["thin_mustache"])
    if look.get("bowler") and upright:  # A round black hat with a brim.
        for dx in range(-4, 3):
            for dy in (-7, -6, -5):
                px(dx, dy, look["bowler"], False)
        for dx in range(-6, 5):
            px(dx, -4, look["bowler"], False)
    arm(p["fsh"], p["fel"], p["fha"], top, skin)
    prop = look.get("prop")
    if prop:
        hx, hy = p["fha"]
        if prop == "urn":  # A small gold urn held up in the hand: wide body, lid on top.
            GOLD, GOLD_D = (230, 190, 70, 255), (160, 120, 30, 255)
            for dy in range(-6, 0):
                w = 1 if dy in (-6, -1) else 2
                for dx in range(-w, w + 1):
                    x, y = int(hx + dx), int(hy + dy)
                    if 0 <= x < S and 0 <= y < S:
                        img.putpixel((x, y), GOLD_D if dx == w else GOLD)
            x, y = int(hx), int(hy - 7)
            if 0 <= y < S:
                img.putpixel((x, y), GOLD_D)
        elif prop == "megaphone":  # A white cone, mouthpiece in the hand, pointing forward.
            WHITE, RED = (235, 235, 240, 255), (200, 40, 40, 255)
            for k in range(0, 7):
                for dy in range(-(k // 2) - 1, k // 2 + 2):
                    x, y = int(hx + 1 + k), int(hy - 1 + dy)
                    if 0 <= x < S and 0 <= y < S:
                        img.putpixel((x, y), RED if k == 6 else WHITE)
        elif prop == "cane":  # A black walking cane, from the hand to the floor.
            g.seg(img, (hx + 1, hy), (hx + 3, min(hy + 15, S - 2)), 1.2, (30, 26, 24, 255))
            g.seg(img, (hx - 1, hy - 1), (hx + 2, hy - 1), 1.2, (30, 26, 24, 255))
    if look.get("chain"):  # A gold chain on a bare neck.
        g.disc(img, p["neck"][0] + 1, p["neck"][1] + 2, 1.2, (240, 200, 60, 255))
    return g.outline(img)


def sheet(name, look):
    out = Image.new("RGBA", (S * len(g.POSES), S), (0, 0, 0, 0))
    for i, (_, pose) in enumerate(g.POSES):
        out.paste(draw(pose, look), (i * S, 0))
    out.save(f"{OUT}/{name}.png")


# The hero: on the way home from the gym in a red jacket and jeans.
sheet("story_hero", {"top": (180, 40, 45, 255), "stripe": (235, 235, 235, 255), "pants": (60, 80, 130, 255),
                     "shoes": (235, 235, 240, 255), "hair": "short", "hair_color": (50, 32, 24, 255)})
# The six muggers.
sheet("thug_razor", {"top": (35, 33, 32, 255), "stripe": (140, 30, 40, 255), "pants": (40, 40, 48, 255),  # The leader: leather jacket.
                     "hair": "slick", "hair_color": (20, 18, 20, 255), "brow": True, "scar": True,
                     "skin": (222, 170, 128, 255), "torso": 11})
sheet("thug_tank", {"top": (70, 75, 60, 255), "sleeves": "none", "pants": (55, 60, 45, 255),  # Big guy in a vest.
                    "hair": "none", "brow": True, "chain": True, "skin": (170, 112, 80, 255), "torso": 13,
                    "stubble": (60, 40, 30, 255)})
sheet("thug_spider", {"top": (110, 110, 116, 255), "pants": (40, 40, 45, 255), "hood": (90, 90, 96, 255),  # Gray hoodie.
                      "skin": (236, 190, 150, 255), "brow": True})
sheet("thug_mouse", {"top": (40, 90, 60, 255), "pants": (80, 70, 55, 255), "beanie": (200, 120, 40, 255),  # Green hoodie, orange beanie.
                     "skin": (200, 140, 100, 255), "torso": 9})
sheet("thug_deuce", {"top": (210, 205, 195, 255), "sleeves": "short", "pants": (35, 35, 40, 255),  # Tank top and a bandana.
                     "bandana": (170, 30, 35, 255), "hair": "short", "hair_color": (25, 20, 18, 255),
                     "skin": (150, 98, 68, 255)})
sheet("thug_knuckles", {"top": (30, 50, 110, 255), "pants": (50, 50, 55, 255), "beanie": (25, 25, 30, 255),  # Track jacket.
                        "stripe": (230, 230, 230, 255), "brow": True, "stubble": (40, 30, 25, 255),
                        "skin": (232, 176, 132, 255)})

# Chapter 2. Hurricane Hank's street look for the ambush: black tank top,
# black bandana, blond horseshoe mustache.
BLOND = (250, 225, 120, 255)
sheet("thug_hank", {"top": (25, 25, 28, 255), "sleeves": "none", "pants": (40, 40, 45, 255), "hair": "sides",
                    "hair_color": BLOND, "mustache": BLOND, "head_rag": (20, 20, 22, 255), "brow": True,
                    "skin": (226, 158, 108, 255), "torso": 12, "shoes": (230, 230, 230, 255)})
# The referee. (The boss, Big Jon Hustle and the Gravedigger use their roster sheets.)
sheet("story_ref", {"top": (235, 235, 235, 255), "stripes": (25, 25, 28, 255), "sleeves": "short",
                    "pants": (30, 30, 34, 255), "hair": "short", "hair_color": (60, 45, 35, 255)})
# The two commentators at the announce table, in suits and headsets. Frames
# 1-3 (the old walk and run frames, unused by everyone else) are theirs:
# sitting at the desk, sitting and pointing at the action, and standing with
# both arms up ("Oh my God!").
SEATED = dict(head=(24, 9), neck=(23, 16), hip=(22, 28),
              bsh=(22, 18), bel=(24, 24), bha=(30, 25), fsh=(24, 18), fel=(27, 24), fha=(33, 24),
              bhip=(21, 29), bkn=(28, 29), bft=(28, 44), fhip=(23, 29), fkn=(30, 29), fft=(30, 44))
COMMENTATOR_POSES = {
    1: SEATED,
    2: dict(SEATED, fel=(28, 20), fha=(33, 15)),
    3: g.P(bsh=(22, 19), bel=(19, 13), bha=(19, 6), fsh=(26, 19), fel=(30, 13), fha=(31, 6)),
}


def commentator(name, look):
    out = Image.new("RGBA", (S * len(g.POSES), S), (0, 0, 0, 0))
    for i, (_, pose) in enumerate(g.POSES):
        out.paste(draw(COMMENTATOR_POSES.get(i, pose), look), (i * S, 0))
    out.save(f"{OUT}/{name}.png")


commentator("commentator_a", {"top": (30, 40, 80, 255), "stripe": (235, 235, 235, 255), "tie": (170, 30, 35, 255),
                              "pants": (30, 40, 80, 255), "hair": "short", "hair_color": (90, 60, 35, 255),
                              "headset": (25, 25, 28, 255)})
commentator("commentator_b", {"top": (80, 82, 88, 255), "stripe": (235, 235, 235, 255), "tie": (220, 175, 50, 255),
                              "pants": (60, 62, 68, 255), "hair": "sides", "hair_color": (175, 175, 180, 255),
                              "skin": (200, 140, 100, 255), "torso": 11, "headset": (25, 25, 28, 255)})

# The managers at ringside (scripts/managers.gd): each in their own sheet,
# and the three who carry something have a second sheet without it, for
# when they've slid it into the ring.
MANAGERS = {
    # Percy Pallbearer: black suit, pale, slicked-back hair, the gold urn.
    "bearer": {"top": (24, 22, 26, 255), "pants": (24, 22, 26, 255), "stripe": (200, 200, 205, 255),
               "hair": "slick", "hair_color": (30, 28, 30, 255), "skin": (226, 214, 200, 255), "torso": 12, "prop": "urn"},
    # Saul Hayman: bald, a dark suit, open collar.
    "heyman": {"top": (40, 40, 46, 255), "pants": (40, 40, 46, 255), "stripe": (20, 20, 24, 255),
               "hair": "none", "skin": (236, 186, 150, 255), "torso": 12},
    # Steph McMann: navy jacket and skirt, long brown hair.
    "steph": {"top": (30, 40, 80, 255), "skirt": (30, 40, 80, 255), "pants": (232, 176, 136, 255), "stripe": (235, 235, 240, 255),
              "hair": "long", "hair_color": (110, 72, 40, 255), "skin": (236, 182, 142, 255), "torso": 9,
              "shoes": (20, 20, 24, 255)},
    # Lady Lizbeth: a purple dress, long dark hair.
    "liz": {"top": (150, 60, 170, 255), "skirt": (150, 60, 170, 255), "pants": (238, 186, 150, 255), "sleeves": "short",
            "hair": "long", "hair_color": (60, 36, 24, 255), "skin": (238, 186, 150, 255), "torso": 9,
            "shoes": (150, 60, 170, 255)},
    # Mr. Fujiyama: a black tuxedo, bowler hat, thin mustache and his cane.
    "fuji": {"top": (24, 24, 28, 255), "pants": (24, 24, 28, 255), "stripe": (235, 235, 240, 255), "tie": (24, 24, 28, 255),
             "hair": "short", "hair_color": (20, 18, 20, 255), "bowler": (18, 18, 20, 255), "thin_mustache": (30, 26, 24, 255),
             "skin": (214, 168, 120, 255), "torso": 11, "prop": "cane"},
    # Jimmy Heart: a loud checked jacket, shades, curly hair and the megaphone.
    "jimmy": {"top": (240, 240, 240, 255), "checks": (230, 40, 120, 255), "pants": (30, 30, 34, 255),
              "hair": "curly", "hair_color": (40, 28, 22, 255), "glasses": (20, 20, 26, 255),
              "skin": (232, 176, 136, 255), "torso": 10, "prop": "megaphone"},
    # Bobby Keenan: a sequinned jacket and curly blond hair.
    "heenan": {"top": (40, 120, 150, 255), "sparkle": (240, 220, 120, 255), "pants": (30, 30, 34, 255), "stripe": (235, 235, 240, 255),
               "hair": "curly", "hair_color": (236, 200, 110, 255), "skin": (234, 180, 140, 255), "torso": 11},
}
for name, look in MANAGERS.items():
    sheet("manager_" + name, look)
    if look.get("prop"):
        sheet("manager_%s_empty" % name, {k: v for k, v in look.items() if k != "prop"})

# Cole in his ring gear for the match: red trunks, white boots.
out = Image.new("RGBA", (S * len(g.POSES), S), (0, 0, 0, 0))
for i, (_, pose) in enumerate(g.POSES):
    out.paste(g.draw(pose, (200, 35, 40, 255), (240, 240, 245, 255), None, {"hair_color": (50, 32, 24, 255)}), (i * S, 0))
out.save(f"{OUT}/story_hero_ring.png")

# The championship belt: a gold plate on a black strap (24x10).
belt = Image.new("RGBA", (24, 10), (0, 0, 0, 0))
GOLD = (240, 195, 60, 255); GOLD_D = (190, 140, 30, 255)
for x in range(24):
    for y in range(3, 7):
        belt.putpixel((x, y), (25, 22, 20, 255))
for x in range(7, 17):
    for y in range(0, 10):
        belt.putpixel((x, y), GOLD if (x + y) % 5 else GOLD_D)
for x in (3, 20):
    for y in range(3, 7):
        belt.putpixel((x, y), GOLD)
belt.save(f"{OUT}/story_belt.png")
# A microphone for promos (4x10, grille at the top).
mic = Image.new("RGBA", (4, 10), (0, 0, 0, 0))
for y in range(10):
    for x in range(4):
        if y < 3:
            mic.putpixel((x, y), (150, 150, 160, 255))
        elif 1 <= x <= 2:
            mic.putpixel((x, y), (30, 30, 35, 255))
mic.save(f"{OUT}/story_mic.png")

# The pistol: 16x10, barrel pointing right, grip at the bottom left.
gun = Image.new("RGBA", (16, 10), (0, 0, 0, 0))
STEEL = (70, 72, 80, 255); STEEL_L = (130, 134, 145, 255)
for x in range(3, 15):
    for y in range(1, 4):
        gun.putpixel((x, y), STEEL)
for x in range(3, 15):
    gun.putpixel((x, 1), STEEL_L)
for y in range(4, 9):
    for x in range(3, 7):
        gun.putpixel((x, y), (45, 40, 38, 255))
for x in (7, 8, 9):
    gun.putpixel((x, 4), STEEL); gun.putpixel((x, 5), STEEL) if x == 9 else None
out = gun.copy()
for y in range(10):
    for x in range(16):
        if gun.getpixel((x, y))[3] == 0:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < 16 and 0 <= ny < 10 and gun.getpixel((nx, ny))[3] > 0:
                    out.putpixel((x, y), g.OUTLINE); break
out.save(f"{OUT}/story_pistol.png")
# The Hardcore Gun Match's pistol as a weapon item (art/item_gun.png): 4
# 24x24 frames like the other weapons: lying on the mat, held (grip at the
# bottom middle), then the same two again (it never dents).
item = Image.new("RGBA", (96, 24), (0, 0, 0, 0))
lying = out.copy()
held = out.copy()
item.paste(lying, (4, 14), lying)          # Flat on the floor.
item.paste(held, (24 + 7, 14), held)       # Grip over the middle, barrel forward.
item.paste(lying, (48 + 4, 14), lying)
item.paste(held, (72 + 7, 14), held)
item.save(f"{OUT}/item_gun.png")
# Chapters 11 and 12: Jukebox Johnny's acoustic guitar (art/item_guitar.png),
# 4 44x44 frames like the kendo stick: lying on the mat, held by the neck
# (body at the top), then the same two smashed (neck snapped, strings loose).
WOOD = (196, 120, 50, 255); WOOD_D = (140, 80, 30, 255); NECK = (90, 55, 30, 255)
HOLE = (35, 22, 14, 255); STRING = (225, 225, 210, 255)


def guitar(broken):
    """Upright, 44x44: neck from the bottom up, body on top."""
    im = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    def body_px(x, y):
        # Two overlapping circles: the lower bout and the smaller upper one.
        return ((x - 22) ** 2 + (y - 12) ** 2 <= 49) or ((x - 22) ** 2 + (y - 5) ** 2 <= 20)
    for y in range(0, 20):
        for x in range(14, 31):
            if body_px(x, y):
                im.putpixel((x, y), WOOD if (x + y) % 7 else WOOD_D)
    for y in range(10, 14):
        for x in range(21, 24):
            im.putpixel((x, y), HOLE)
    neck_top = 19 if not broken else 30
    for y in range(neck_top, 44):
        for x in (21, 22):
            im.putpixel((x, y), NECK)
    for y in range(40, 44):  # The headstock.
        for x in range(20, 24):
            im.putpixel((x, y), WOOD_D)
    if broken:
        for y in range(19, 27):  # A splintered stub, and a string flapping.
            im.putpixel((21 + (y % 2), y), NECK if y < 23 else (0, 0, 0, 0))
        for y in range(16, 30):
            im.putpixel((25 + (y // 4) % 2, y), STRING)
        for x, y in ((16, 6), (17, 7), (27, 14), (28, 15)):  # Cracks.
            im.putpixel((x, y), HOLE)
    else:
        for y in range(4, 40):
            im.putpixel((22, y), STRING) if y % 3 == 0 and not (10 <= y <= 13) else None
    out = im.copy()
    for y in range(44):
        for x in range(44):
            if im.getpixel((x, y))[3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 44 and 0 <= ny < 44 and im.getpixel((nx, ny))[3] > 0:
                        out.putpixel((x, y), g.OUTLINE); break
    return out


def lying(upright):
    """Tipped over to lie along the bottom of the frame."""
    flat = upright.rotate(90, expand=False)
    box = flat.getbbox()
    piece = flat.crop(box)
    im = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    im.paste(piece, ((44 - piece.width) // 2, 44 - piece.height), piece)
    return im


whole, smashed = guitar(False), guitar(True)
item = Image.new("RGBA", (176, 44), (0, 0, 0, 0))
for i, frame in enumerate((lying(whole), whole, smashed, lying(smashed))):
    item.paste(frame, (i * 44, 0), frame)
item.save(f"{OUT}/item_guitar.png")

print("story sprites written to", OUT)
