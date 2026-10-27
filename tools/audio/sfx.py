"""Sound effects: hits, whooshes, slams, ropes, steel chairs, tables, KOs,
the ring bell and menu blips. Writes audio/sfx/*.wav.

Every sound is built from noise and oscillators (see dsp.py), so it's all
original. Most have a few variants (_1, _2, _3) so repeated hits don't
sound like a machine gun; the game picks one at random.
"""

import numpy as np

from dsp import *  # noqa: F401,F403

ARENA = None


def arena_ir():
    global ARENA
    if ARENA is None:
        seed(1)
        ARENA = make_ir(1.6, 0.45, damp=3500, predelay=0.02)
    return ARENA


def thump(f0, f1, dur, decay, amount=2.0):
    """The body of an impact: a sine that drops in pitch, a bit overdriven."""
    x = sine(sweep(f0, f1, dur, 3.0), dur) * exp_env(dur, decay, 0.001)
    return drive(x, amount)


def slap(dur, lo, hi, decay):
    """Skin/leather smack: a short burst of band-limited noise."""
    return bandpass(noise(dur), lo, hi) * exp_env(dur, decay, 0.0005)


def click(dur=0.004):
    return highpass(noise(dur), 2500) * np.linspace(1, 0, secs(dur))


def metal(freqs, dur, decays, gains=None, detune=0.004):
    """Inharmonic metal ring: a few partials, each with its own decay."""
    out = np.zeros(secs(dur))
    gains = gains or [1.0] * len(freqs)
    for f, d, g in zip(freqs, decays, gains):
        ff = f * (1 + rng.uniform(-detune, detune))
        out += sine(ff, dur, rng.random()) * exp_env(dur, d, 0.0005) * g
        out += sine(ff * 1.003, dur, rng.random()) * exp_env(dur, d * 0.8, 0.0005) * g * 0.5
    return out


# ------------------------------------------------------------------ hits

def hit(size, v):
    seed(100 + size * 10 + v)
    j = lambda a: a * rng.uniform(0.9, 1.1)
    if size == 0:  # jab, headbutt: a sharp smack
        dur = 0.35
        x = mix(thump(j(180), 70, dur, 0.05, 2.5) * 0.9,
                slap(dur, 900, 5000, j(0.018)) * 1.3,
                slap(dur, 300, 1500, 0.04) * 0.6,
                click() * 0.8)
    elif size == 1:  # big boot, elbows: meatier
        dur = 0.5
        x = mix(thump(j(140), 50, dur, 0.08, 3.0),
                slap(dur, 700, 4500, j(0.03)) * 1.4,
                slap(dur, 200, 1200, 0.06) * 0.8,
                click(0.006))
    else:  # lariat, spear, dropkick: a cannon
        dur = 0.9
        x = mix(thump(j(120), 38, dur, 0.16, 4.0) * 1.2,
                slap(dur, 600, 4000, j(0.045)) * 1.6,
                slap(dur, 150, 900, 0.1) * 1.0,
                lowpass(noise(dur), 300) * exp_env(dur, 0.15) * 1.5,
                click(0.008) * 1.2)
        x = drive(x * 1.5, 1.5)
        x = reverb(x, arena_ir(), wet=0.12)
    return fade(x, 0, 0.05)


def whoosh(size, v):
    """Air moving: noise through a band filter that sweeps up then down."""
    seed(200 + size * 10 + v)
    dur = [0.18, 0.28, 0.4][size]
    n = noise(dur)
    t = np.linspace(0, 1, secs(dur))
    shape = np.sin(np.pi * t ** 0.7)
    lo, hi = [(900, 3500), (500, 2500), (250, 1800)][size]
    cutoff = lo + (hi - lo) * shape
    x = svf_sweep(n, cutoff, q=2.5) * shape ** 1.5
    return fade(x, 0, 0.02)


def block():
    """Hit a shield: a muffled thud and a glassy ping."""
    seed(300)
    dur = 0.45
    x = mix(thump(220, 120, dur, 0.04, 1.5) * 0.8,
            lowpass(noise(dur), 1200) * exp_env(dur, 0.03),
            sine(sweep(1400, 900, dur), dur) * exp_env(dur, 0.12) * 0.25,
            sine(sweep(2100, 1500, dur), dur) * exp_env(dur, 0.08) * 0.12)
    return fade(x, 0, 0.05)


