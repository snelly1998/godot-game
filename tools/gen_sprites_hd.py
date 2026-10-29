# Realistic pixel-art wrestlers: the same poses and looks as gen_sprites.py
# (art/poses.json, art/looks.json), drawn at twice the size with real
# proportions (smaller head, thick neck, tapered muscular limbs) and lit like
# a 3D model under the arena lights, then cut down to a few tones per color.
# Needs Python 3 + Pillow + numpy.  python3 tools/gen_sprites_hd.py art [sheet ...]
import sys, json, math
import numpy as np
from PIL import Image

ART = sys.argv[1] if len(sys.argv) > 1 else "art"
OUT = ART
ONLY = sys.argv[2:]
K = 2                      # Pixels per old pixel.
S = 48 * K                 # Frame size.
COLS = 16                  # Frames per row in the sheet (keeps it under 2048 px wide).
LIGHT = np.array([-0.45, -0.72, 0.53]); LIGHT /= np.linalg.norm(LIGHT)
HALF = LIGHT + np.array([0.0, 0.0, 1.0]); HALF /= np.linalg.norm(HALF)
BAYER = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.47)

# Unit-space (old 48-pixel coordinates) position of every pixel center.
STYLE = {"tones": 5, "muscle": 1.0, "dither": 0.09, "head": 1.0}  # How much detail (see configure()).


def configure(k=2, tones=5, muscle=1.0, dither=0.09, head=1.0, retro=False, lines=True, inner="ink", shades=4):
    """k: pixels per old pixel; tones: shades per color (3 or 5); muscle: how
    strongly muscles show; dither: checker noise between shades."""
    global K, S, _ii, _jj, UX, UY
    K, S = k, 48 * k
    STYLE.update(tones=tones, muscle=muscle, dither=dither, head=head, retro=retro, lines=lines, inner=inner, shades=shades)
    _ii, _jj = np.meshgrid(np.arange(S), np.arange(S))
    UX = (_ii + 0.5) / K - 0.5
    UY = (_jj + 0.5) / K - 0.5


configure(muscle=0.0, dither=0.0, head=1.15, retro=True, lines=False, inner="none", shades=2)  # Look "F", the one Jared picked.


def c01(col):
    return np.array(col[:3], dtype=float) / 255.0


def norm(v):
    v = np.asarray(v, float); n = np.linalg.norm(v)
    return v / n if n > 1e-6 else v


class Canvas:
    """Painter's-algorithm buffers: base color, surface normal, layer, gloss."""
    def __init__(self):
        self.alive = np.zeros((S, S), bool)
        self.base = np.zeros((S, S, 3))
        self.n = np.zeros((S, S, 3)); self.n[..., 2] = 1
        self.layer = np.zeros((S, S), int)
        self.gloss = np.zeros((S, S))
        self.dim = np.ones((S, S))       # Back limbs sit in shadow.
        self.flat = np.zeros((S, S), bool)  # Painted on unlit (eye whites, teeth...).
        self.force = np.full((S, S), -1)     # A shade drawn in by hand (muscle lines), or -1.

    def put(self, mask, base, normal, layer, gloss=0.0, dim=1.0):
        self.alive |= mask
        self.base[mask] = base if np.ndim(base) == 1 else base[mask]
        self.n[mask] = normal[mask]
        self.layer[mask] = layer
        self.gloss[mask] = gloss
        self.dim[mask] = dim
        self.flat[mask] = False
        self.force[mask] = -1

    def line(self, mask, band=1):
        """A hand-drawn shading line (the 16-bit look's muscle definition)."""
        if STYLE.get("retro") and STYLE.get("lines", True):
            self.force[mask & self.alive] = band

    def recolor(self, mask, base, gloss=None):
        mask = mask & self.alive
        self.base[mask] = base
        if gloss is not None:
            self.gloss[mask] = gloss
        return mask

    def bump(self, mask, normal, k):
        """Push the existing normals toward a bump's normals (muscle shapes)."""
        mask = mask & self.alive
        k = k * STYLE["muscle"]
        nn = self.n[mask] + k * (normal[mask] - np.array([0, 0, 1.0]))
        nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9
        self.n[mask] = nn


def profile_r(t, prof):
    ts = [p[0] for p in prof]; rs = [p[1] for p in prof]
    return np.interp(t, ts, rs)


