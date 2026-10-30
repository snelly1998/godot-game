# Optional: regenerate the placeholder art. Needs Python 3 + Pillow (pip install pillow).
# Run from the project folder:  python3 tools/gen_sprites.py art
# Generates placeholder pixel-art sprite sheets for the wrestlers + a crowd strip.
import sys, math, random, json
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
    ("chair_swing", P(head=(26, 11), neck=(25, 18), fel=(30, 15), fha=(36, 16), bel=(29, 16), bha=(35, 17),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    ("climb",     P(head=(24, 10), fel=(29, 13), fha=(30, 6), bel=(19, 18), bha=(19, 12),
                    bkn=(20, 36), bft=(20, 42), fkn=(28, 33), fft=(28, 40), eye=None)),
    ("chair_windup", P(head=(22, 11), neck=(23, 18), hip=(24, 31), fsh=(24, 19), fel=(21, 11), fha=(16, 13),
                    bsh=(22, 19), bel=(20, 12), bha=(16, 14), bkn=(21, 38), bft=(19, 45), fkn=(28, 38), fft=(30, 45))),
    ("chair_follow", P(head=(29, 14), neck=(27, 20), hip=(23, 31), fsh=(27, 21), fel=(31, 23), fha=(36, 25),
                    bsh=(25, 21), bel=(29, 25), bha=(35, 26), bkn=(17, 38), bft=(13, 45), fkn=(31, 38), fft=(35, 45))),
    ("taunt",     P(head=(24, 9), fel=(31, 13), fha=(32, 5), bel=(17, 13), bha=(16, 5),   # Arms up to the crowd.
                    bkn=(20, 38), bft=(18, 45), fkn=(28, 38), fft=(30, 45))),
]


# Smooth movement: whole walk and run cycles, worked out from a phase so the
# feet, knees, bob and arm swing all line up from frame to frame.
LEG = 8.0
def knee_for(hip, foot):
    """Knee for a two-bone leg from hip to foot, bending forward (to the right)."""
    dx, dy = foot[0] - hip[0], foot[1] - hip[1]
    d = math.hypot(dx, dy) or 1.0
    if d >= 2 * LEG:
        return (hip[0] + dx / 2, hip[1] + dy / 2)
    h = math.sqrt(LEG * LEG - (d / 2) ** 2)
    return (hip[0] + dx / 2 + dy / d * h, hip[1] + dy / 2 - dx / d * h)

def cycle_pose(phase, run=False):
    a = phase * 2 * math.pi
    stride, lift, lean = (9.0, 6.0, 4.0) if run else (6.0, 3.0, 0.0)
    bob = -(1.5 if run else 1.0) * abs(math.sin(a))       # Highest when the feet pass.
    hip = (24 + lean * 0.25, 30 + bob)
    d = dict(BASE)
    d.update(hip=hip, fhip=(hip[0] + 1, hip[1] + 1), bhip=(hip[0] - 1, hip[1] + 1),
             neck=(24 + lean, 17 + bob), head=(25 + lean * 1.2, 10 + bob + lean * 0.25),
             fsh=(26 + lean, 19 + bob), bsh=(22 + lean, 19 + bob))
    for leg, off in (("f", 0.0), ("b", math.pi)):
        c, sn = math.cos(a + off), math.sin(a + off)
        foot = (24 + stride * c, 45 - lift * max(0.0, -sn))  # Lifted while it swings forward.
        d[leg + "ft"] = foot
        d[leg + "kn"] = knee_for(d[leg + "hip"], foot)
    sw = -math.cos(a)                                     # Arms swing against the legs.
    fsh, bsh = d["fsh"], d["bsh"]
    if run:  # Elbows bent, pumping.
        d["fel"] = (fsh[0] + 6 * sw, fsh[1] + 5); d["fha"] = (d["fel"][0] + 5, d["fel"][1] - 3)
        d["bel"] = (bsh[0] - 6 * sw, bsh[1] + 5); d["bha"] = (d["bel"][0] + 5, d["bel"][1] - 3)
    else:    # Front fist stays up in a loose guard.
        d["fel"] = (fsh[0] + 4 + 2 * sw, fsh[1] + 5); d["fha"] = (d["fel"][0] + 1 + 2 * sw, d["fel"][1] - 6)
        d["bel"] = (bsh[0] - 3 - 3 * sw, bsh[1] + 6); d["bha"] = (d["bel"][0] + 2 - 3 * sw, d["bel"][1] + 5)
    return d

def up(d, dy, keys=("head", "neck", "fsh", "bsh", "fel", "fha", "bel", "bha")):
    return {k: ((v[0], v[1] + dy) if k in keys else v) for k, v in d.items()}

WALK_FRAMES, RUN_FRAMES = 8, 6
for i in range(WALK_FRAMES):
    POSES.append((f"walk_{i}", cycle_pose(i / WALK_FRAMES)))
for i in range(RUN_FRAMES):
    POSES.append((f"run_{i}", cycle_pose(i / RUN_FRAMES, run=True)))
POSES += [
    ("breathe",   up(P(), 1)),   # Idle breathing: shoulders and head drop a pixel.
    # Jumping and falling.
    ("crouch",    P(head=(26, 15), neck=(25, 22), hip=(23, 35), fsh=(27, 23), bsh=(23, 23), fel=(31, 28), fha=(33, 23),
                    bel=(21, 29), bha=(24, 33), fhip=(24, 36), bhip=(22, 36), fkn=(30, 39), fft=(28, 45),
                    bkn=(17, 40), bft=(19, 45))),
    ("rise",      P(head=(25, 8), neck=(24, 15), hip=(24, 28), fsh=(26, 17), bsh=(22, 17), fel=(30, 11), fha=(31, 4),
                    bel=(19, 12), bha=(19, 5), fhip=(25, 29), bhip=(23, 29), fkn=(30, 33), fft=(28, 40),
                    bkn=(22, 36), bft=(20, 43))),
    ("apex",      P(fel=(31, 17), fha=(36, 14), bel=(17, 18), bha=(12, 16),
                    bkn=(20, 35), bft=(20, 41), fkn=(29, 34), fft=(28, 41))),
    ("fall",      P(head=(25, 11), neck=(24, 18), fel=(31, 13), fha=(34, 7), bel=(17, 13), bha=(15, 6),
                    bkn=(21, 38), bft=(19, 45), fkn=(28, 37), fft=(29, 44))),
    ("tuck",      P(head=(26, 16), neck=(25, 22), hip=(23, 31), fsh=(26, 23), bsh=(23, 23), fel=(31, 27), fha=(30, 32),
                    bel=(27, 28), bha=(28, 33), fhip=(24, 32), bhip=(22, 32), fkn=(32, 27), fft=(28, 35),
                    bkn=(30, 29), bft=(26, 37))),
    # Windups: the pose held before each strike comes out.
    ("jab_wind",  P(head=(24, 10), neck=(23, 17), fsh=(25, 19), fel=(23, 24), fha=(28, 21), bel=(19, 24), bha=(23, 27),
                    bkn=(19, 38), bft=(16, 45), fkn=(28, 38), fft=(30, 45))),
    ("lariat_wind", P(head=(22, 11), neck=(23, 18), fsh=(23, 19), fel=(16, 21), fha=(9, 19), bsh=(25, 19),
                    bel=(29, 24), bha=(33, 22), bkn=(18, 38), bft=(14, 45), fkn=(30, 38), fft=(33, 45))),
    ("uppercut_wind", P(head=(25, 14), neck=(24, 21), hip=(23, 33), fsh=(26, 22), bsh=(22, 22), fel=(23, 28), fha=(27, 34),
                    bel=(19, 28), bha=(22, 33), fhip=(24, 34), bhip=(22, 34), fkn=(29, 39), fft=(29, 45),
                    bkn=(18, 40), bft=(18, 45))),
    ("boot_wind", P(head=(22, 11), neck=(23, 18), fsh=(25, 19), bsh=(21, 19), fel=(28, 24), fha=(30, 19),
                    bel=(17, 23), bha=(13, 26), bkn=(22, 38), bft=(21, 45), fkn=(31, 29), fft=(28, 37))),
    ("headbutt_wind", P(head=(20, 11), neck=(22, 18), fsh=(24, 19), bsh=(21, 19), fel=(31, 21), fha=(37, 19),
                    bel=(27, 23), bha=(34, 22), bkn=(19, 38), bft=(17, 45), fkn=(29, 38), fft=(31, 45))),
    ("sweep_wind", P(head=(28, 21), neck=(25, 27), hip=(22, 36), bsh=(23, 28), bel=(20, 34), bha=(19, 40), fsh=(26, 28),
                    fel=(30, 33), fha=(30, 39), bhip=(21, 37), fhip=(23, 37), fkn=(28, 41), fft=(27, 45),
                    bkn=(14, 40), bft=(7, 43))),
    ("spear_wind", P(head=(31, 22), neck=(27, 27), hip=(19, 34), fsh=(28, 28), bsh=(25, 28), fel=(22, 31), fha=(17, 29),
                    bel=(20, 32), bha=(14, 31), fhip=(20, 35), bhip=(18, 35), fkn=(28, 39), fft=(28, 45),
                    bkn=(14, 40), bft=(12, 45))),
    ("stomp_wind", P(head=(23, 10), fel=(30, 15), fha=(33, 11), bel=(18, 15), bha=(14, 12),
                    bkn=(21, 38), bft=(20, 45), fkn=(31, 26), fft=(31, 34))),
    ("grab_wind", P(head=(26, 11), neck=(25, 18), fel=(32, 17), fha=(37, 13), bel=(28, 20), bha=(34, 16),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # Air windups.
    ("elbow_wind", P(head=(24, 12), neck=(24, 19), fsh=(26, 20), fel=(31, 11), fha=(26, 9), bel=(18, 17), bha=(14, 13),
                    bkn=(20, 35), bft=(20, 41), fkn=(30, 33), fft=(28, 40))),
    ("kick_wind", P(head=(19, 14), neck=(21, 20), hip=(24, 31), fsh=(23, 21), bsh=(20, 21), fel=(18, 15), fha=(15, 10),
                    bel=(16, 17), bha=(12, 13), fkn=(32, 26), fft=(29, 33), bkn=(31, 29), bft=(28, 36))),
    ("legdrop_wind", P(head=(20, 12), neck=(21, 19), hip=(23, 31), fsh=(22, 20), bsh=(20, 20), fel=(16, 21), fha=(11, 18),
                    bel=(15, 23), bha=(10, 21), bkn=(22, 38), bft=(21, 45), fkn=(30, 24), fft=(35, 16))),
    # Finisher poses (finishers.gd).
    # Hanging from a rope by both hands, body straight: the game swings it round (the 619).
    ("swing",     P(head=(24, 11), neck=(24, 17), hip=(24, 31), fsh=(26, 19), fel=(26, 11), fha=(26, 3),
                    bsh=(22, 19), bel=(23, 11), bha=(24, 3), bhip=(23, 31), bkn=(23, 38), bft=(23, 45),
                    fhip=(25, 31), fkn=(25, 38), fft=(25, 45))),
    # ...and snapping one leg out at the bottom of the swing.
    ("swing_kick", P(head=(24, 11), neck=(24, 17), hip=(24, 31), fsh=(26, 19), fel=(26, 11), fha=(26, 3),
                    bsh=(22, 19), bel=(23, 11), bha=(24, 3), bhip=(23, 31), bkn=(22, 38), bft=(21, 45),
                    fhip=(25, 31), fkn=(31, 36), fft=(38, 40))),
    # Doubled over, dazed, arms hanging (caught in the ropes).
    ("doubled",   P(head=(35, 28), neck=(31, 24), hip=(21, 31), fsh=(31, 25), bsh=(29, 24), fel=(32, 32), fha=(33, 38),
                    bel=(30, 31), bha=(31, 37), bhip=(20, 31), bkn=(19, 38), bft=(18, 45), fhip=(22, 31), fkn=(25, 38),
                    fft=(25, 45), eye=(1, 2))),
    # Flying flat, belly down, arms and legs out: a splash.
    ("splash",    P(head=(40, 25), neck=(34, 26), hip=(19, 27), bsh=(33, 25), fsh=(34, 27), fel=(38, 20), fha=(43, 16),
                    bel=(37, 31), bha=(42, 35), bhip=(19, 27), bkn=(12, 23), bft=(5, 20), fhip=(19, 28), fkn=(12, 31),
                    fft=(5, 34), eye=None, hair="right")),
    # Hand signs up at the face for the crowd.
    ("sign",      P(head=(24, 10), fel=(30, 18), fha=(29, 11), bel=(27, 21), bha=(30, 15),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # Double biceps.
    ("flex",      P(head=(24, 10), fsh=(27, 19), fel=(32, 18), fha=(32, 11), bsh=(21, 19), bel=(16, 18), bha=(16, 11),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # Pointing (or wagging a finger) straight at someone.
    ("point",     P(head=(25, 10), fel=(32, 16), fha=(39, 13), bel=(19, 24), bha=(22, 29),
                    bkn=(20, 38), bft=(18, 45), fkn=(28, 38), fft=(31, 45))),
    # Pointing up at the sky.
    ("point_up",  P(head=(24, 10), fel=(27, 11), fha=(28, 2), bel=(19, 24), bha=(21, 29))),
    # Crouched on the top rope, arms out for balance.
    ("perch",     P(head=(26, 15), neck=(25, 22), hip=(23, 35), fsh=(27, 23), bsh=(23, 23), fel=(33, 21), fha=(39, 18),
                    bel=(18, 22), bha=(12, 19), fhip=(24, 36), bhip=(22, 36), fkn=(30, 39), fft=(28, 45),
                    bkn=(17, 40), bft=(19, 45))),
    # Powering up: fists clenched in front, knees bent, shaking with it.
    ("hulk",      P(head=(25, 12), neck=(24, 19), hip=(24, 32), fsh=(27, 21), bsh=(21, 21), fel=(31, 26), fha=(28, 21),
                    bel=(17, 26), bha=(21, 22), fhip=(25, 33), bhip=(23, 33), bkn=(18, 39), bft=(15, 45),
                    fkn=(30, 39), fft=(33, 45))),
    # Arms wrapped round someone held sideways across the chest, leaning back.
    ("cradle",    P(head=(22, 11), neck=(22, 18), hip=(24, 31), fsh=(24, 20), bsh=(21, 20), fel=(31, 25), fha=(36, 20),
                    bel=(29, 27), bha=(35, 24), bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # Down on one knee, arms driven into the mat: the end of a slam.
    ("slam_kneel", P(head=(33, 22), neck=(29, 26), hip=(22, 36), fsh=(30, 27), bsh=(28, 27), fel=(36, 32), fha=(41, 37),
                    bel=(34, 34), bha=(39, 39), fhip=(23, 37), fkn=(30, 38), fft=(30, 45), bhip=(21, 37),
                    bkn=(17, 45), bft=(9, 45))),
    # More finisher poses (the legends update).
    # Chokeslam: one hand up high round their throat, the other at their belt.
    ("choke_lift", P(head=(23, 10), neck=(23, 17), fsh=(25, 19), fel=(31, 13), fha=(36, 5), bsh=(22, 19),
                    bel=(27, 25), bha=(33, 26), bkn=(18, 38), bft=(15, 45), fkn=(29, 38), fft=(32, 45))),
    # A finger to the lips: "shhh".
    ("shush",     P(fel=(31, 21), fha=(28, 13), bel=(19, 25), bha=(20, 31))),
    # Sat down hard on the mat, legs out in front (the end of a stunner).
    ("sit_drop",  P(head=(21, 20), neck=(21, 27), hip=(20, 39), fsh=(23, 29), bsh=(19, 29), fel=(17, 23), fha=(16, 16),
                    bel=(15, 34), bha=(13, 39), fhip=(21, 40), fkn=(29, 40), fft=(37, 43), bhip=(19, 40),
                    bkn=(27, 42), bft=(35, 45))),
    # Reaching back over the shoulder for someone's head (a stunner, turned away).
    ("stunner_grab", P(head=(26, 11), fel=(23, 13), fha=(18, 9), bel=(19, 14), bha=(16, 9),
                    bkn=(19, 38), bft=(16, 45), fkn=(28, 38), fft=(31, 45))),
    # Both fists up by the head (a toast, with cans if they've got them).
    ("toast",     P(fel=(32, 15), fha=(31, 7), bel=(16, 15), bha=(17, 7), prop="cans",
                    bkn=(20, 38), bft=(17, 45), fkn=(28, 38), fft=(31, 45))),
    # Sitting bolt upright from flat on your back, arms out in front.
    ("sit_up",    P(head=(21, 20), neck=(21, 27), hip=(20, 39), fsh=(23, 29), bsh=(19, 29), fel=(28, 31), fha=(35, 32),
                    bel=(26, 32), bha=(33, 33), fhip=(21, 40), fkn=(29, 40), fft=(37, 43), bhip=(19, 40),
                    bkn=(27, 42), bft=(35, 45))),
    # A thumb drawn across the throat.
    ("throat_slash", P(fsh=(26, 19), fel=(32, 18), fha=(23, 17), bel=(19, 25), bha=(20, 31))),
    # Down on both knees, upright, arms locked round someone held upside down.
    ("kneel_both", P(head=(25, 18), neck=(24, 25), hip=(24, 37), fsh=(26, 27), bsh=(22, 27), fel=(31, 30), fha=(29, 24),
                    bel=(29, 32), bha=(27, 26), fhip=(25, 38), fkn=(26, 45), fft=(18, 46), bhip=(23, 38),
                    bkn=(23, 45), bft=(15, 46))),
    # On one knee, leaning over someone on the mat, hands out over them.
    ("kneel_over", P(head=(32, 24), neck=(29, 28), hip=(22, 37), fsh=(30, 29), bsh=(28, 29), fel=(35, 34), fha=(40, 38),
                    bel=(33, 35), bha=(38, 40), fhip=(23, 38), fkn=(30, 39), fft=(30, 45), bhip=(21, 38),
                    bkn=(17, 45), bft=(9, 45), prop="snake_drape")),
    # Holding something out in both hands at chest height.
    ("present",   P(fel=(31, 22), fha=(37, 20), bel=(29, 24), bha=(35, 22), prop="snake_held")),
    # A little jig: hands on hips, one knee up.
    ("jig",       P(fel=(31, 24), fha=(27, 29), bel=(17, 24), bha=(21, 29), fkn=(31, 32), fft=(29, 39),
                    bkn=(23, 38), bft=(23, 45))),
    # Flat on the back, propped on the elbows, legs up and bent (a figure four).
    ("leg_lock",  P(head=(10, 33), neck=(15, 36), hip=(27, 41), bsh=(15, 36), fsh=(16, 37), bel=(12, 41), bha=(17, 44),
                    fel=(14, 42), fha=(19, 45), bhip=(27, 41), bkn=(33, 34), bft=(40, 38), fhip=(28, 42), fkn=(35, 36),
                    fft=(42, 41), eye=(0, -3), hair="right")),
    # A hand waved in front of the face.
    ("wave",      P(fel=(31, 15), fha=(29, 9), bel=(19, 25), bha=(20, 31))),
    # Standing over someone face down, legs hooked, sitting back: a sharpshooter.
    ("sharpshoot", P(head=(19, 15), neck=(20, 22), hip=(24, 34), fsh=(22, 24), bsh=(19, 24), fel=(27, 30), fha=(32, 34),
                    bel=(25, 31), bha=(31, 35), fhip=(25, 35), fkn=(32, 38), fft=(31, 45), bhip=(23, 35),
                    bkn=(17, 40), bft=(16, 45))),
    # A hand clamped forward at face height (a claw), with a sock on it if they've got one.
    ("claw",      P(head=(26, 11), neck=(25, 18), fel=(32, 17), fha=(38, 13), bel=(19, 25), bha=(21, 31), prop="sock",
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # A big, swaggering power walk: arms swinging wide.
    ("strut",     P(head=(26, 10), neck=(25, 17), fel=(32, 22), fha=(37, 25), bel=(16, 22), bha=(11, 25),
                    bkn=(19, 38), bft=(15, 45), fkn=(30, 37), fft=(33, 45))),
    # On one knee with the other knee up: a backbreaker.
    ("knee_up",   P(head=(24, 15), neck=(24, 22), hip=(24, 34), fsh=(26, 24), bsh=(22, 24), fel=(31, 23), fha=(33, 18),
                    bel=(19, 24), bha=(17, 19), fhip=(25, 35), fkn=(33, 35), fft=(33, 45), bhip=(23, 35),
                    bkn=(21, 44), bft=(13, 45))),
    # Playing a guitar slung across the hips.
    ("strum",     P(fel=(30, 25), fha=(31, 31), bel=(28, 22), bha=(34, 21), prop="guitar",
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # A guitar wound up behind the head...
    ("guitar_up", P(head=(22, 11), neck=(23, 18), hip=(24, 31), fsh=(24, 19), fel=(21, 11), fha=(17, 12),
                    bsh=(22, 19), bel=(20, 12), bha=(17, 14), bkn=(21, 38), bft=(19, 45), fkn=(28, 38), fft=(30, 45),
                    prop="guitar_back")),
    # ...and smashed to bits.
    ("guitar_smash", P(head=(29, 14), neck=(27, 20), hip=(23, 31), fsh=(27, 21), fel=(31, 23), fha=(36, 25),
                    bsh=(25, 21), bel=(29, 25), bha=(35, 26), bkn=(17, 38), bft=(13, 45), fkn=(31, 38), fft=(35, 45),
                    prop="guitar_broken")),
    # In-betweens, so strikes swing through and settle instead of snapping back.
    ("jab_recover", P(fel=(33, 21), fha=(37, 17), head=(26, 10), neck=(25, 17))),    # Fist coming back to the guard.
    ("lariat_pass", P(head=(25, 11), neck=(25, 18), fsh=(26, 19), fel=(25, 25), fha=(30, 25), bsh=(23, 19),   # Arm swinging
                    bel=(23, 24), bha=(26, 28), bkn=(18, 38), bft=(14, 45), fkn=(30, 38), fft=(33, 45))),  # past the hip.
    ("lariat_follow", P(head=(31, 13), neck=(29, 19), hip=(24, 31), fsh=(30, 20), fel=(35, 24), fha=(37, 30),  # Swung right
                    bsh=(27, 20), bel=(21, 25), bha=(17, 28), fkn=(31, 38), fft=(35, 45), bkn=(19, 38), bft=(13, 44))),  # through.
    ("lariat_recover", P(head=(27, 11), neck=(26, 18), fel=(31, 25), fha=(35, 22), bel=(19, 25), bha=(18, 30),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    ("uppercut_pass", P(head=(25, 12), neck=(24, 19), hip=(24, 32), fsh=(26, 20), fel=(31, 22), fha=(32, 15),  # Fist rising
                    bel=(19, 26), bha=(21, 31), fhip=(25, 33), bhip=(23, 33), fkn=(29, 38), bkn=(20, 39))),      # past the chest.
    ("uppercut_recover", P(head=(24, 11), fel=(31, 15), fha=(35, 11), bel=(19, 24), bha=(20, 29))),  # Arm coming down.
    ("boot_recover", P(head=(23, 11), neck=(23, 18), fsh=(25, 19), bsh=(21, 19), fel=(29, 24), fha=(31, 19),  # Leg coming
                    bel=(17, 24), bha=(14, 28), bkn=(21, 38), bft=(20, 45), fkn=(32, 33), fft=(35, 41))),   # back down.
    ("headbutt_recover", P(head=(23, 10), neck=(23, 17), fel=(30, 24), fha=(28, 29), bel=(19, 24), bha=(18, 29))),
    # Grabbed thin air: overreached, arms closing on nothing.
    ("grab_miss", P(head=(31, 13), neck=(29, 19), hip=(24, 31), fsh=(30, 20), fel=(36, 23), fha=(39, 27),
                    bsh=(28, 20), bel=(33, 25), bha=(37, 29), bkn=(18, 38), bft=(13, 44), fkn=(31, 38), fft=(35, 45))),
    # Getting hit: doubled over the gut, and staggering back on their heels.
    ("hurt_gut",  P(head=(30, 19), neck=(28, 23), hip=(23, 31), fsh=(28, 24), bsh=(26, 24), fel=(31, 29), fha=(28, 31),
                    bel=(28, 30), bha=(25, 32), bkn=(19, 39), bft=(17, 45), fkn=(28, 39), fft=(30, 45))),
    ("stagger",   P(head=(21, 11), neck=(22, 18), hip=(24, 31), fsh=(24, 19), bsh=(20, 19), fel=(29, 22), fha=(33, 25),
                    bel=(15, 22), bha=(12, 26), bkn=(18, 38), bft=(13, 45), fkn=(28, 38), fft=(30, 45))),
    # Getting up from face down: push up off the mat, then onto hands and knees.
    ("push_up",   P(head=(37, 34), neck=(32, 37), hip=(17, 42), bsh=(31, 37), fsh=(32, 38), fel=(33, 42), fha=(34, 45),
                    bel=(31, 42), bha=(32, 45), bhip=(17, 42), bkn=(10, 43), bft=(3, 43), fhip=(17, 43), fkn=(10, 44), fft=(3, 45),
                    eye=None, hair="top")),
    ("all_fours", P(head=(35, 26), neck=(31, 29), hip=(19, 34), fsh=(31, 30), bsh=(29, 30), fel=(34, 37), fha=(36, 45),
                    bel=(32, 37), bha=(33, 45), bhip=(18, 34), bkn=(22, 44), bft=(12, 45), fhip=(20, 34), fkn=(24, 44), fft=(14, 45))),
    # Nearly up: hands on the knees, catching a breath.
    ("getup_rise", P(head=(28, 15), neck=(26, 21), hip=(22, 33), fsh=(27, 22), bsh=(25, 22), fel=(30, 28), fha=(29, 35),
                    bel=(27, 29), bha=(26, 35), fhip=(23, 34), bhip=(21, 34), fkn=(29, 38), fft=(28, 45),
                    bkn=(18, 39), bft=(17, 45))),
]

# Fighting styles (scripts/wrestler_view.gd STYLES): each wrestler's own
# stance, walk, run and versions of the basic strikes.
STANCES = [
    # Brawler: hunched, fists up in front of the face, knees bent.
    ("stance_brawler", P(head=(27, 12), neck=(25, 19), hip=(23, 31), fsh=(27, 20), bsh=(23, 20), fel=(31, 25), fha=(32, 17),
                    bel=(26, 26), bha=(28, 18), bhip=(22, 32), bkn=(18, 38), bft=(15, 45), fhip=(24, 32), fkn=(29, 38), fft=(31, 45))),
    # Giant: standing tall, arms hanging wide off the body.
    ("stance_giant", P(head=(25, 9), neck=(24, 16), fsh=(27, 18), bsh=(21, 18), fel=(31, 24), fha=(33, 30),
                    bel=(17, 24), bha=(15, 30), bkn=(19, 38), bft=(17, 45), fkn=(29, 38), fft=(31, 45))),
    # Boxer: side on, both fists up at the chin.
    ("stance_boxer", P(head=(25, 11), neck=(24, 18), hip=(23, 30), fsh=(26, 19), bsh=(22, 19), fel=(30, 23), fha=(33, 16),
                    bel=(25, 25), bha=(28, 15), bhip=(22, 31), fhip=(24, 31), bkn=(20, 38), bft=(17, 45), fkn=(29, 38), fft=(32, 45))),
    # Showman: hands on the hips, chest out, chin up.
    ("stance_showman", P(head=(24, 9), neck=(24, 16), fsh=(27, 18), bsh=(21, 18), fel=(31, 23), fha=(27, 29),
                    bel=(17, 23), bha=(21, 29), bkn=(21, 38), bft=(19, 45), fkn=(27, 38), fft=(29, 45))),
    # Low: crouched, arms out in front (high-flyers, and the snake man coiled up).
    ("stance_low", P(head=(27, 16), neck=(25, 22), hip=(22, 33), fsh=(27, 23), bsh=(23, 23), fel=(32, 27), fha=(37, 24),
                    bel=(27, 28), bha=(32, 30), fhip=(23, 34), bhip=(21, 34), fkn=(30, 39), fft=(31, 45), bkn=(16, 40), bft=(14, 45))),
    # Deadman: upright and still, head bowed, arms straight down at the sides.
    ("stance_dead", P(head=(26, 12), neck=(24, 18), fsh=(26, 19), bsh=(22, 19), fel=(27, 25), fha=(28, 31),
                    bel=(21, 25), bha=(21, 31), bkn=(22, 38), bft=(21, 45), fkn=(27, 38), fft=(28, 45), eye=(2, 1))),
]
for name, pose in STANCES:  # Each stance, then the same breathing out.
    POSES += [(name, pose), (name + "_b", up(pose, 1))]


def style_cycle(phase, kind):
    """A walk or run cycle with its own swagger: "strut" (big steps, chest
    out, arms swinging wide), "lumber" (short heavy steps, arms hanging wide)
    or "charge" (a head-down run, shoulder first)."""
    a = phase * 2 * math.pi
    stride, lift, lean, bob_k = {"strut": (8.0, 4.0, -1.0, 1.0), "lumber": (5.0, 2.0, 1.0, 2.0),
                                 "charge": (10.0, 6.0, 8.0, 1.5)}[kind]
    bob = -bob_k * abs(math.sin(a))
    if kind == "lumber":
        bob = -bob_k * abs(math.cos(a)) + 1.0  # Heavy: sinks onto each planted foot.
    hip = (24 + lean * 0.25, (31 if kind == "charge" else 30) + bob)
    d = dict(BASE)
    d.update(hip=hip, fhip=(hip[0] + 1, hip[1] + 1), bhip=(hip[0] - 1, hip[1] + 1),
             neck=(24 + lean, 17 + bob + lean * 0.4), head=(25 + lean * 1.3, 10 + bob + lean * 0.7),
             fsh=(26 + lean, 19 + bob + lean * 0.4), bsh=(22 + lean, 19 + bob + lean * 0.4))
    for leg, off in (("f", 0.0), ("b", math.pi)):
        c, sn = math.cos(a + off), math.sin(a + off)
        foot = (24 + stride * c, 45 - lift * max(0.0, -sn))
        d[leg + "ft"] = foot
        d[leg + "kn"] = knee_for(d[leg + "hip"], foot)
    sw = -math.cos(a)
    fsh, bsh = d["fsh"], d["bsh"]
    if kind == "strut":    # Arms swinging big and loose, hands high at the front.
        d["fel"] = (fsh[0] + 6 * sw, fsh[1] + 5); d["fha"] = (d["fel"][0] + 4 * sw + 2, d["fel"][1] + 4 - 3 * max(0.0, sw))
        d["bel"] = (bsh[0] - 6 * sw, bsh[1] + 5); d["bha"] = (d["bel"][0] - 4 * sw + 2, d["bel"][1] + 4 - 3 * max(0.0, -sw))
    elif kind == "lumber":  # Arms hanging wide, barely swinging.
        d["fel"] = (fsh[0] + 4 + sw, fsh[1] + 6); d["fha"] = (d["fel"][0] + 2 + sw, d["fel"][1] + 6)
        d["bel"] = (bsh[0] - 4 - sw, bsh[1] + 6); d["bha"] = (d["bel"][0] - 2 - sw, d["bel"][1] + 6)
    else:                   # Charging: front shoulder down, arms tucked in.
        d["fel"] = (fsh[0] + 3, fsh[1] + 6); d["fha"] = (d["fel"][0] + 5, d["fel"][1] - 1)
        d["bel"] = (bsh[0] - 4 * sw, bsh[1] + 6); d["bha"] = (d["bel"][0] + 4, d["bel"][1] - 3)
    return d

STYLE_WALK_FRAMES = 6
for kind in ("strut", "lumber", "charge"):
    for i in range(STYLE_WALK_FRAMES):
        POSES.append((f"{kind}_{i}", style_cycle(i / STYLE_WALK_FRAMES, kind)))

POSES += [
    # Knife-edge chop: open hand raised back high, then swung flat across the chest.
    ("chop_wind", P(head=(23, 11), neck=(23, 18), fsh=(24, 19), fel=(21, 12), fha=(17, 7), bsh=(22, 19),
                    bel=(28, 24), bha=(32, 22), bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    ("chop",      P(head=(27, 11), neck=(26, 18), hip=(23, 31), fsh=(28, 19), fel=(34, 20), fha=(42, 22), bsh=(24, 19),
                    bel=(19, 24), bha=(16, 27), bkn=(19, 38), bft=(15, 45), fkn=(30, 38), fft=(33, 45))),
    ("chop_follow", P(head=(27, 12), neck=(26, 19), hip=(23, 31), fsh=(27, 20), fel=(31, 26), fha=(34, 32), bsh=(24, 20),
                    bel=(19, 25), bha=(17, 29), bkn=(19, 38), bft=(15, 45), fkn=(30, 38), fft=(33, 45))),
    # Double axe handle: both fists clubbed together overhead, then brought down.
    ("hammer_wind", P(head=(23, 12), neck=(23, 19), fsh=(26, 19), bsh=(21, 19), fel=(30, 11), fha=(26, 3),
                    bel=(17, 12), bha=(23, 3), bkn=(20, 38), bft=(17, 45), fkn=(28, 38), fft=(31, 45))),
    ("hammer",    P(head=(28, 13), neck=(26, 19), hip=(23, 31), fsh=(28, 20), bsh=(25, 20), fel=(33, 19), fha=(39, 25),
                    bel=(31, 21), bha=(38, 25), bkn=(17, 38), bft=(13, 45), fkn=(31, 38), fft=(35, 45))),
    # Haymaker: fist cocked back by the ear, then a long right with the whole body behind it.
    ("haymaker_wind", P(head=(22, 11), neck=(23, 18), fsh=(24, 19), fel=(19, 22), fha=(18, 15), bsh=(22, 19),
                    bel=(28, 22), bha=(32, 18), bkn=(18, 38), bft=(14, 45), fkn=(30, 38), fft=(33, 45))),
    ("haymaker",  P(head=(29, 12), neck=(27, 19), hip=(23, 31), fsh=(29, 20), fel=(36, 18), fha=(44, 16), bsh=(25, 20),
                    bel=(21, 25), bha=(19, 21), bkn=(17, 38), bft=(13, 45), fkn=(31, 38), fft=(35, 45))),
    # Superkick: knee chambered high, then the foot snapped up to the jaw, leaning way back.
    ("superkick_wind", P(head=(20, 10), neck=(21, 17), fsh=(23, 18), bsh=(19, 18), fel=(25, 24), fha=(29, 20),
                    bel=(16, 22), bha=(12, 25), bkn=(23, 38), bft=(22, 45), fkn=(31, 24), fft=(29, 32))),
    ("superkick", P(head=(16, 12), neck=(18, 18), hip=(24, 30), bsh=(16, 19), fsh=(20, 18), fel=(14, 23), fha=(10, 26),
                    bel=(13, 17), bha=(9, 13), bhip=(23, 31), bkn=(23, 38), bft=(23, 45), fhip=(25, 30), fkn=(33, 22), fft=(42, 15))),
    # A boxer's quick jab, the back fist kept up at the chin.
    ("shuffle_jab", P(head=(26, 11), neck=(25, 18), hip=(23, 30), fsh=(27, 19), fel=(35, 17), fha=(42, 16), bsh=(23, 19),
                    bel=(26, 25), bha=(29, 16), bhip=(22, 31), fhip=(24, 31), bkn=(20, 38), bft=(17, 45), fkn=(30, 38), fft=(33, 45))),
    # Kip-up: rocked back on the shoulders, legs over the head...
    ("kip_tuck",  P(head=(36, 42), neck=(31, 40), hip=(25, 33), bsh=(31, 40), fsh=(32, 41), fel=(36, 37), fha=(38, 40),
                    bel=(35, 36), bha=(37, 39), bhip=(25, 33), bkn=(29, 26), bft=(36, 24), fhip=(26, 34), fkn=(31, 28), fft=(37, 27),
                    eye=(0, -3), hair="right")),
    # ...then springing up off the hands, feet swinging under.
    ("kip_spring", P(head=(27, 18), neck=(25, 24), hip=(21, 31), fsh=(26, 25), bsh=(24, 25), fel=(30, 18), fha=(33, 12),
                    bel=(27, 19), bha=(30, 13), bhip=(21, 32), bkn=(26, 37), bft=(22, 43), fhip=(22, 32), fkn=(28, 38), fft=(24, 44))),
    # A handful of worms held up to the mouth (drawn only if the look has worms).
    ("worm_eat",  P(head=(24, 11), fel=(31, 18), fha=(28, 12), bel=(20, 24), bha=(25, 27), prop="worms",
                    bkn=(20, 38), bft=(18, 45), fkn=(28, 38), fft=(30, 45))),
    # Head back, spitting a mouthful of water up into the lights.
    ("spit",      P(head=(22, 10), neck=(23, 17), fel=(30, 17), fha=(25, 13), bel=(18, 24), bha=(17, 30), prop="water",
                    bkn=(20, 38), bft=(18, 45), fkn=(28, 38), fft=(30, 45))),
    # A sledgehammer wound up behind the head, then swung (if the look carries one).
    ("sledge_up", P(head=(22, 11), neck=(23, 18), hip=(24, 31), fsh=(24, 19), fel=(21, 11), fha=(16, 13),
                    bsh=(22, 19), bel=(20, 12), bha=(16, 14), bkn=(21, 38), bft=(19, 45), fkn=(28, 38), fft=(30, 45),
                    prop="sledge")),
    ("sledge_swing", P(head=(26, 11), neck=(25, 18), fel=(30, 15), fha=(36, 16), bel=(29, 16), bha=(35, 17),
                    bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45), prop="sledge")),
    # A drill sergeant's salute, the other arm stiff at the side.
    ("salute",    P(head=(24, 10), fel=(31, 15), fha=(28, 7), bel=(22, 25), bha=(22, 31),
                    bkn=(21, 38), bft=(20, 45), fkn=(27, 38), fft=(28, 45))),
]
POSES += [
    # Archetypes' own moves (scripts/archetypes.gd).
    # Cruiserweight: spinning heel kick, turning away (back of the head to us)...
    ("spin_kick_wind", P(head=(24, 12), neck=(24, 19), hip=(24, 31), fsh=(25, 20), bsh=(22, 20), fel=(21, 24), fha=(19, 20),
                    bel=(27, 24), bha=(29, 20), bhip=(23, 31), bkn=(21, 38), bft=(22, 45), fhip=(25, 31), fkn=(30, 33),
                    fft=(27, 40), eye=None)),
    # ...and coming round, leaning away, the back heel whipped out high.
    ("spin_kick", P(head=(14, 14), neck=(18, 19), hip=(24, 30), bsh=(17, 20), fsh=(19, 19), bel=(13, 25), bha=(10, 29),
                    fel=(15, 24), fha=(12, 20), bhip=(24, 30), bkn=(34, 24), bft=(44, 19), fhip=(24, 31), fkn=(24, 38), fft=(24, 45))),
    # Flying knee: off the ground, knee driven up, the other leg trailing.
    ("running_knee", P(head=(28, 10), neck=(26, 17), hip=(22, 29), fsh=(27, 18), bsh=(24, 18), fel=(22, 22), fha=(18, 18),
                    bel=(29, 23), bha=(33, 19), bhip=(21, 30), bkn=(15, 35), bft=(9, 39), fhip=(23, 30), fkn=(33, 24), fft=(31, 33))),
    # High Flyer: crossbody, flat out sideways, arms spread.
    ("crossbody", P(head=(40, 24), neck=(34, 25), hip=(19, 27), bsh=(33, 24), fsh=(34, 26), fel=(36, 17), fha=(40, 11),
                    bel=(37, 32), bha=(43, 36), bhip=(19, 27), bkn=(11, 25), bft=(4, 27), fhip=(19, 28), fkn=(12, 31),
                    fft=(5, 32), eye=(1, -2), hair="right")),
    # Headfirst dive, arms out in front.
    ("dive",      P(head=(38, 28), neck=(33, 27), hip=(18, 25), bsh=(32, 26), fsh=(33, 28), fel=(39, 25), fha=(45, 24),
                    bel=(38, 29), bha=(44, 30), bhip=(18, 25), bkn=(11, 22), bft=(4, 20), fhip=(18, 26), fkn=(11, 26),
                    fft=(4, 25), eye=None, hair="right")),
    # Flying forearm: leaping, forearm first, legs tucked behind.
    ("forearm_leap", P(head=(30, 13), neck=(28, 19), hip=(21, 29), fsh=(29, 20), bsh=(26, 20), fel=(36, 19), fha=(41, 14),
                    bel=(22, 24), bha=(19, 20), bhip=(20, 30), bkn=(14, 34), bft=(10, 41), fhip=(22, 30), fkn=(26, 36), fft=(20, 41))),
    # Technician: European uppercut, the forearm driven up under the chin.
    ("euro_uppercut", P(head=(26, 11), neck=(25, 18), hip=(23, 31), fsh=(27, 19), fel=(33, 19), fha=(35, 10), bsh=(23, 19),
                    bel=(19, 24), bha=(18, 29), bkn=(20, 38), bft=(17, 45), fkn=(29, 38), fft=(32, 45))),
    # Drop toe hold: dropped flat, reaching for their ankles.
    ("toe_hold",  P(head=(36, 38), neck=(30, 40), hip=(17, 41), bsh=(29, 40), fsh=(30, 41), bel=(35, 43), bha=(42, 44),
                    fel=(36, 44), fha=(44, 45), bhip=(17, 41), bkn=(10, 42), bft=(4, 40), fhip=(17, 42), fkn=(10, 44),
                    fft=(4, 43), eye=(1, 1))),
    # Full nelson from behind, for the dragon suplex.
    ("full_nelson", P(head=(23, 11), neck=(23, 18), fsh=(26, 19), bsh=(22, 19), fel=(32, 20), fha=(31, 12),
                    bel=(30, 21), bha=(29, 12), bkn=(20, 38), bft=(17, 45), fkn=(28, 38), fft=(31, 45))),
    # Bruiser: discus lariat, spun right round, the arm trailing behind.
    ("discus_wind", P(head=(23, 12), neck=(23, 19), hip=(24, 31), fsh=(22, 20), bsh=(25, 20), fel=(15, 21), fha=(8, 22),
                    bel=(28, 25), bha=(31, 28), bkn=(19, 38), bft=(15, 45), fkn=(29, 38), fft=(32, 45), eye=None)),
    # Headbutt: hands on their head, pulled back...
    ("head_smash_wind", P(head=(21, 10), neck=(22, 17), hip=(23, 31), fsh=(25, 19), bsh=(22, 19), fel=(31, 20), fha=(37, 15),
                    bel=(29, 21), bha=(36, 14), bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # ...and the forehead driven in.
    ("head_smash", P(head=(33, 11), neck=(28, 17), hip=(23, 31), fsh=(29, 19), bsh=(26, 19), fel=(34, 22), fha=(38, 15),
                    bel=(31, 22), bha=(37, 14), bkn=(18, 38), bft=(15, 45), fkn=(30, 38), fft=(33, 45))),
    # Powerhouse: forearm cocked across the body...
    ("forearm_wind", P(head=(23, 11), neck=(23, 18), fsh=(24, 19), fel=(18, 16), fha=(22, 12), bsh=(22, 19),
                    bel=(28, 23), bha=(32, 20), bkn=(19, 38), bft=(16, 45), fkn=(29, 38), fft=(32, 45))),
    # ...and clubbed across the jaw.
    ("forearm_smash", P(head=(28, 12), neck=(26, 19), hip=(23, 31), fsh=(28, 20), fel=(36, 17), fha=(40, 22), bsh=(24, 20),
                    bel=(20, 25), bha=(18, 29), bkn=(18, 38), bft=(14, 45), fkn=(31, 38), fft=(34, 45))),
    # Shoulder tackle: bent low, shoulder first.
    ("shoulder_tackle", P(head=(34, 18), neck=(30, 22), hip=(19, 31), fsh=(31, 22), bsh=(28, 23), fel=(29, 29), fha=(33, 32),
                    bel=(25, 29), bha=(29, 33), bhip=(19, 32), bkn=(13, 38), bft=(8, 45), fhip=(20, 32), fkn=(28, 37), fft=(31, 45))),
    # Giant: overhand chop, the arm straight up...
    ("giant_chop_wind", P(head=(23, 11), neck=(23, 18), fsh=(25, 19), fel=(25, 11), fha=(22, 4), bsh=(22, 19),
                    bel=(28, 24), bha=(31, 21), bkn=(20, 38), bft=(17, 45), fkn=(28, 38), fft=(31, 45))),
    # ...and brought down on their chest.
    ("giant_chop", P(head=(27, 12), neck=(26, 19), hip=(23, 31), fsh=(28, 20), fel=(35, 23), fha=(40, 30), bsh=(24, 20),
                    bel=(20, 24), bha=(17, 27), bkn=(18, 38), bft=(14, 45), fkn=(31, 38), fft=(34, 45))),
]
POSES += [
    # Pins. Flat on the back for the count, the near leg hooked up toward the chest.
    ("pinned",    P(head=(38, 41), neck=(31, 43), hip=(17, 43), bsh=(30, 42), bel=(25, 40), bha=(21, 40), fsh=(31, 43),
                    fel=(34, 39), fha=(37, 36), bhip=(17, 43), bkn=(10, 42), bft=(3, 42), fhip=(17, 42), fkn=(16, 31),
                    fft=(10, 22), eye=(0, -3), hair="right")),
    # The cover: knees down beside their head, chest across their chest,
    # facing their legs, the front arm hooking the leg (drawn facing it).
    ("pin_cover", P(head=(38, 31), neck=(32, 35), hip=(18, 39), bsh=(31, 36), bel=(35, 41), bha=(39, 44), fsh=(32, 35),
                    fel=(37, 36), fha=(41, 31), bhip=(17, 39), bkn=(21, 45), bft=(12, 46), fhip=(19, 40), fkn=(25, 45),
                    fft=(17, 46), eye=(2, 0))),
    # Rolled up in a cradle: shoulders down, hips up, legs folded back over the head.
    ("cradled",   P(head=(39, 43), neck=(33, 42), hip=(23, 34), bsh=(32, 41), bel=(28, 44), bha=(22, 45), fsh=(33, 42),
                    fel=(36, 45), fha=(31, 46), bhip=(22, 34), bkn=(28, 25), bft=(36, 19), fhip=(24, 34), fkn=(30, 26),
                    fft=(38, 21), eye=(0, -3), hair="right")),
    # ...and kneeling on them for it, leaning over the legs, arms wrapped round them.
    ("pin_cradle", P(head=(33, 27), neck=(28, 30), hip=(16, 37), bsh=(27, 31), bel=(31, 35), bha=(34, 30), fsh=(28, 30),
                    fel=(33, 34), fha=(35, 28), bhip=(15, 37), bkn=(15, 45), bft=(7, 46), fhip=(17, 38), fkn=(20, 45),
                    fft=(12, 46))),
    # Crawling for the ropes in a submission (head points the way they crawl).
    # Face down: reach the near arm out ahead, drag up to it, then the far arm.
    ("crawl_reach", P(head=(35, 39), neck=(29, 41), hip=(14, 43), bsh=(27, 41), bel=(28, 46), bha=(31, 46), fsh=(29, 41),
                    fel=(37, 36), fha=(45, 40), bhip=(14, 43), bkn=(7, 43), bft=(1, 42), fhip=(15, 43), fkn=(13, 37),
                    fft=(5, 44), eye=(2, 0), hair="top")),
    ("crawl_pull", P(head=(39, 41), neck=(33, 43), hip=(18, 43), bsh=(31, 42), bel=(32, 46), bha=(36, 46), fsh=(33, 42),
                    fel=(38, 36), fha=(41, 45), bhip=(18, 43), bkn=(11, 44), bft=(4, 43), fhip=(18, 44), fkn=(11, 45),
                    fft=(4, 44), eye=None, hair="top")),
    ("crawl_reach_b", P(head=(35, 39), neck=(29, 41), hip=(14, 43), bsh=(27, 41), bel=(36, 36), bha=(45, 40), fsh=(29, 41),
                    fel=(30, 46), fha=(26, 46), bhip=(14, 43), bkn=(13, 37), bft=(5, 44), fhip=(15, 43), fkn=(7, 44),
                    fft=(1, 44), eye=(2, 0), hair="top")),
    # Face up (a leg lock): reach back over the head, then heave yourself along on your back.
    ("crawl_back_reach", P(head=(35, 40), neck=(29, 42), hip=(15, 43), bsh=(28, 42), bel=(35, 34), bha=(42, 37), fsh=(29, 42),
                    fel=(37, 33), fha=(45, 37), bhip=(15, 43), bkn=(12, 34), bft=(7, 44), fhip=(15, 44), fkn=(14, 35),
                    fft=(9, 45), eye=(0, -3), hair="right")),
    ("crawl_back_pull", P(head=(39, 39), neck=(33, 42), hip=(20, 43), bsh=(32, 42), bel=(34, 37), bha=(37, 45), fsh=(33, 42),
                    fel=(36, 36), fha=(40, 45), bhip=(20, 43), bkn=(13, 42), bft=(6, 43), fhip=(20, 44), fkn=(13, 44),
                    fft=(6, 45), eye=(0, -3), hair="right")),
    # On the knees in a sleeper or a clutch: one hand stretched out for the ropes.
    ("kneel_reach", P(head=(28, 19), neck=(25, 25), hip=(23, 37), fsh=(27, 27), bsh=(23, 27), fel=(35, 26), fha=(43, 28),
                    bel=(29, 32), bha=(27, 26), fhip=(24, 38), fkn=(26, 45), fft=(18, 46), bhip=(22, 38),
                    bkn=(23, 45), bft=(15, 46))),
]

def ink(img, a, b, col, ks=(0.25, 0.55, 0.85)):  # Tattoo ink: a few marks down a limb or the chest.
    for k in ks:
        x, y = int(a[0] + (b[0] - a[0]) * k), int(a[1] + (b[1] - a[1]) * k)
        for yy in (y, y + 1):
            if 0 <= x < S and 0 <= yy < S and img.getpixel((x, yy))[3]:
                img.putpixel((x, yy), col)

def cuff(img, el, ha, col):  # A band of wrist tape three quarters of the way down the forearm.
    disc(img, el[0] + (ha[0] - el[0]) * 0.75, el[1] + (ha[1] - el[1]) * 0.75, 2.2, col)

BELTS = {  # Same as Titles.LOOKS: strap, plate, plate shadow, stone, edge stitching.
    "world": ((28, 24, 32, 255), (240, 198, 64, 255), (168, 122, 28, 255), (220, 30, 44, 255), (200, 150, 40, 255)),
    "tv": ((40, 80, 190, 255), (205, 212, 226, 255), (118, 128, 146, 255), (90, 200, 255, 255), None),
    "house": ((110, 66, 36, 255), (214, 140, 80, 255), (140, 84, 44, 255), (70, 170, 80, 255), None),
    "tag": ((150, 24, 32, 255), (240, 198, 64, 255), (168, 122, 28, 255), (240, 240, 246, 255), None),
    "hardcore": ((44, 40, 40, 255), (160, 164, 170, 255), (92, 94, 100, 255), (170, 20, 24, 255), (150, 150, 146, 255)),
}
def belt(img, neck, hip, torso, cols):  # Strap round the waist, plate on the front, stone in the middle.
    strap, plate, plate_d, gem, trim = cols
    L = max(math.hypot(neck[0] - hip[0], neck[1] - hip[1]), 1.0)
    ux, uy = (neck[0] - hip[0]) / L, (neck[1] - hip[1]) / L
    fx, fy = -uy, ux
    half = torso / 2.0
    for y in range(S):
        for x in range(S):
            a = (x - hip[0]) * ux + (y - hip[1]) * uy
            c = (x - hip[0]) * fx + (y - hip[1]) * fy
            if 1.5 <= a <= 6.5 and half - 4.5 <= c <= half + 1.0:
                rim = a < 2.5 or a > 5.5 or c < half - 3.5
                stone = 3.5 <= a < 4.5 and half - 2.5 <= c < half - 1.0
                img.putpixel((x, y), gem if stone else (plate_d if rim else plate))
            elif 2.5 <= a <= 5.5 and abs(c) <= half + 0.6:
                edge = trim and (a < 3.3 or a > 4.7)  # Gold stitching, so a black strap shows on black trunks.
                img.putpixel((x, y), trim if edge else strap)

def draw(pose, trunks, boots, mask, look=None):
    look = look or {}
    skin, skin_d = look.get("skin", SKIN), look.get("skin_d", SKIN_D)
    hair_col = look.get("hair_color", HAIR)
    torso = look.get("torso", 10)
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    p = pose
    tr_d = tuple(int(c * 0.7) for c in trunks[:3]) + (255,)
    # Back limbs (darker), torso, front limbs.
    seg(img, p["bsh"], p["bel"], 4, skin_d); seg(img, p["bel"], p["bha"], 4, skin_d)
    seg(img, p["bhip"], p["bkn"], 5, skin_d); seg(img, p["bkn"], p["bft"], 5, skin_d); seg(img, ((p["bkn"][0]+p["bft"][0])/2, (p["bkn"][1]+p["bft"][1])/2), p["bft"], 5, boots)
    if look.get("jacket"):  # Sleeves.
        seg(img, p["bsh"], p["bel"], 4, tuple(int(c * 0.78) for c in look["jacket"][:3]) + (255,))
        seg(img, p["bel"], ((p["bel"][0] * 2 + p["bha"][0]) / 3, (p["bel"][1] * 2 + p["bha"][1]) / 3), 4,
            tuple(int(c * 0.78) for c in look["jacket"][:3]) + (255,))
    if look.get("tattoos"):  # Sleeves of ink.
        ink(img, p["bsh"], p["bel"], look["tattoos"]); ink(img, p["bel"], p["bha"], look["tattoos"], (0.3,))
    if look.get("cuffs"):  # The back wrist's tape goes on now, so the torso and front arm cover it.
        cuff(img, p["bel"], p["bha"], tuple(int(c * 0.78) for c in look["cuffs"][:3]) + (255,))
    if look.get("pants"):
        seg(img, p["bhip"], p["bkn"], 5, tuple(int(c * 0.75) for c in trunks[:3]) + (255,))
        seg(img, p["bkn"], ((p["bkn"][0]+p["bft"][0])/2, (p["bkn"][1]+p["bft"][1])/2), 5, tuple(int(c * 0.75) for c in trunks[:3]) + (255,))
    seg(img, p["neck"], p["hip"], torso, look.get("jacket", skin))
    if look.get("jacket"):  # Shirt and tie down the front.
        nx0, ny0 = p["neck"]; hx0, hy0 = p["hip"]
        for i in range(8):
            t = i / 10
            x, y = int(nx0 + (hx0 - nx0) * t + 2), int(ny0 + (hy0 - ny0) * t)
            if 0 <= x < S and 0 <= y < S:
                img.putpixel((x, y), look.get("tie", (240, 240, 240, 255)) if i > 1 else (240, 240, 240, 255))
    # trunks: lower part of torso + top of legs
    hx, hy = p["hip"]; nx, ny = p["neck"]
    L = math.hypot(nx - hx, ny - hy) or 1.0
    seg(img, (hx + (nx - hx) * 3 / L, hy + (ny - hy) * 3 / L), (hx, hy), torso, trunks)
    seg(img, p["bhip"], (p["bhip"][0] + (p["bkn"][0] - p["bhip"][0]) * 0.3, p["bhip"][1] + (p["bkn"][1] - p["bhip"][1]) * 0.3), 5, tr_d)
    if look.get("chest_tattoo"):  # A big piece down the middle of the chest.
        ink(img, p["neck"], p["hip"], look["chest_tattoo"], (0.08, 0.18, 0.28))
        ink(img, (p["neck"][0] - 2, p["neck"][1]), (p["hip"][0] - 2, p["hip"][1]), look["chest_tattoo"], (0.12,))
        ink(img, (p["neck"][0] + 2, p["neck"][1]), (p["hip"][0] + 2, p["hip"][1]), look["chest_tattoo"], (0.12,))
    leg = trunks if look.get("pants") else skin
    seg(img, p["fhip"], p["fkn"], 5, leg); seg(img, p["fkn"], p["fft"], 5, leg); seg(img, ((p["fkn"][0]+p["fft"][0])/2, (p["fkn"][1]+p["fft"][1])/2), p["fft"], 5, boots)
    seg(img, p["fhip"], (p["fhip"][0] + (p["fkn"][0] - p["fhip"][0]) * 0.3, p["fhip"][1] + (p["fkn"][1] - p["fhip"][1]) * 0.3), 5, trunks)
    if look.get("belt") in BELTS:  # A champion: the title round the waist (scripts/titles.gd has the colors).
        belt(img, p["neck"], p["hip"], torso, BELTS[look["belt"]])
    disc(img, p["head"][0], p["head"][1], 4.6, mask if mask else look.get("paint", skin))  # paint: face paint
    hx, hy = p["head"]
    eye = p.get("eye", (2, -1))
    pose_hair = p.get("hair", "top")
    upright = pose_hair == "top"   # Standing poses: the face looks right, the top of the head is up.
    def px(x, y, col, only_on_body=False):
        x, y = int(hx + x), int(hy + y)
        if 0 <= x < S and 0 <= y < S and (not only_on_body or img.getpixel((x, y))[3]):
            img.putpixel((x, y), col)
    if mask:  # luchador mask: eye holes, maybe with a trim around them
        if eye:
            if look.get("mask_trim") and upright:
                for dx in range(eye[0] - 1, eye[0] + 3):
                    px(dx, eye[1] - 1, look["mask_trim"], True); px(dx, eye[1] + 1, look["mask_trim"], True)
                for dy in range(-4, 4):
                    px(-1, dy, look["mask_trim"], True)  # stripe over the top
            px(eye[0], eye[1], (255, 255, 255, 255)); px(eye[0] + 1, eye[1], (255, 255, 255, 255))
        if look.get("mask_hair") and pose_hair == "top":  # Long hair out the back of the mask.
            for dx in (-5, -4):
                for dy in range(0, 6):
                    px(dx, dy, hair_col)
    else:
        style = look.get("hair", "top")
        if style != "none":
            if pose_hair == "top":
                top = [(dx, dy) for dx in range(-4, 3) for dy in (-4, -3)]
                back = [(dx, dy) for dx in (-5, -4, -3) for dy in range(-1, 5)]  # "sides": bald on top, long at the back
                pomp = top + [(dx, -5) for dx in range(-3, 4)] + [(3, -4), (4, -4), (-4, -1), (-4, 0), (-4, 1), (0, 0), (0, 1), (0, 2)]
                cells = top if style == "top" else back if style == "sides" else pomp if style == "pompadour" \
                    else top + back + [(-5, 5), (-4, 6)]
            elif pose_hair == "right":
                top = [(dx, dy) for dx in (3, 4) for dy in range(-3, 4)]
                back = [(dx, dy) for dx in range(-1, 6) for dy in (3, 4, 5)]
                cells = top if style == "top" else back if style == "sides" else top + back
            else:
                cells = []
            for dx, dy in cells:
                px(dx, dy, hair_col, style not in ("sides", "pompadour") or dy > -5)
        if eye and upright and look.get("eye_paint"):  # Painted around the eye, the eye itself white.
            for dx in (-1, 0, 1, 2):
                for dy in (-1, 0, 1):
                    px(eye[0] + dx, eye[1] + dy, look["eye_paint"], True)
        if eye:
            px(eye[0], eye[1], (255, 255, 255, 255) if upright and look.get("eye_paint") else OUTLINE)
        if upright and eye:
            if look.get("eyebrow"):  # One eyebrow raised high.
                px(eye[0], eye[1] - 2, OUTLINE); px(eye[0] + 1, eye[1] - 3, OUTLINE)
            if look.get("mustache"):  # Horseshoe mustache.
                m = look["mustache"]
                for dx in range(1, 5):
                    px(dx, 1, m)
                for dy in (2, 3, 4):
                    px(1, dy, m); px(4, dy, m)
            if look.get("beard"):
                for dx in range(0, 4):
                    px(dx, 3, look["beard"]); px(dx, 4, look["beard"])
            if look.get("glasses"):
                for dx in range(0, 5):
                    px(dx, -1, look["glasses"])
                px(3, -1, (255, 255, 255, 255))
            if look.get("hat"):  # Cowboy hat: a wide brim and a crown.
                for dx in range(-7, 7):
                    px(dx, -4, look["hat"])
                for dy in (-7, -6, -5):
                    for dx in range(-3, 4):
                        px(dx, dy, look["hat"])
                for dx in range(-3, 4):
                    px(dx, -5, look.get("hat_band", look["hat"]))
    seg(img, p["fsh"], p["fel"], 4, skin); seg(img, p["fel"], p["fha"], 4, skin)
    if look.get("jacket"):
        seg(img, p["fsh"], p["fel"], 4, look["jacket"])
        seg(img, p["fel"], ((p["fel"][0] * 2 + p["fha"][0]) / 3, (p["fel"][1] * 2 + p["fha"][1]) / 3), 4, look["jacket"])
    if look.get("tattoos") and not look.get("jacket"):
        ink(img, p["fsh"], p["fel"], look["tattoos"]); ink(img, p["fel"], p["fha"], look["tattoos"], (0.3,))
    prop = p.get("prop")
    if prop == "cans" and look.get("cans"):  # A can in each fist.
        for h in (p["fha"], p["bha"]):
            for dy in (-3, -2, -1, 0):
                for dx in (-1, 0, 1):
                    img.putpixel((int(h[0] + dx), int(h[1] + dy)), look["cans"] if dy > -3 else (225, 228, 235, 255))
    if prop in ("snake_held", "snake_drape") and look.get("snake"):
        # A big snake: held up between the hands, or laid out over the mat in front.
        a, b = (p["bha"], p["fha"])
        pts = [(a[0] - 2, a[1] + 6), (a[0], a[1]), ((a[0] + b[0]) / 2, min(a[1], b[1]) - 3), (b[0], b[1]), (b[0] + 4, b[1] - 3)] \
            if prop == "snake_held" else [(a[0], a[1]), (b[0] + 1, b[1] + 3), (b[0] + 5, b[1] + 6), (b[0] - 2, 46), (S - 2, 45)]
        for i in range(len(pts) - 1):
            seg(img, pts[i], pts[i + 1], 3, look["snake"])
        for i in range(len(pts) - 1):  # Diamond markings down its back.
            m = ((pts[i][0] + pts[i + 1][0]) / 2, (pts[i][1] + pts[i + 1][1]) / 2)
            if 0 <= m[0] < S and 0 <= m[1] < S:
                img.putpixel((int(m[0]), int(m[1])), look.get("snake_mark", (240, 210, 70, 255)))
        tip = pts[-1]
        disc(img, tip[0], tip[1], 2.0, look["snake"])
        if 0 <= tip[0] + 1 < S and 0 <= tip[1] - 1 < S:
            img.putpixel((int(tip[0] + 1), int(tip[1] - 1)), OUTLINE)
    if prop and prop.startswith("guitar") and look.get("guitar"):
        body, wood = look["guitar"], (70, 45, 30, 255)
        if prop == "guitar":       # Body at the hip, neck up and forward.
            seg(img, (30, 29), (42, 19), 2, wood)
            disc(img, 27, 31, 4.2, body); disc(img, 27, 31, 1.2, OUTLINE)
        elif prop == "guitar_back":  # Raised behind the head.
            seg(img, (17, 13), (25, 21), 2, wood)
            disc(img, 11, 8, 4.5, body); disc(img, 11, 8, 1.2, OUTLINE)
        else:                      # Smashed: a broken neck and flying splinters.
            seg(img, p["fha"], (42, 20), 2, wood)
            for x, y in ((43, 15), (45, 18), (41, 13), (46, 22), (44, 25), (40, 17), (47, 16)):
                img.putpixel((x, y), body)
    if prop == "water":  # A spray of water up into the lights.
        for x, y in ((25, 5), (27, 3), (29, 2), (31, 2), (33, 3), (26, 2), (28, 0), (30, 0), (32, 1), (35, 4)):
            img.putpixel((x, y), (180, 220, 255, 255))
    if prop == "sledge" and look.get("sledge"):  # A sledgehammer, carrying on from the forearm.
        el, h = p["fel"], p["fha"]
        d = math.hypot(h[0] - el[0], h[1] - el[1]) or 1.0
        tip = (h[0] + (h[0] - el[0]) / d * 10, h[1] + (h[1] - el[1]) / d * 10)
        seg(img, h, tip, 2, (110, 75, 45, 255))
        disc(img, tip[0], tip[1], 2.6, look["sledge"])
    if prop == "worms" and look.get("worms"):  # Worms wriggling out of each fist.
        for h, k in ((p["fha"], 0), (p["bha"], 1)):
            for dx, dy in ((-1, 1), (0, 2), (1, 1), (0, 3), (-1, 4), (1, 4), (2, 3))[k::1 + k]:
                x, y = int(h[0] + dx), int(h[1] + dy)
                if 0 <= x < S and 0 <= y < S:
                    img.putpixel((x, y), look["worms"])
    if prop == "sock" and look.get("sock"):  # A grubby sock puppet on the hand.
        h = p["fha"]
        disc(img, h[0] + 1, h[1], 2.8, look["sock"])
        img.putpixel((int(h[0] + 2), int(h[1] - 1)), OUTLINE)
    if look.get("cuffs"):  # Fringed arm bands / wrist tape.
        cuff(img, p["fel"], p["fha"], look["cuffs"])
    return outline(img)

LOOKS = {}  # Every sheet's colors and look, saved to looks.json for the in-game wrestler maker.
# A sheet is a grid of frames COLS across (one long row is too wide for phone
# GPUs), read in order left to right, then down (WrestlerView.use_sheet()).
COLS = 16  # WrestlerView.SHEET_COLS
def blank_sheet():
    return Image.new("RGBA", (S * COLS, S * -(-len(POSES) // COLS)), (0, 0, 0, 0))

def at(i):  # Where frame i goes on a sheet.
    return ((i % COLS) * S, (i // COLS) * S)

def sheet(name, trunks, boots, mask=None, look=None):
    LOOKS[name] = {"trunks": trunks, "boots": boots, "mask": mask, "look": look or {}}
    out = blank_sheet()
    for i, (_, pose) in enumerate(POSES):
        out.paste(draw(pose, trunks, boots, mask, look), at(i))
    out.save(f"{OUT}/{name}.png")

sheet("wrestler_p1", (60, 120, 230, 255), (30, 40, 70, 255))
sheet("wrestler_p2", (220, 50, 50, 255), (60, 20, 20, 255), mask=(200, 40, 60, 255))
# Training punching bag: canvas-brown trunks, a blank sackcloth hood.
sheet("wrestler_bag", (150, 120, 80, 255), (90, 70, 50, 255), mask=(205, 185, 140, 255))

# The roster (scripts/roster.gd). Each has a main look and an alternate
# color for mirror matches. Original parody characters.
BLOND = (250, 225, 120, 255)
HANK = {"skin": (226, 158, 108, 255), "skin_d": (180, 118, 78, 255), "hair": "sides", "hair_color": BLOND,
        "mustache": BLOND, "torso": 12}
sheet("hank_a", (240, 200, 40, 255), (200, 30, 30, 255), look=HANK)
sheet("hank_b", (200, 30, 30, 255), (240, 200, 40, 255), look=HANK)
DUKE = {"skin": (232, 178, 136, 255), "hat": (245, 240, 250, 255), "hat_band": (230, 90, 170, 255),
        "glasses": (25, 20, 35, 255), "beard": (90, 60, 40, 255), "cuffs": (230, 90, 170, 255), "hair": "none"}
sheet("duke_a", (150, 60, 170, 255), (230, 90, 170, 255), look=DUKE)
sheet("duke_b", (40, 150, 150, 255), (240, 200, 60, 255), look=dict(DUKE, hat_band=(40, 150, 150, 255), cuffs=(240, 200, 60, 255), hat=(40, 40, 50, 255)))
RAYO = {"skin": (205, 145, 105, 255), "skin_d": (160, 108, 75, 255), "torso": 9, "mask_trim": (225, 225, 235, 255),
        "cuffs": (225, 225, 235, 255)}
sheet("rayo_a", (40, 120, 220, 255), (235, 235, 240, 255), mask=(40, 120, 220, 255), look=RAYO)
sheet("rayo_b", (210, 40, 50, 255), (30, 30, 35, 255), mask=(210, 40, 50, 255), look=dict(RAYO, mask_trim=(240, 200, 60, 255), cuffs=(240, 200, 60, 255)))
TAVITA = {"skin": (176, 116, 80, 255), "skin_d": (135, 86, 58, 255), "hair": "none", "eyebrow": True, "torso": 11,
           "cuffs": (30, 30, 35, 255)}
sheet("boulder_a", (35, 35, 40, 255), (35, 35, 40, 255), look=TAVITA)
sheet("boulder_b", (120, 30, 40, 255), (60, 60, 70, 255), look=dict(TAVITA, cuffs=(120, 30, 40, 255)))
# The legends update: five more, each a loose parody of a real legend.
COLOSSUS = {"skin": (236, 186, 150, 255), "skin_d": (190, 140, 108, 255), "hair": "none", "beard": (50, 40, 36, 255),
            "torso": 14}
sheet("colossus_a", (30, 30, 36, 255), (30, 30, 36, 255), look=COLOSSUS)
sheet("colossus_b", (170, 30, 40, 255), (40, 40, 46, 255), look=COLOSSUS)
CLOVER = {"skin": (240, 190, 150, 255), "skin_d": (196, 146, 110, 255), "hair": "none", "beard": (210, 90, 40, 255),
          "hat": (40, 150, 70, 255), "hat_band": (30, 30, 30, 255), "torso": 9}
sheet("clover_a", (40, 150, 70, 255), (30, 30, 30, 255), look=CLOVER)
sheet("clover_b", (240, 200, 40, 255), (40, 150, 70, 255), look=dict(CLOVER, hat=(240, 200, 40, 255), hat_band=(40, 150, 70, 255)))
SILAS = {"skin": (224, 170, 130, 255), "skin_d": (180, 126, 92, 255), "hair": "sides", "hair_color": (110, 78, 50, 255),
         "beard": (110, 78, 50, 255), "snake": (70, 130, 60, 255), "snake_mark": (235, 205, 80, 255)}
sheet("silas_a", (40, 110, 60, 255), (225, 225, 225, 255), look=SILAS)
sheet("silas_b", (90, 50, 130, 255), (30, 30, 36, 255), look=dict(SILAS, snake=(170, 120, 60, 255), snake_mark=(60, 40, 30, 255)))
HOLLIS = {"skin": (230, 172, 130, 255), "skin_d": (186, 128, 92, 255), "hair": "none", "beard": (120, 86, 60, 255),
         "cans": (70, 110, 200, 255), "torso": 11}
sheet("clint_a", (25, 25, 28, 255), (25, 25, 28, 255), look=HOLLIS)
sheet("clint_b", (235, 235, 235, 255), (30, 30, 36, 255), look=dict(HOLLIS, cans=(200, 40, 40, 255)))
WARDEN = {"skin": (206, 178, 160, 255), "skin_d": (160, 132, 118, 255), "hair": "long", "hair_color": (22, 18, 24, 255),
          "cuffs": (110, 50, 140, 255), "torso": 12}
sheet("digger_a", (28, 24, 32, 255), (28, 24, 32, 255), look=WARDEN)
sheet("digger_b", (90, 40, 120, 255), (28, 24, 32, 255), look=dict(WARDEN, cuffs=(30, 30, 36, 255), hair_color=(90, 40, 30, 255)))
# ...and ten more.
PLATINUM = (240, 238, 225, 255)
REX = {"skin": (236, 170, 130, 255), "skin_d": (190, 126, 92, 255), "hair": "top", "hair_color": PLATINUM,
       "cuffs": (240, 200, 60, 255)}
sheet("rex_a", (130, 40, 160, 255), (240, 200, 60, 255), look=REX)
sheet("rex_b", (30, 80, 170, 255), (240, 240, 240, 255), look=dict(REX, cuffs=(240, 240, 240, 255)))
MAGNUS = {"skin": (226, 168, 128, 255), "skin_d": (180, 124, 90, 255), "hair": "top", "hair_color": (45, 32, 26, 255),
           "beard": (45, 32, 26, 255), "torso": 15}
sheet("jacques_a", (30, 30, 36, 255), (30, 30, 36, 255), look=MAGNUS)
sheet("jacques_b", (40, 80, 60, 255), (30, 30, 36, 255), look=MAGNUS)
MANGLER = {"skin": (230, 176, 136, 255), "skin_d": (186, 130, 96, 255), "torso": 12, "hair": "sides",
           "hair_color": (90, 60, 40, 255), "sock": (235, 230, 215, 255)}
sheet("mangler_a", (110, 80, 55, 255), (35, 30, 28, 255), mask=(120, 85, 55, 255), look=MANGLER)
sheet("mangler_b", (60, 60, 66, 255), (35, 30, 28, 255), mask=(70, 70, 76, 255), look=dict(MANGLER, sock=(200, 60, 60, 255)))
SANTOS = {"skin": (210, 150, 106, 255), "skin_d": (166, 112, 76, 255), "hair": "top", "hair_color": (20, 16, 18, 255),
          "beard": (40, 30, 28, 255), "cuffs": (245, 200, 60, 255), "torso": 11}
sheet("santos_a", (30, 140, 140, 255), (30, 30, 36, 255), look=SANTOS)
sheet("santos_b", (240, 240, 240, 255), (30, 30, 36, 255), look=dict(SANTOS, cuffs=(200, 200, 210, 255)))
VALOR = {"skin": (234, 180, 140, 255), "skin_d": (190, 134, 98, 255), "hair": "top", "hair_color": (95, 65, 40, 255),
          "cuffs": (90, 200, 90, 255), "torso": 11}
sheet("hustle_a", (70, 110, 180, 255), (240, 240, 240, 255), look=VALOR)
sheet("hustle_b", (70, 110, 180, 255), (240, 140, 40, 255), look=dict(VALOR, cuffs=(240, 140, 40, 255)))
KAHU = {"skin": (200, 140, 100, 255), "skin_d": (156, 104, 72, 255), "hair": "long", "hair_color": (20, 16, 18, 255),
         "beard": (30, 24, 22, 255), "cuffs": (30, 30, 36, 255), "torso": 12}
sheet("ronan_a", (30, 30, 36, 255), (30, 30, 36, 255), look=KAHU)
sheet("ronan_b", (60, 90, 70, 255), (30, 30, 36, 255), look=KAHU)
GAGE = {"skin": (238, 178, 136, 255), "skin_d": (192, 132, 96, 255), "hair": "long", "hair_color": (230, 200, 110, 255),
          "torso": 10}
sheet("hayden_a", (230, 90, 160, 255), (240, 240, 240, 255), look=GAGE)
sheet("hayden_b", (30, 30, 36, 255), (200, 40, 50, 255), look=dict(GAGE, hair_color=(120, 80, 50, 255)))
BIGSBY = {"skin": (232, 176, 136, 255), "skin_d": (186, 130, 96, 255), "hair": "top", "hair_color": (150, 140, 135, 255),
          "jacket": (44, 52, 92, 255), "tie": (180, 30, 40, 255), "pants": True, "torso": 12}
sheet("mcmann_a", (44, 52, 92, 255), (20, 18, 20, 255), look=BIGSBY)
sheet("mcmann_b", (70, 50, 90, 255), (20, 18, 20, 255), look=dict(BIGSBY, jacket=(70, 50, 90, 255), tie=(240, 200, 60, 255)))
CHIP = {"skin": (234, 178, 136, 255), "skin_d": (190, 132, 96, 255), "hair": "top", "hair_color": (90, 60, 40, 255),
        "jacket": (30, 90, 180, 255), "tie": (30, 90, 180, 255), "pants": True}
sheet("shay_a", (40, 40, 48, 255), (240, 240, 240, 255), look=CHIP)
sheet("shay_b", (160, 30, 40, 255), (30, 30, 36, 255), look=dict(CHIP, jacket=(240, 240, 240, 255), tie=(240, 240, 240, 255)))
BRAM = {"skin": (232, 172, 130, 255), "skin_d": (186, 128, 92, 255), "hair": "long", "hair_color": (40, 28, 22, 255),
         "glasses": (240, 110, 180, 255), "torso": 10}
sheet("brent_a", (240, 110, 180, 255), (30, 30, 36, 255), look=BRAM)
sheet("brent_b", (30, 30, 36, 255), (240, 110, 180, 255), look=dict(BRAM, glasses=(25, 20, 35, 255)))
# ...and one more, by request.
JOHNNY = {"skin": (234, 180, 140, 255), "skin_d": (190, 134, 98, 255), "hair": "pompadour", "hair_color": (20, 16, 22, 255),
          "jacket": (240, 238, 230, 255), "tie": (240, 190, 50, 255), "pants": True, "guitar": (200, 50, 40, 255)}
sheet("johnny_a", (240, 238, 230, 255), (30, 30, 36, 255), look=JOHNNY)
sheet("johnny_b", (40, 40, 48, 255), (240, 238, 230, 255), look=dict(JOHNNY, jacket=(40, 40, 48, 255), guitar=(240, 200, 60, 255)))
# Two more, by request.
SPIKE = {"skin": (236, 186, 150, 255), "skin_d": (190, 140, 108, 255), "hair": "long", "hair_color": (24, 20, 22, 255),
         "beard": (30, 24, 22, 255), "tattoos": (40, 70, 120, 255), "cuffs": (240, 240, 240, 255), "torso": 10}
sheet("spike_a", (25, 25, 28, 255), (25, 25, 28, 255), look=SPIKE)
sheet("spike_b", (230, 200, 60, 255), (25, 25, 28, 255), look=dict(SPIKE, cuffs=(25, 25, 28, 255)))
BJORN = {"skin": (238, 182, 140, 255), "skin_d": (192, 136, 100, 255), "hair": "top", "hair_color": (235, 215, 140, 255),
         "beard": (150, 110, 60, 255), "chest_tattoo": (40, 44, 60, 255), "cuffs": (25, 25, 28, 255), "torso": 13}
sheet("bjorn_a", (25, 25, 28, 255), (25, 25, 28, 255), look=BJORN)
sheet("bjorn_b", (200, 30, 40, 255), (25, 25, 28, 255), look=dict(BJORN, cuffs=(200, 30, 40, 255)))
# ...and three more.
CREEPER = {"skin": (130, 86, 60, 255), "skin_d": (100, 64, 44, 255), "mask_trim": (240, 200, 60, 255),
           "worms": (250, 150, 175, 255), "pants": True, "torso": 11}
sheet("creeper_a", (30, 26, 30, 255), (30, 26, 30, 255), mask=(180, 30, 30, 255), look=CREEPER)
sheet("creeper_b", (120, 20, 24, 255), (30, 26, 30, 255), mask=(30, 26, 30, 255), look=dict(CREEPER, mask_trim=(200, 40, 40, 255)))
SARGE = {"skin": (232, 172, 130, 255), "skin_d": (186, 128, 92, 255), "hair": "none", "hat": (130, 100, 60, 255),
         "hat_band": (60, 45, 30, 255), "glasses": (40, 40, 46, 255), "pants": True, "torso": 13}
sheet("sarge_a", (85, 100, 55, 255), (25, 25, 28, 255), look=SARGE)
sheet("sarge_b", (150, 130, 90, 255), (25, 25, 28, 255), look=dict(SARGE, hat=(70, 85, 50, 255)))
VANCE = {"skin": (226, 170, 128, 255), "skin_d": (182, 126, 90, 255), "hair": "top", "hair_color": (70, 50, 36, 255),
         "tattoos": (30, 30, 40, 255), "torso": 11}
sheet("vance_a", (25, 25, 28, 255), (25, 25, 28, 255), look=VANCE)
sheet("vance_b", (110, 25, 35, 255), (25, 25, 28, 255), look=VANCE)
# ...and three more again.
WILDFIRE = {"skin": (236, 176, 130, 255), "skin_d": (190, 130, 94, 255), "hair": "long", "hair_color": (90, 60, 36, 255),
            "paint": (240, 200, 50, 255), "eye_paint": (200, 40, 120, 255), "cuffs": (240, 80, 170, 255), "torso": 13}
sheet("wildfire_a", (240, 80, 170, 255), (240, 200, 50, 255), look=WILDFIRE)
sheet("wildfire_b", (60, 200, 230, 255), (240, 80, 170, 255), look=dict(WILDFIRE, paint=(60, 200, 230, 255),
      eye_paint=(30, 30, 36, 255), cuffs=(240, 200, 50, 255)))
ROYCE = {"skin": (232, 174, 132, 255), "skin_d": (186, 130, 94, 255), "hair": "long", "hair_color": (150, 110, 60, 255),
          "sledge": (120, 120, 128, 255), "torso": 13}
sheet("hunter_a", (25, 25, 28, 255), (25, 25, 28, 255), look=ROYCE)
sheet("hunter_b", (120, 120, 128, 255), (25, 25, 28, 255), look=dict(ROYCE, hair_color=(40, 30, 24, 255)))
GLITTER = {"skin": (225, 180, 60, 255), "skin_d": (175, 135, 40, 255), "hair": "long", "hair_color": (245, 235, 200, 255),
           "eye_paint": (25, 22, 26, 255), "pants": True, "torso": 11}
sheet("glitter_a", (225, 180, 60, 255), (25, 22, 26, 255), look=GLITTER)
sheet("glitter_b", (200, 200, 210, 255), (25, 22, 26, 255), look=dict(GLITTER, skin=(205, 205, 215, 255), skin_d=(160, 160, 172, 255)))
# Eight more, by request.
INFERNO = {"skin": (226, 168, 128, 255), "skin_d": (182, 124, 90, 255), "mask_trim": (25, 22, 24, 255), "mask_hair": True,
           "hair_color": (25, 22, 24, 255), "cuffs": (25, 22, 24, 255), "torso": 14}
sheet("inferno_a", (170, 24, 30, 255), (25, 22, 24, 255), mask=(170, 24, 30, 255), look=INFERNO)
sheet("inferno_b", (25, 22, 24, 255), (170, 24, 30, 255), mask=(25, 22, 24, 255), look=dict(INFERNO, mask_trim=(170, 24, 30, 255)))
BRAKUS = {"skin": (196, 136, 96, 255), "skin_d": (152, 100, 68, 255), "hair": "top", "hair_color": (30, 24, 22, 255),
           "beard": (30, 24, 22, 255), "tattoos": (40, 40, 60, 255), "cuffs": (25, 25, 28, 255), "torso": 14}
sheet("bastion_a", (25, 25, 28, 255), (25, 25, 28, 255), look=BRAKUS)
sheet("bastion_b", (150, 30, 40, 255), (25, 25, 28, 255), look=dict(BRAKUS, cuffs=(150, 30, 40, 255)))
GUS = {"skin": (238, 180, 140, 255), "skin_d": (192, 134, 100, 255), "hair": "none", "torso": 12}
sheet("kirk_a", (200, 30, 40, 255), (240, 240, 240, 255), look=dict(GUS, cuffs=(40, 70, 180, 255)))
sheet("kirk_b", (40, 70, 180, 255), (240, 240, 240, 255), look=dict(GUS, cuffs=(200, 30, 40, 255)))
ZIGGY = {"skin": (238, 182, 140, 255), "skin_d": (192, 136, 100, 255), "hair": "long", "hair_color": (140, 60, 200, 255),
        "eye_paint": (25, 22, 26, 255), "tattoos": (40, 40, 60, 255), "cuffs": (240, 240, 240, 255), "pants": True, "torso": 10}
sheet("jace_a", (30, 30, 36, 255), (30, 30, 36, 255), look=ZIGGY)
sheet("jace_b", (40, 150, 70, 255), (30, 30, 36, 255), look=dict(ZIGGY, hair_color=(240, 120, 40, 255), eye_paint=(200, 40, 120, 255)))
MO = {"skin": (236, 180, 138, 255), "skin_d": (190, 134, 98, 255), "hair": "long", "hair_color": (30, 24, 22, 255),
        "beard": (30, 24, 22, 255), "cuffs": (30, 30, 36, 255), "pants": True, "torso": 11}
sheet("mack_a", (110, 40, 140, 255), (30, 30, 36, 255), look=MO)
sheet("mack_b", (30, 30, 36, 255), (110, 40, 140, 255), look=dict(MO, cuffs=(110, 40, 140, 255)))
IRON_IKE = {"skin": (232, 176, 136, 255), "skin_d": (186, 130, 96, 255), "hair": "none", "beard": (40, 32, 28, 255),
             "cuffs": (25, 25, 28, 255), "torso": 14}
sheet("goldbrick_a", (25, 25, 28, 255), (25, 25, 28, 255), look=IRON_IKE)
sheet("goldbrick_b", (240, 200, 60, 255), (25, 25, 28, 255), look=IRON_IKE)
NIGHTWATCH = {"skin": (236, 182, 140, 255), "skin_d": (190, 136, 100, 255), "hair": "long", "hair_color": (22, 20, 24, 255),
            "paint": (240, 240, 240, 255), "eye_paint": (22, 20, 24, 255), "pants": True, "torso": 12}
sheet("stingray_a", (25, 22, 26, 255), (25, 22, 26, 255), look=NIGHTWATCH)
sheet("stingray_b", (150, 30, 40, 255), (25, 22, 26, 255), look=dict(NIGHTWATCH, eye_paint=(150, 30, 40, 255)))
SHIN = {"skin": (230, 184, 140, 255), "skin_d": (184, 138, 100, 255), "hair": "top", "hair_color": (30, 24, 24, 255),
        "beard": (30, 24, 24, 255), "cuffs": (240, 200, 60, 255), "torso": 10}
sheet("shin_a", (190, 30, 40, 255), (240, 200, 60, 255), look=SHIN)
sheet("shin_b", (30, 30, 36, 255), (240, 240, 240, 255), look=dict(SHIN, cuffs=(240, 240, 240, 255)))
# ...and six from the old days.
BUDDY = {"skin": (236, 180, 140, 255), "skin_d": (190, 134, 98, 255), "hair": "top", "hair_color": (235, 205, 130, 255),
         "cuffs": (25, 25, 28, 255), "torso": 14}
sheet("rusty_a", (25, 25, 28, 255), (25, 25, 28, 255), look=BUDDY)
sheet("rusty_b", (240, 200, 60, 255), (25, 25, 28, 255), look=dict(BUDDY, cuffs=(240, 200, 60, 255)))
KENNY = {"skin": (214, 160, 120, 255), "skin_d": (170, 118, 84, 255), "hair": "top", "hair_color": (30, 24, 22, 255), "torso": 10}
sheet("ricky_a", (200, 30, 40, 255), (200, 30, 40, 255), look=KENNY)
sheet("ricky_b", (40, 90, 210, 255), (40, 90, 210, 255), look=KENNY)
BILLION = {"skin": (232, 176, 136, 255), "skin_d": (186, 130, 96, 255), "hair": "top", "hair_color": (60, 44, 32, 255),
           "cuffs": (240, 200, 60, 255), "torso": 11}
sheet("billion_a", (25, 25, 28, 255), (240, 200, 60, 255), look=BILLION)
sheet("billion_b", (240, 200, 60, 255), (25, 25, 28, 255), look=dict(BILLION, cuffs=(25, 25, 28, 255)))
GARY = {"skin": (238, 182, 140, 255), "skin_d": (192, 136, 100, 255), "hair": "long", "hair_color": (240, 215, 140, 255),
            "torso": 11}
sheet("flawless_a", (130, 50, 170, 255), (25, 25, 28, 255), look=GARY)
sheet("flawless_b", (25, 25, 28, 255), (235, 100, 175, 255), look=GARY)
BIG_TAKUMI = {"skin": (200, 150, 110, 255), "skin_d": (158, 110, 78, 255), "hair": "top", "hair_color": (22, 18, 20, 255), "torso": 15}
sheet("yokohama_a", (25, 25, 28, 255), (200, 150, 110, 255), look=BIG_TAKUMI)
sheet("yokohama_b", (200, 30, 40, 255), (200, 150, 110, 255), look=BIG_TAKUMI)
VIZIER = {"skin": (210, 150, 106, 255), "skin_d": (166, 112, 76, 255), "hair": "none", "mustache": (30, 24, 22, 255), "torso": 13}
sheet("sheik_a", (200, 30, 40, 255), (240, 240, 240, 255), look=VIZIER)
sheet("sheik_b", (240, 240, 240, 255), (200, 30, 40, 255), look=VIZIER)
# Tag partners and stablemates, by request.
TRENT = {"skin": (236, 180, 138, 255), "skin_d": (190, 134, 98, 255), "hair": "long", "hair_color": (70, 46, 30, 255),
         "cuffs": (240, 240, 240, 255), "torso": 10}
sheet("marty_a", (40, 150, 160, 255), (240, 240, 240, 255), look=TRENT)
sheet("marty_b", (30, 30, 36, 255), (230, 90, 160, 255), look=dict(TRENT, cuffs=(230, 90, 160, 255)))
FORGE = {"skin": (232, 172, 130, 255), "skin_d": (186, 128, 92, 255), "hair": "top", "hair_color": (24, 20, 22, 255),
         "beard": (24, 20, 22, 255), "torso": 14}
sheet("anvil_a", (240, 110, 180, 255), (30, 30, 36, 255), look=FORGE)
sheet("anvil_b", (30, 30, 36, 255), (240, 110, 180, 255), look=FORGE)
OZZIE = {"skin": (236, 180, 138, 255), "skin_d": (190, 134, 98, 255), "hair": "top", "hair_color": (150, 105, 60, 255),
        "torso": 10}
sheet("owen_a", (40, 90, 210, 255), (200, 205, 215, 255), look=OZZIE)
sheet("owen_b", (240, 110, 180, 255), (30, 30, 36, 255), look=OZZIE)
BULLDOG = {"skin": (232, 172, 130, 255), "skin_d": (186, 128, 92, 255), "hair": "top", "hair_color": (110, 76, 46, 255),
           "cuffs": (200, 30, 40, 255), "torso": 13}
sheet("bulldog_a", (30, 60, 160, 255), (200, 30, 40, 255), look=BULLDOG)
sheet("bulldog_b", (240, 110, 180, 255), (30, 30, 36, 255), look=dict(BULLDOG, cuffs=(30, 30, 36, 255)))
KWAME = {"skin": (124, 82, 56, 255), "skin_d": (94, 60, 40, 255), "hair": "long", "hair_color": (24, 20, 22, 255),
        "cuffs": (240, 200, 60, 255), "torso": 10}
sheet("kojo_a", (40, 150, 70, 255), (240, 200, 60, 255), look=KWAME)
sheet("kojo_b", (70, 170, 240, 255), (240, 240, 240, 255), look=dict(KWAME, cuffs=(70, 170, 240, 255)))
BIGELI = {"skin": (112, 74, 52, 255), "skin_d": (84, 54, 36, 255), "hair": "none", "beard": (24, 20, 22, 255), "torso": 15}
sheet("bigeli_a", (70, 170, 240, 255), (240, 240, 240, 255), look=BIGELI)
sheet("bigeli_b", (240, 200, 60, 255), (30, 30, 36, 255), look=BIGELI)
FELIX = {"skin": (122, 80, 56, 255), "skin_d": (92, 58, 40, 255), "hair": "top", "hair_color": (24, 20, 22, 255),
          "beard": (24, 20, 22, 255), "cuffs": (150, 60, 200, 255), "torso": 11}
sheet("xander_a", (150, 60, 200, 255), (240, 240, 240, 255), look=FELIX)
sheet("xander_b", (240, 120, 40, 255), (30, 30, 36, 255), look=dict(FELIX, cuffs=(240, 120, 40, 255)))
print("poses:", ", ".join(f"{i}={n}" for i, (n, _) in enumerate(POSES)))
# The poses and looks as data: scripts/sprite_maker.gd draws sheets in the game
# from these (Create a Wrestler), with the same drawing code as above.
with open(f"{OUT}/poses.json", "w") as f:
    json.dump({"size": S, "skin": SKIN, "skin_d": SKIN_D, "hair": HAIR, "outline": OUTLINE,
               "poses": [[n, p] for n, p in POSES]}, f, separators=(",", ":"))
with open(f"{OUT}/looks.json", "w") as f:
    json.dump(LOOKS, f, indent=1)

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

STEEL = (172, 178, 190, 255); STEEL_L = (215, 220, 230, 255); STEEL_D = (105, 110, 122, 255)
TABLE_TOP = (120, 84, 52, 255); TABLE_EDGE = (35, 30, 30, 255); TABLE_D = (85, 58, 36, 255)
LADDER = (200, 205, 215, 255); LADDER_D = (95, 100, 112, 255)

def item_sheet(name, w, h, drawers, outlined=True):
    sheet = Image.new("RGBA", (w * len(drawers), h), (0, 0, 0, 0))
    for i, fn in enumerate(drawers):
        img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        fn(img)
        sheet.paste(item_outline(img) if outlined else img, (i * w, 0))
    sheet.save(f"{OUT}/{name}.png")

# Steel folding chair, the grey kind from every WWE show. 24x24 frames:
# folded and lying flat on the mat, folded upright (carried, swung, thrown),
# then the same two once it's been bent out of shape.
CAP = (40, 40, 46, 255)
def chair_upright(img, bend=0.0):
    def dx(y): return int(round(bend * math.sin(y / 23 * math.pi)))
    for y in range(1, 24):
        o = dx(y)
        rect(img, 7 + o, y, 7 + o, y, STEEL_D); rect(img, 16 + o, y, 16 + o, y, STEEL_D)   # leg tubes
    for y in range(1, 9):                                     # backrest panel, rounded top
        o = dx(y); x0, x1 = (8, 15) if y == 1 else (7, 16)
        rect(img, x0 + o, y, x1 + o, y, STEEL_L if y <= 2 else STEEL)
    for y in range(10, 17):                                   # seat panel, folded flush
        o = dx(y); rect(img, 8 + o, y, 15 + o, y, STEEL if y > 10 else STEEL_L)
    o = dx(5); rect(img, 9 + o, 5, 14 + o, 5, STEEL_D)         # stamped groove in the backrest
    o = dx(20); rect(img, 8 + o, 20, 15 + o, 20, STEEL_D)      # cross bar
    o = dx(23); img.putpixel((7 + o, 23), CAP); img.putpixel((16 + o, 23), CAP)   # rubber feet
    if bend:
        o = dx(12); rect(img, 10 + o, 12, 12 + o, 13, STEEL_D)  # big dent
def chair_lying(img, bend=0.0):  # Folded, flat on the canvas, seen from just above.
    def dy(x): return int(round(-bend * 0.6 * math.sin((x - 1) / 21 * math.pi)))
    for x in range(1, 23):
        o = dy(x)
        top = STEEL_L if x < 10 else STEEL                    # backrest end catches the light
        rect(img, x, 19 + o, x, 20 + o, top)
        rect(img, x, 21 + o, x, 22 + o, STEEL_D)
    rect(img, 10, 19 + dy(10), 10, 20 + dy(10), STEEL_D)      # seam between backrest and seat
    img.putpixel((1, 23 + dy(1)), CAP); img.putpixel((22, 23 + dy(22)), CAP)
def chair_flat(img): chair_lying(img)
def chair_folded(img): chair_upright(img)
def chair_dented(img): chair_upright(img, 2.2)
def chair_flat_dented(img): chair_lying(img, 2.5)

# Wrestling folding table (60x23): thick top with a black edge, folding metal legs.
def table(img):
    rect(img, 0, 2, 59, 5, TABLE_TOP); rect(img, 0, 2, 59, 2, (150, 110, 72, 255))
    rect(img, 0, 6, 59, 7, TABLE_EDGE)
    for x0 in (6, 49):
        line(img, (x0, 8), (x0 - 2, 22), STEEL_D); line(img, (x0 + 4, 8), (x0 + 6, 22), STEEL_D)
        line(img, (x0 - 1, 15), (x0 + 5, 15), STEEL_D)
    line(img, (10, 8), (49, 8), STEEL_D)               # brace under the top
def table_broken(img):  # Snapped in the middle, halves folded in, splinters.
    line(img, (0, 21), (27, 13), TABLE_TOP); line(img, (0, 22), (27, 14), TABLE_EDGE)
    line(img, (0, 20), (26, 12), TABLE_TOP)
    line(img, (32, 13), (59, 21), TABLE_TOP); line(img, (32, 14), (59, 22), TABLE_EDGE)
    line(img, (33, 12), (59, 20), TABLE_TOP)
    for x, y in ((28, 11), (30, 9), (29, 13), (31, 12), (27, 10), (33, 10)):
        img.putpixel((x, y), TABLE_D)
    line(img, (6, 18), (4, 22), STEEL_D); line(img, (53, 18), (55, 22), STEEL_D)

# Tall A-frame steel ladder (52x96), the kind from a ladder match, side on:
# two legs, each a ladder you can climb, hinged together at the top.
def ladder_leg(img, top, foot, rail, rung):
    ax, ay = top; bx, by = foot
    length = math.hypot(bx - ax, by - ay)
    ux, uy = (bx - ax) / length, (by - ay) / length          # down the leg
    px, py = -uy * 4.5, ux * 4.5                             # across it (half the leg's width)
    for k in (1.22, -1.22):                                  # dark edge so it shows on a white mat
        line(img, (ax + px * k, ay + py * k), (bx + px * k, by + py * k), OUTLINE)
    for k in (1.0, 0.78):                                    # two-pixel-thick side rails
        line(img, (ax + px * k, ay + py * k), (bx + px * k, by + py * k), rail)
        line(img, (ax - px * k, ay - py * k), (bx - px * k, by - py * k), rail)
    d = 8.0
    while d < length - 3:                                    # rungs straight across the leg
        cx, cy = ax + ux * d, ay + uy * d
        line(img, (cx + px * 0.7, cy + py * 0.7), (cx - px * 0.7, cy - py * 0.7), rung)
        line(img, (cx + px * 0.7 + ux, cy + py * 0.7 + uy), (cx - px * 0.7 + ux, cy - py * 0.7 + uy), OUTLINE)
        d += 11.0
def ladder(img):
    ladder_leg(img, (23, 3), (6, 94), LADDER, LADDER_D)     # left leg
    ladder_leg(img, (29, 3), (46, 94), LADDER, LADDER_D)    # right leg
    line(img, (13, 64), (39, 64), LADDER_D)                  # spreader bar
    rect(img, 18, 0, 34, 4, OUTLINE); rect(img, 19, 1, 33, 3, LADDER_D); rect(img, 19, 1, 33, 1, LADDER)  # top cap
    for x in (3, 4, 5, 6, 7, 8, 9, 44, 45, 46, 47, 48, 49):  # rubber feet
        img.putpixel((x, 95), OUTLINE)

item_sheet("item_chair", 24, 24, [chair_flat, chair_folded, chair_dented, chair_flat_dented])
item_sheet("item_table", 60, 23, [table, table_broken])
item_sheet("item_ladder", 52, 96, [ladder, ladder], outlined=False)  # Outlines would clog the rungs.