def shield_break():
    """Glass breaking plus a falling 'power down' tone."""
    seed(310)
    dur = 1.2
    buf = np.zeros(secs(dur))
    place(buf, highpass(noise(0.08), 1500) * exp_env(0.08, 0.02), 0.0, 1.5)
    for _ in range(70):
        at = abs(rng.normal(0, 0.12))
        f = rng.uniform(2500, 9000)
        d = rng.uniform(0.02, 0.12)
        place(buf, sine(f, 0.3) * exp_env(0.3, d), at, rng.uniform(0.1, 0.35))
    buf += sine(sweep(900, 110, dur, 1.5), dur) * exp_env(dur, 0.35) * 0.35
    buf += thump(160, 60, dur, 0.12) * 0.5
    return fade(reverb(buf, arena_ir(), 0.2), 0, 0.1)


def grab():
    """Hands on skin and a bit of cloth: two quick rustles and a pat."""
    seed(320)
    dur = 0.3
    buf = np.zeros(secs(dur))
    place(buf, bandpass(noise(0.08), 400, 3000) * exp_env(0.08, 0.02), 0.0, 1.0)
    place(buf, bandpass(noise(0.1), 300, 2500) * exp_env(0.1, 0.03), 0.04, 0.8)
    place(buf, thump(200, 90, 0.15, 0.03), 0.01, 0.6)
    return buf


def lift():
    """Hoisting someone up for a slam: a rising whoosh with some strain."""
    seed(330)
    dur = 0.5
    n = noise(dur)
    t = np.linspace(0, 1, secs(dur))
    x = svf_sweep(n, 300 + 1500 * t ** 1.5, q=3.0) * np.sin(np.pi * t) ** 1.2
    return fade(x, 0.01, 0.05)


# --------------------------------------------------------------- the ring

def ring_springs(dur, amount=1.0):
    """The ring's springs and boards rattling after a body lands."""
    x = metal([97, 151, 233, 377, 612], dur, [0.3, 0.25, 0.18, 0.12, 0.08],
              [0.5, 0.4, 0.3, 0.2, 0.1], detune=0.02)
    wobble = 1 + 0.5 * np.sin(2 * np.pi * 13 * t_axis(dur))
    rattle = bandpass(noise(dur), 1500, 5000) * exp_env(dur, 0.12) * 0.1
    return (x * wobble * 0.5 + rattle) * amount


def slam(big, v):
    """A body hitting the canvas: boom, mat slap, springs, arena echo."""
    seed(400 + big * 10 + v)
    dur = 1.6 if big else 1.0
    x = mix(thump(110 if big else 140, 32, dur, 0.28 if big else 0.16, 4.0) * 1.3,
            slap(dur, 180, 1400, 0.09 if big else 0.06) * 1.6,
            slap(dur, 900, 4000, 0.025) * 0.6,
            lowpass(noise(dur), 220) * exp_env(dur, 0.25 if big else 0.12) * 2.0,
            ring_springs(dur, 0.8 if big else 0.4))
    x = drive(x * 1.4, 1.6)
    x = reverb(x, arena_ir(), wet=0.25 if big else 0.15)
    return fade(x, 0, 0.1)


def pluck(f, dur, damping=0.995, bright=0.5):
    """Karplus-Strong plucked string (used for the ropes)."""
    return karplus(f, dur, damping, 200 + 6000 * bright)


def rope(v):
    """Bouncing off the ropes: a deep twang, a creak, and the turnbuckle."""
    seed(500 + v)
    dur = 0.9
    f = 55 * rng.uniform(0.95, 1.08)
    x = mix(pluck(f, dur, 0.996, 0.25) * 1.2,
            pluck(f * 1.5, dur, 0.994, 0.3) * 0.5,
            thump(150, 70, dur, 0.05) * 0.6,
            bandpass(saw(sweep(180, 120, dur), dur), 400, 2500) * exp_env(dur, 0.06) * 0.25,
            metal([830, 1270], dur, [0.08, 0.06], [0.12, 0.08]))
    return fade(reverb(x, arena_ir(), 0.1), 0, 0.1)