def capsule(a, b, prof):
    """Mask, normals and t (0 at a, 1 at b) of a tapered limb from a to b."""
    a = np.asarray(a, float); b = np.asarray(b, float)
    d = b - a; L2 = max(d @ d, 1e-6)
    t = np.clip(((UX - a[0]) * d[0] + (UY - a[1]) * d[1]) / L2, 0, 1)
    px, py = a[0] + d[0] * t, a[1] + d[1] * t
    vx, vy = UX - px, UY - py
    r = profile_r(t, prof)
    dist = np.sqrt(vx * vx + vy * vy)
    m = dist <= r
    rr = np.maximum(r, 1e-3)
    nx, ny = vx / rr, vy / rr
    nz = np.sqrt(np.clip(1 - nx * nx - ny * ny, 0, 1))
    return m, np.stack([nx, ny, nz], -1), t


def ellipse(c, rx, ry, ux, uy=None):
    """An ellipse with its x axis along ux. Mask, normals, local coords."""
    ux = norm(ux); vy = np.array([-ux[1], ux[0]]) if uy is None else norm(uy)
    dx, dy = UX - c[0], UY - c[1]
    lu = (dx * ux[0] + dy * ux[1]) / rx
    lv = (dx * vy[0] + dy * vy[1]) / ry
    q = lu * lu + lv * lv
    m = q <= 1
    nz = np.sqrt(np.clip(1 - q, 0, 1))
    nx = lu * ux[0] + lv * vy[0]; ny = lu * ux[1] + lv * vy[1]
    return m, np.stack([nx, ny, nz], -1), lu, lv


def ramp(c, gloss):
    """Five tones for a color: deep shadow, shadow, mid, light, highlight."""
    lum = c @ np.array([0.3, 0.55, 0.15])
    warm = np.array([1.06, 0.93, 0.98])     # Shadows lean red-purple, lights lean warm.
    deep = np.clip((c ** 1.35) * 0.42 * warm + np.array([0.03, 0.01, 0.05]), 0, 1)
    sh = np.clip((c ** 1.15) * 0.68 * warm + np.array([0.02, 0.0, 0.03]), 0, 1)
    lt = np.clip(c + (1 - c) * 0.16 + 0.05 * (lum < 0.2), 0, 1)
    hi = np.clip(c + (1 - c) * (0.42 if gloss else 0.32) + 0.10 * (lum < 0.2), 0, 1) * np.array([1.0, 0.99, 0.94])
    if STYLE.get("retro"):  # Punchier: deeper, redder shadows and bright highlights.
        sh = np.clip((c ** 1.45) * 0.62 * np.array([1.1, 0.88, 1.0]) + np.array([0.03, 0.0, 0.06]), 0, 1)
        lt = np.clip(c + (1 - c) * 0.25 + 0.07 * (lum < 0.2), 0, 1)
        hi = np.clip(c + (1 - c) * (0.6 if lum > 0.2 else 0.22), 0, 1)
    return [deep, sh, c, lt, hi]


INK = np.array([0.07, 0.06, 0.15])   # The retro outline: a deep navy, like the old cartridge games.


def _clean(band, cv):
    """Pixel-art cleanup: a lone pixel of a shade takes its neighbors' shade."""
    lay = np.where(cv.alive, cv.layer, -1)
    for _ in range(2):
        nbs = [np.roll(np.roll(band, dy, 0), dx, 1) for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0))]
        lays = [np.roll(np.roll(lay, dy, 0), dx, 1) for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0))]
        same = sum(((nb == band) | (l != lay)).astype(int) for nb, l in zip(nbs, lays))
        lone = (same == 0) & cv.alive
        # The most common neighboring shade.
        stack = np.stack(nbs, -1)
        vals = np.stack([(stack == k).sum(-1) for k in range(5)], -1)
        band = np.where(lone, vals.argmax(-1), band)
    return band