def mat_slap(v):
    """The referee's hand slapping the canvas for the count."""
    seed(630 + v)
    dur = 0.8
    x = mix(slap(dur, 500, 4000, 0.02) * 1.6,
            thump(170, 70, dur, 0.06, 2.0) * 0.9,
            ring_springs(dur, 0.3))
    return fade(reverb(x, arena_ir(), 0.2), 0, 0.1)


def jump(double):
    seed(600 + double)
    dur = 0.22
    t = np.linspace(0, 1, secs(dur))
    x = svf_sweep(noise(dur), 600 + (2500 if double else 1400) * t, q=2.0) * np.sin(np.pi * t)
    if not double:  # a scuff off the mat
        x = mix(x, bandpass(noise(0.05), 300, 2000) * exp_env(0.05, 0.015) * 1.2)
    return fade(x, 0, 0.02)


def land(v):
    seed(610 + v)
    dur = 0.25
    return fade(mix(thump(130, 60, dur, 0.04, 1.5),
                    bandpass(noise(dur), 200, 1500) * exp_env(dur, 0.02) * 0.8,
                    ring_springs(dur, 0.15)), 0, 0.03)


def run_step(v):
    seed(620 + v)
    dur = 0.12
    return fade(mix(thump(160, 80, dur, 0.02, 1.2) * 0.8,
                    bandpass(noise(dur), 400, 2200) * exp_env(dur, 0.012)), 0, 0.02)


# ---------------------------------------------------------------- weapons

def chair_hit(v):
    """THE steel chair shot: a crack, a big inharmonic clang, and a buzz."""
    seed(700 + v)
    dur = 1.4
    k = rng.uniform(0.94, 1.06)
    ring = metal([412 * k, 1076 * k, 1733 * k, 2380 * k, 3211 * k, 4420 * k], dur,
                 [0.35, 0.22, 0.16, 0.1, 0.07, 0.05], [1.0, 0.8, 0.7, 0.5, 0.4, 0.3], detune=0.01)
    # Bent metal: ring-modulate a bit for that trashy clank.
    ring = ring * (1 + 0.4 * sine(37 * k, dur))
    x = mix(ring * 0.9,
            highpass(noise(dur), 2000) * exp_env(dur, 0.06) * 1.3,
            slap(dur, 600, 4000, 0.03) * 1.2,
            thump(150, 50, dur, 0.08, 3.0) * 1.0)
    x = drive(x * 1.3, 1.4)
    return fade(reverb(x, arena_ir(), 0.25), 0, 0.15)


def chair_clank(v, soft=False):
    """Picking up / dropping a chair: smaller metal rattles."""
    seed(720 + v + soft * 5)
    dur = 0.6
    buf = np.zeros(secs(dur))
    for i in range(2 if soft else 3):
        k = rng.uniform(0.9, 1.15)
        part = metal([640 * k, 1500 * k, 2600 * k], 0.5, [0.08, 0.05, 0.04], [0.8, 0.5, 0.3])
        part = mix(part, highpass(noise(0.5), 3000) * exp_env(0.5, 0.01) * 0.5)
        place(buf, part, i * rng.uniform(0.05, 0.09), [1.0, 0.6, 0.4][i] * (0.6 if soft else 1.0))
    return fade(buf, 0, 0.05)


def table_break():
    """A table snapping: a huge crack, wood knocks and splinters."""
    seed(800)
    dur = 1.8
    buf = np.zeros(secs(dur))
    place(buf, highpass(noise(0.05), 1000) * exp_env(0.05, 0.012), 0.0, 2.5)
    place(buf, metal([220, 530, 1210, 1900], 0.4, [0.05, 0.04, 0.03, 0.02], [1, 0.7, 0.5, 0.3]), 0.0, 1.0)
    place(buf, thump(100, 35, 1.0, 0.2, 4.0), 0.0, 1.4)
    for _ in range(90):  # splinters and bits landing
        at = abs(rng.normal(0.05, 0.25))
        d = rng.uniform(0.005, 0.03)
        place(buf, bandpass(noise(0.08), rng.uniform(800, 2000), rng.uniform(3000, 8000)) * exp_env(0.08, d),
              at, rng.uniform(0.15, 0.5))
    for at in [0.18, 0.34, 0.5]:  # big pieces hitting the floor
        place(buf, mix(thump(180, 80, 0.3, 0.04), metal([300, 760], 0.3, [0.04, 0.03])), at, 0.5)
    buf = drive(buf * 1.2, 1.5)
    return fade(reverb(buf, arena_ir(), 0.25), 0, 0.2)


def ladder_crash():
    """An aluminium ladder hitting the mat: a clattering metal crash."""
    seed(820)
    dur = 2.0
    buf = np.zeros(secs(dur))
    for i, at in enumerate([0.0, 0.07, 0.16, 0.31, 0.45, 0.62]):
        k = rng.uniform(0.85, 1.2)
        part = metal([520 * k, 1310 * k, 2200 * k, 3400 * k], 1.0, [0.2, 0.12, 0.08, 0.05])
        place(buf, mix(part, thump(130, 50, 1.0, 0.08)), at, 1.0 / (1 + i * 0.5))
    buf += ring_springs(dur, 0.7)
    buf = drive(buf, 1.5)
    return fade(reverb(buf, arena_ir(), 0.3), 0, 0.2)


def throw_whoosh():
    seed(830)
    return whoosh(1, 9)


# -------------------------------------------------------------- big moments

def ko():
    """Flying out of the arena: a blast, a rising shriek and sparkle."""
    seed(900)
    dur = 2.2
    buf = np.zeros(secs(dur))
    boom = mix(thump(90, 25, dur, 0.35, 5.0) * 1.5,
               lowpass(noise(dur), 800) * exp_env(dur, 0.3) * 1.5,
               highpass(noise(dur), 3000) * exp_env(dur, 0.05) * 0.8)
    buf += boom
    t = t_axis(dur)
    rise = saw(sweep(300, 2400, 0.7, 0.8), 0.7) * np.sin(np.pi * np.linspace(0, 1, secs(0.7))) * 0.25
    place(buf, lowpass(rise, 5000), 0.05)
    for i in range(14):  # twinkle as they become a star
        f = 2000 * 2 ** (i / 7)
        place(buf, sine(f, 0.4) * exp_env(0.4, 0.12), 0.35 + i * 0.045, 0.18)
    buf = drive(buf * 1.2, 1.4)
    return fade(reverb(buf, arena_ir(), 0.35), 0, 0.2)


def respawn():
    """Coming back on the respawn platform: a bright rising chime."""
    seed(910)
    dur = 1.0
    buf = np.zeros(secs(dur))
    for i, n in enumerate([0, 4, 7, 12, 16]):
        f = 660 * 2 ** (n / 12)
        place(buf, (sine(f, 0.6) + 0.3 * sine(f * 2, 0.6)) * exp_env(0.6, 0.2), i * 0.06, 0.3)
    return fade(reverb(buf, arena_ir(), 0.3), 0, 0.1)


def bell_strike(dur=2.5):
    """One hit of a boxing-style ring bell."""
    f = 1180
    ratios = [1.0, 2.01, 2.76, 4.07, 5.43, 6.8, 8.9]
    decays = [1.4, 0.9, 0.7, 0.4, 0.3, 0.2, 0.12]
    gains = [1.0, 0.6, 0.55, 0.35, 0.3, 0.2, 0.15]
    x = metal([f * r for r in ratios], dur, decays, gains, detune=0.001)
    x += highpass(noise(dur), 4000) * exp_env(dur, 0.004) * 0.6  # the hammer
    return x


def bell(times):
    seed(950 + times)
    dur = 0.32 * (times - 1) + 2.6
    buf = np.zeros(secs(dur))
    for i in range(times):
        place(buf, bell_strike(), i * 0.32, 1.0)
    return fade(reverb(buf, arena_ir(), 0.3), 0, 0.3)


# --------------------------------------------------------------------- UI

def ui_blip(f, f2, dur=0.08, gain=1.0):
    x = (tri(sweep(f, f2, dur), dur) * 0.6 + sine(sweep(f, f2, dur) * 2, dur) * 0.3) * exp_env(dur, dur * 0.35, 0.001)
    return fade(x * gain, 0, 0.01)