def shade(cv):
    img = np.zeros((S, S, 4))
    n = cv.n
    lam = np.clip(n @ LIGHT, 0, 1)
    v = 0.18 + 0.95 * lam
    rim = np.clip(-n[..., 1] - 0.55, 0, 1) * 0.5          # Lights overhead catch the tops.
    v = v * cv.dim + rim * cv.dim
    v = v + BAYER[_jj % 4, _ii % 4] * STYLE["dither"]
    spec = (np.clip(n @ HALF, 0, 1) ** 24) * cv.gloss
    if STYLE.get("retro"):  # 16-bit style: shadow, base, light and a hot highlight.
        if STYLE.get("shades", 4) >= 4:
            band = np.array([1, 2, 3])[np.digitize(v, [0.47, 0.98])]
            band = np.where((spec > 0.55) | (v > 1.16), 4, band)
        elif STYLE.get("shades") == 3:
            band = np.array([1, 2, 3])[np.digitize(v, [0.45, 1.06])]
        else:  # Two: just a shadow side, like the NES.
            band = np.array([1, 2])[np.digitize(v, [0.45])]
        band = _clean(band, cv)
        band = np.where(cv.force >= 0, cv.force, band)
    elif STYLE["tones"] >= 5:
        band = np.digitize(v, [0.36, 0.58, 0.86, 1.08])
        band = np.where(spec > 0.5, 4, band)
    else:  # Just shadow, base and light: flatter, more like a cartoon.
        band = np.array([1, 2, 3])[np.digitize(v, [0.5, 1.02])]
        band = np.where(spec > 0.7, 3, band)
    cache = {}
    for y, x in zip(*np.nonzero(cv.alive)):
        key = (tuple(np.round(cv.base[y, x], 4)), cv.gloss[y, x] > 0)
        if key not in cache:
            cache[key] = ramp(cv.base[y, x], cv.gloss[y, x] > 0)
        img[y, x, :3] = cv.base[y, x] if cv.flat[y, x] else cache[key][band[y, x]]
        img[y, x, 3] = 1
    # Contact shadow: a dark line on the part behind, along a front part's edge.
    lay = np.where(cv.alive, cv.layer, -1)
    dark = np.zeros((S, S), bool)
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb = np.roll(np.roll(lay, dy, 0), dx, 1)
        dark |= cv.alive & (nb // 10 > lay // 10) & (nb >= 0)
    if STYLE.get("retro") and STYLE.get("inner", "ink") == "ink":
        img[dark, :3] = INK
    elif STYLE.get("retro") and STYLE.get("inner") == "none":
        pass
    else:
        img[dark, :3] *= 0.6
    # Outline: dark, tinted by the color it wraps.
    out = img.copy()
    a = cv.alive
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        nb = np.roll(np.roll(img, dy, 0), dx, 1)
        nba = np.roll(np.roll(a, dy, 0), dx, 1)
        edge = (~a) & nba & (out[..., 3] == 0)
        out[edge, :3] = INK if STYLE.get("retro") else nb[edge, :3] * 0.25 + np.array([0.04, 0.03, 0.06])
        out[edge, 3] = 1
    # Keep the frame's edge clear: the GPU can sample a hair past a frame's
    # edge, and anything there would show as a sliver next to the neighbor.
    out[0] = 0; out[-1] = 0; out[:, 0] = 0; out[:, -1] = 0
    return (np.clip(out, 0, 1) * 255).astype(np.uint8)


def lerp(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def H(i):  # Small stable per-pixel noise for hair strands.
    return (np.sin(i * 12.9898) * 43758.5453) % 1.0


def draw(pose, look_all):
    trunks = c01(look_all["trunks"]); boots = c01(look_all["boots"])
    mask_col = look_all.get("mask"); look = look_all.get("look") or {}
    skin = c01(look.get("skin", (232, 176, 132)))
    hair_col = c01(look.get("hair_color", (60, 40, 30)))
    torso_w = float(look.get("torso", 10))
    bulk = torso_w / 10.0
    p = {k: np.array(v, float) for k, v in pose.items() if isinstance(v, list) and len(v) == 2 and k != "eye"}
    eye = pose.get("eye", [2, -1])
    pose_hair = pose.get("hair", "top")
    jacket = c01(look["jacket"]) if look.get("jacket") else None
    pants = bool(look.get("pants"))
    cv = Canvas()

    # Torso frame: "up" from hip to neck, "fwd" the way the chest faces.
    up = norm(p["neck"] - p["hip"])
    fwd = np.array([-up[1], up[0]])
    # Head frame.
    hup = norm(p["head"] - p["neck"])
    hfwd = np.array([-hup[1], hup[0]])
    if eye is not None and hfwd @ np.array(eye, float) < 0:
        hfwd = -hfwd
        if fwd @ hfwd < 0 or abs(fwd @ hfwd) < 0.3:
            fwd = -fwd
    elif eye is None and pose_hair == "top" and hfwd[1] < -0.5:
        pass

    arm_up = [(0, 2.35 * bulk), (0.3, 2.25 * bulk), (1, 1.6 * bulk)]
    arm_lo = [(0, 1.7 * bulk), (0.25, 1.85 * bulk), (1, 1.3 * bulk)]
    thigh = [(0, 2.9 * bulk), (0.35, 2.95 * bulk), (1, 2.0 * bulk)]
    shin = [(0, 2.0 * bulk), (0.28, 2.2 * bulk), (1, 1.45 * bulk)]

    def foot_dir(kn, ft):
        s = norm(ft - kn)
        perp = np.array([-s[1], s[0]])
        if perp[0] < 0 or (abs(perp[0]) < 0.2 and perp[1] > 0):
            perp = -perp
        return perp

    def leg(hp, kn, ft, layer, dim, front):
        legcol = trunks if pants else skin
        if pants and not front:
            legcol = trunks
        m, nrm, t = capsule(hp, kn, thigh)
        cv.put(m, legcol, nrm, layer, gloss=0.6 if pants else 0.15, dim=dim)
        tm = m & (t < (0.42 if not pants else 2))           # Trunks cover the top of the thigh.
        cv.recolor(tm, trunks, 1.0)
        m2, nrm2, t2 = capsule(kn, ft, shin)
        cv.put(m2, legcol, nrm2, layer + 1, gloss=0.15, dim=dim)
        cv.recolor(m2 & (t2 > 0.55), boots, 1.0)
        # Knee pad.
        km, kn_n, _, _ = ellipse(kn, 2.0 * bulk, 1.8 * bulk, norm(ft - kn))
        if not pants:
            cv.put(km, boots * 0.85 + 0.05, kn_n, layer + 1, gloss=1.0, dim=dim)
        fd = foot_dir(kn, ft)
        fm, fn, _ = capsule(ft - fd * 0.3, ft + fd * 2.6, [(0, 1.5 * bulk), (1, 1.15 * bulk)])
        cv.put(fm, boots, fn, layer + 2, gloss=1.0, dim=dim)
        # Calf muscle bump on the back of the shin.
        s = norm(ft - kn); back = -fd
        cm, cn, _, _ = ellipse(lerp(kn, ft, 0.28) + back * 0.9, 1.6 * bulk, 1.1 * bulk, s)
        cv.bump(cm & (cv.layer == layer + 1), cn, 0.5)

    def arm(sh, el, ha, layer, dim, front):
        m, nrm, t = capsule(sh, el, arm_up)
        col = jacket if jacket is not None else skin
        cv.put(m, col, nrm, layer, gloss=0.15, dim=dim)
        # Deltoid cap and biceps.
        a = norm(el - sh)
        dm, dn, _, _ = ellipse(lerp(sh, el, 0.08), 2.7 * bulk, 2.4 * bulk, a)
        cv.put(dm, col, dn, layer, gloss=0.15, dim=dim)
        bm, bn, blu, blv = ellipse(lerp(sh, el, 0.5), 2.0 * bulk, 1.5 * bulk, a)
        bq = blu * blu + blv * blv
        cv.line(m & (cv.layer == layer) & (bq > 0.6) & (bq <= 1.0) & (blu < -0.5) & (blv > 0))  # Under the deltoid.
        cv.bump(bm & (cv.layer == layer), bn, 0.55)
        m2, nrm2, t2 = capsule(el, ha, arm_lo)
        cv.put(m2, skin, nrm2, layer + 1, gloss=0.15, dim=dim)
        if jacket is not None:
            cv.recolor(m2 & (t2 < 0.66), jacket)
        if look.get("cuffs"):
            cv.recolor(m2 & (t2 > 0.62) & (t2 < 0.86), c01(look["cuffs"]), 0.4)
        if look.get("tattoos") and jacket is None:
            ink = c01(look["tattoos"])
            stripes = (np.sin((UX * a[0] + UY * a[1]) * 3.1) > 0.55)
            cv.recolor(m & stripes & (t > 0.15) & (t < 0.95) & (cv.layer == layer), ink)
        hm, hn, _, _ = ellipse(ha + norm(ha - el) * 0.2, 1.75 * bulk, 1.6 * bulk, norm(ha - el))
        cv.put(hm, skin, hn, layer + 2, gloss=0.15, dim=dim)

    # Back limbs (darker), torso, head, front limbs.
    arm(p["bsh"], p["bel"], p["bha"], 10, 0.72, False)
    leg(p["bhip"], p["bkn"], p["bft"], 20, 0.72, False)
    # Torso: broad chest, narrow waist.
    tw = torso_w / 2.0
    neck_base = p["neck"] - up * 0.6
    tor = [(0, tw * 0.95), (0.22, tw * 1.08), (0.55, tw * 0.9), (0.85, tw * 0.82), (1, tw * 0.86)]
    tm, tn, tt = capsule(neck_base, p["hip"] + (-up) * 1.2, tor)
    tcol = jacket if jacket is not None else skin
    cv.put(tm, tcol, tn, 30, gloss=0.15)
    torso_mask = tm
    if jacket is None:
        # Pecs, abs and the lats, as bumps on the torso's surface.
        L = np.linalg.norm(p["neck"] - p["hip"])
        pc = neck_base - up * L * 0.28 + fwd * tw * 0.35
        pm, pn, plu, plv = ellipse(pc, tw * 0.75, tw * 0.55, fwd)
        cv.bump(pm & torso_mask, pn, 0.9)
        pq = plu * plu + plv * plv
        cv.line(torso_mask & (pq > 0.62) & (pq <= 1.0) & (plv > 0.35) & (plu > -0.3))   # Under the pecs.
        for row in range(3):
            for side in (0.0, 0.5):
                ac = neck_base - up * L * (0.5 + row * 0.15) + fwd * tw * (0.25 + side * 0.55)
                am, an, alu, alv = ellipse(ac, tw * 0.28, L * 0.07, fwd)
                cv.bump(am & torso_mask, an, 0.8)
                if row > 0 and side > 0:
                    aq = alu * alu + alv * alv
                    cv.line(torso_mask & (aq > 0.55) & (aq <= 1.0) & (alv < -0.3) & (alu > -0.5))  # Between the abs.
        lm, ln, _, _ = ellipse(neck_base - up * L * 0.4 - fwd * tw * 0.4, tw * 0.5, L * 0.35, fwd)
        cv.bump(lm & torso_mask, ln, 0.4)
    else:
        L = np.linalg.norm(p["neck"] - p["hip"])
        for k in range(3, 9):  # Shirt and tie down the front.
            c = lerp(p["neck"], p["hip"], k / 10) + fwd * tw * 0.75
            sm, _, _, _ = ellipse(c, 0.9, 0.9, fwd)
            cv.recolor(sm & torso_mask, c01(look.get("tie", (240, 240, 240))) if k > 3 else np.array([0.94, 0.94, 0.94]))
    # Trunks on the hips.
    L = np.linalg.norm(p["neck"] - p["hip"])
    cv.recolor(torso_mask & (tt > 1 - 4.6 / (L + 1.2)), trunks, 1.0)
    if look.get("chest_tattoo") and jacket is None:
        ink = c01(look["chest_tattoo"])
        cm, _, lu, lv = ellipse(neck_base - up * L * 0.22 + fwd * tw * 0.2, tw * 0.6, L * 0.14, fwd)
        cv.recolor(cm & torso_mask & ((np.abs(lv) > 0.55) | (np.abs(lu) < 0.25)), ink)
    belt = look.get("belt")
    if belt in BELTS:
        strap, plate, plate_d, gem, trim = [c01(x) if x else None for x in BELTS[belt]]
        band = torso_mask & (tt > 1 - 5.6 / (L + 1.2)) & (tt < 1 - 2.6 / (L + 1.2))
        cv.recolor(band, strap, 1.0)
        bm, _, lu, lv = ellipse(p["hip"] + up * 2.8 + fwd * tw * 0.55, 2.8, 2.4, fwd)
        cv.recolor(bm & torso_mask, plate, 1.0)
        cv.recolor(bm & torso_mask & ((np.abs(lu) > 0.7) | (np.abs(lv) > 0.7)), plate_d)
        gm, _, _, _ = ellipse(p["hip"] + up * 2.8 + fwd * tw * 0.55, 0.9, 0.9, fwd)
        cv.recolor(gm & torso_mask, gem, 1.0)

    # Neck and head.
    hs = STYLE["head"]  # Head size: 1 = real proportions, bigger = more cartoony.
    hc = p["head"] - hup * (0.4 - (hs - 1) * 1.6)
    nm, nn, _ = capsule(p["neck"] - up * 0.5, hc - hup * hs * 1.6, [(0, 2.6 * bulk), (1, 2.0 * bulk)])
    cv.put(nm, skin, nn, 40, gloss=0.15)
    face = c01(mask_col) if mask_col else c01(look["paint"]) if look.get("paint") else skin
    sk_m, sk_n, s_lu, s_lv = ellipse(hc + hup * hs * 0.6 - hfwd * hs * 0.2, 3.5 * hs, 3.9 * hs, hfwd, hup)
    jaw_m, jaw_n, j_lu, j_lv = ellipse(hc - hup * hs * 1.5 + hfwd * hs * 0.9, 2.6 * hs, 2.2 * hs, hfwd, hup)
    cv.put(jaw_m, face, jaw_n, 41, gloss=0.15)
    cv.put(sk_m, face, sk_n, 42, gloss=0.15)
    head_m = sk_m | jaw_m
    # Nose and brow.
    no_m, no_n, _, _ = ellipse(hc + hfwd * hs * 3.5 - hup * hs * 0.4, 0.9 * hs, 1.1 * hs, hfwd, hup)
    cv.put(no_m, face, no_n, 42, gloss=0.15)
    head_m = head_m | no_m
    br_m, br_n, _, _ = ellipse(hc + hfwd * hs * 2.6 + hup * hs * 0.9, 1.4 * hs, 0.7 * hs, hfwd, hup)
    cv.bump(br_m, br_n, 0.8)
    ear_m, ear_n, _, _ = ellipse(hc - hfwd * hs * 0.5 - hup * hs * 0.2, 0.9 * hs, 1.2 * hs, hfwd, hup)
    cv.bump(ear_m & sk_m, ear_n, 1.0)

    # Head-local coordinates of every pixel.
    dx, dy = UX - hc[0], UY - hc[1]
    hf = (dx * hfwd[0] + dy * hfwd[1]) / hs
    hu = (dx * hup[0] + dy * hup[1]) / hs
    upright = pose_hair == "top"

    def dot(f, u, col, w=0.5, flat=True):
        m = (np.abs(hf - f) <= w) & (np.abs(hu - u) <= w) & cv.alive
        cv.base[m] = col
        cv.flat[m] = flat
        return m

    style = look.get("hair", "top")
    if mask_col:
        if look.get("mask_trim") and eye is not None:
            trim = c01(look["mask_trim"])
            cv.recolor(head_m & (np.abs(hf + 0.6) < 0.5) & (hu > -1), trim)  # Stripe over the top.
            cv.recolor(head_m & (np.abs(hu - 0.3) < 1.1) & (hf > 1.0) & (hf < 3.2), trim)
        if eye is not None:
            dot(2.1, 0.3, np.array([0.97, 0.97, 0.97]), 0.6)
            dot(2.4, 0.3, np.array([0.12, 0.1, 0.12]), 0.35)
    else:
        hair_cells = np.zeros((S, S), bool)
        if style != "none" and pose_hair != "none":
            topcap = sk_m & (hu > 1.2 + 0.25 * hf) & (hf < 3.0)
            back = sk_m & (hf < -0.8) & (hu > -1.0)
            if style == "top":
                hair_cells = topcap
            elif style == "sides":
                hair_cells = back & (hu < 2.2)
            elif style == "pompadour":
                pm_, pn_, _, _ = ellipse(hc + hup * hs * 3.6 + hfwd * hs * 1.0, 3.2 * hs, 1.9 * hs, hfwd, hup)
                cv.put(pm_, hair_col, pn_, 43, gloss=1.0)
                hair_cells = topcap | pm_ | (back & (hu < 0.5))
            else:  # long
                hair_cells = topcap | back
            if style in ("long", "sides"):
                # A mane from the crown, falling behind the shoulders.
                g = np.array([0.0, 1.0])
                hang = norm(-hfwd * 0.35 + g * 1.0 - hup * 0.6)
                start = hc - hfwd * hs * 1.4 + hup * hs * 1.6
                lm_, ln_, lt_ = capsule(start, start + hang * 8.0 * hs, [(0, 3.2 * hs), (0.5, 2.9 * hs), (0.85, 2.3 * hs), (1, 1.4 * hs)])
                free = ~(cv.alive & (cv.layer >= 40))
                cv.put(lm_ & free, hair_col, ln_, 39, gloss=1.0)
            cv.recolor(hair_cells, hair_col, 1.0)
            # Strands: a little light and dark streaking.
            hm = cv.alive & (np.all(np.abs(cv.base - hair_col) < 1e-6, axis=-1))
            streak = H(np.floor(hf * 1.7 + hu * 0.4) * 7.0 + np.floor(hu * 0.8)) > 0.6
            cv.bump(hm & streak, np.stack([hfwd[0] + 0 * UX, hfwd[1] + 0 * UX, 0.3 + 0 * UX], -1), 0.4)
        if eye is not None and upright and look.get("eye_paint"):
            cv.recolor(head_m & (np.abs(hf - 2.1) < 1.3) & (np.abs(hu - 0.3) < 1.0), c01(look["eye_paint"]))
        if eye is not None:
            white = upright and look.get("eye_paint")
            dot(2.4, 0.2, np.array([0.95, 0.93, 0.9]) if white else np.array([0.1, 0.07, 0.08]), 0.45)
            if upright:
                dot(2.6, 1.0, np.array([0.18, 0.12, 0.1]) if not look.get("eyebrow") else np.array([0.1, 0.08, 0.08]), 0.5, False)
                if look.get("eyebrow"):
                    dot(2.4, 1.8, np.array([0.1, 0.08, 0.08]), 0.5)
                dot(3.0, -2.2, (face * 0.55), 0.45, True)  # Mouth line.
        if eye is not None and upright:
            if look.get("beard"):
                cv.recolor(jaw_m & (hu < -1.4) & (hf > 0.0), c01(look["beard"]), 1.0)
                cv.recolor(head_m & (hu < -0.4) & (hu > -1.4) & (hf > 0.2) & (hf < 1.4), c01(look["beard"]), 1.0)
            if look.get("mustache"):
                mc = c01(look["mustache"])
                cv.recolor(head_m & (np.abs(hu + 1.4) < 0.5) & (hf > 1.6), mc)
                cv.recolor(head_m & (hu < -1.0) & (hu > -3.6) & (np.abs(hf - 2.0) < 0.5), mc)
            if look.get("glasses"):
                cv.recolor(head_m & (np.abs(hu - 0.3) < 0.7) & (hf > 0.6), c01(look["glasses"]), 1.0)
                dot(2.6, 0.5, np.array([1.0, 1.0, 1.0]), 0.4)
            if look.get("hat"):
                hat = c01(look["hat"])
                bm_, bn_, _, _ = ellipse(hc + hup * hs * 2.2, 7.2 * hs, 1.0 * hs, hfwd, hup)
                cv.put(bm_, hat, bn_, 44, gloss=0.3)
                cm_, cn_, _, _ = ellipse(hc + hup * hs * 4.0, 3.6 * hs, 2.4 * hs, hfwd, hup)
                cv.put(cm_, hat, cn_, 44, gloss=0.3)
                cv.recolor(cm_ & (np.abs(hu - 2.9) < 0.55), c01(look.get("hat_band", look["hat"])))

    arm(p["fsh"], p["fel"], p["fha"], 60, 1.0, True)
    leg(p["fhip"], p["fkn"], p["fft"], 50, 1.0, True)
    # Front leg sits behind the front arm but in front of the torso.
    props(cv, pose, look, p)
    return shade(cv)


def props(cv, pose, look, p):
    prop = pose.get("prop")
    if not prop:
        return
    def stick(a, b, r, col, layer=70, gloss=0.6):
        m, n, _ = capsule(a, b, [(0, r), (1, r)])
        cv.put(m, c01(col), n, layer, gloss)
    def ball(c, r, col, layer=70, gloss=0.6):
        m, n, _, _ = ellipse(c, r, r, np.array([1.0, 0.0]))
        cv.put(m, c01(col), n, layer, gloss)
    fha, bha, fel = p["fha"], p["bha"], p["fel"]
    if prop == "cans" and look.get("cans"):
        for h in (fha, bha):
            stick(h + np.array([0, -0.5]), h + np.array([0, -3.2]), 1.1, look["cans"])
            stick(h + np.array([0, -3.0]), h + np.array([0, -3.4]), 1.0, (225, 228, 235))
    if prop in ("snake_held", "snake_drape") and look.get("snake"):
        a, b = bha, fha
        pts = [(a[0] - 2, a[1] + 6), a, ((a[0] + b[0]) / 2, min(a[1], b[1]) - 3), b, (b[0] + 4, b[1] - 3)] \
            if prop == "snake_held" else [a, (b[0] + 1, b[1] + 3), (b[0] + 5, b[1] + 6), (b[0] - 2, 46), (46, 45)]
        for i in range(len(pts) - 1):
            stick(np.array(pts[i], float), np.array(pts[i + 1], float), 1.4, look["snake"])
        ball(np.array(pts[-1], float), 1.9, look["snake"])
    if prop and prop.startswith("guitar") and look.get("guitar"):
        body, wood = look["guitar"], (70, 45, 30)
        if prop == "guitar":
            stick(np.array([30, 29.0]), np.array([42, 19.0]), 0.9, wood); ball(np.array([27, 31.0]), 4.2, body)
        elif prop == "guitar_back":
            stick(np.array([17, 13.0]), np.array([25, 21.0]), 0.9, wood); ball(np.array([11, 8.0]), 4.5, body)
        else:
            stick(fha, np.array([42, 20.0]), 0.9, wood)
            for x, y in ((43, 15), (45, 18), (41, 13), (46, 22), (44, 25), (40, 17)):
                ball(np.array([x, y], float), 0.6, body)
    if prop == "water":
        for x, y in ((25, 5), (27, 3), (29, 2), (31, 2), (33, 3), (26, 2), (28, 0), (30, 0), (32, 1), (35, 4)):
            ball(np.array([x, y], float), 0.55, (180, 220, 255), gloss=1.0)
    if prop == "sledge" and look.get("sledge"):
        d = norm(fha - fel)
        tip = fha + d * 10
        stick(fha, tip, 0.8, (110, 75, 45))
        perp = np.array([-d[1], d[0]])
        stick(tip - perp * 2.4, tip + perp * 2.4, 1.6, look["sledge"], gloss=1.0)
    if prop == "worms" and look.get("worms"):
        for h in (fha, bha):
            stick(h + np.array([-1, 1.0]), h + np.array([1, 4.0]), 0.5, look["worms"])
    if prop == "sock" and look.get("sock"):
        ball(fha + np.array([1, 0.0]), 2.6, look["sock"], gloss=0.0)


BELTS = {
    "world": ((28, 24, 32), (240, 198, 64), (168, 122, 28), (220, 30, 44), (200, 150, 40)),
    "tv": ((40, 80, 190), (205, 212, 226), (118, 128, 146), (90, 200, 255), None),
    "house": ((110, 66, 36), (214, 140, 80), (140, 84, 44), (70, 170, 80), None),
    "tag": ((150, 24, 32), (240, 198, 64), (168, 122, 28), (240, 240, 246), None),
    "hardcore": ((44, 40, 40), (160, 164, 170), (92, 94, 100), (170, 20, 24), (150, 150, 146)),
}


def sheet(name, look, poses):
    rows = (len(poses) + COLS - 1) // COLS
    out = Image.new("RGBA", (S * COLS, S * rows), (0, 0, 0, 0))
    for i, (_, pose) in enumerate(poses):
        out.paste(Image.fromarray(draw(pose, look), "RGBA"), ((i % COLS) * S, (i // COLS) * S))
    return out


if __name__ == "__main__":
    poses = json.load(open(f"{ART}/poses.json"))["poses"]
    looks = json.load(open(f"{ART}/looks.json"))
    for name in (ONLY or looks.keys()):
        sheet(name, looks[name], poses).save(f"{OUT}/{name}.png")
        print(name)