def ui_move():
    seed(1000)
    return ui_blip(880, 990, 0.06)


def ui_select():
    seed(1001)
    buf = np.zeros(secs(0.3))
    place(buf, ui_blip(660, 700, 0.08), 0.0)
    place(buf, ui_blip(990, 1050, 0.16), 0.06)
    return buf


def ui_back():
    seed(1002)
    buf = np.zeros(secs(0.25))
    place(buf, ui_blip(700, 650, 0.08), 0.0)
    place(buf, ui_blip(470, 430, 0.12), 0.06)
    return buf


def ui_lock():
    """Locking in a wrestler: a punch, a cymbal-ish shing and a chord."""
    seed(1003)
    dur = 1.6
    buf = np.zeros(secs(dur))
    buf += mix(hit(2, 0), length=secs(dur)) * 0.7
    shing = highpass(noise(dur), 5000) * exp_env(dur, 0.35) * 0.35
    chord = sum(saw(220 * 2 ** (n / 12), dur) for n in [0, 7, 12, 16]) / 4
    chord = lowpass(chord, 3000) * exp_env(dur, 0.4) * 0.35
    buf += shing + chord
    return fade(reverb(buf, arena_ir(), 0.3), 0, 0.2)


def countdown_tick():
    seed(1004)
    return ui_blip(520, 520, 0.18, 0.8)


def main():
    sounds = {}
    for v in range(3):
        sounds[f"hit_light_{v+1}"] = hit(0, v)
        sounds[f"hit_medium_{v+1}"] = hit(1, v)
        sounds[f"hit_heavy_{v+1}"] = hit(2, v)
        sounds[f"whoosh_light_{v+1}"] = whoosh(0, v)
        sounds[f"whoosh_medium_{v+1}"] = whoosh(1, v)
        sounds[f"whoosh_heavy_{v+1}"] = whoosh(2, v)
        sounds[f"rope_{v+1}"] = rope(v)
        sounds[f"land_{v+1}"] = land(v)
        sounds[f"step_{v+1}"] = run_step(v)
    for v in range(2):
        sounds[f"slam_{v+1}"] = slam(1, v)
        sounds[f"slam_small_{v+1}"] = slam(0, v)
        sounds[f"mat_slap_{v+1}"] = mat_slap(v)
        sounds[f"chair_hit_{v+1}"] = chair_hit(v)
    sounds["block"] = block()
    sounds["shield_break"] = shield_break()
    sounds["grab"] = grab()
    sounds["lift"] = lift()
    sounds["jump"] = jump(0)
    sounds["double_jump"] = jump(1)
    sounds["chair_pickup"] = chair_clank(0, soft=True)
    sounds["chair_drop"] = chair_clank(1)
    sounds["table_break"] = table_break()
    sounds["ladder_crash"] = ladder_crash()
    sounds["throw"] = throw_whoosh()
    sounds["ko"] = ko()
    sounds["respawn"] = respawn()
    sounds["bell_start"] = bell(2)
    sounds["bell_end"] = bell(3)
    sounds["ui_move"] = ui_move()
    sounds["ui_select"] = ui_select()
    sounds["ui_back"] = ui_back()
    sounds["ui_lock"] = ui_lock()
    sounds["tick"] = countdown_tick()
    # Quieter sounds are written quieter, so the mix is balanced before the
    # game touches any volume. Anything not listed peaks at -1 dB.
    levels = {"hit_light": -5, "hit_medium": -3, "whoosh": -9, "land": -10, "step": -16,
              "jump": -12, "double_jump": -12, "grab": -6, "lift": -10, "throw": -9, "block": -5,
              "rope": -4, "chair_pickup": -8, "chair_drop": -6, "slam_small": -3, "respawn": -8,
              "ui_move": -14, "ui_select": -10, "ui_back": -12, "ui_lock": -4, "tick": -10}
    for name, x in sounds.items():
        level = next((v for k, v in levels.items() if name == k or name.startswith(k + "_")), -1.0)
        write_wav(f"sfx/{name}.wav", x, peak_db=level)
    print(f"wrote {len(sounds)} sounds")


if __name__ == "__main__":
    main()
