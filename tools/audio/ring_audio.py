"""Wrestling sounds from real recordings: bumps on the ring, chops, punches,
ropes, chairs, tables, ladders, the ring bell, and the arena crowd. Writes
audio/sfx/*.wav and audio/crowd/*.ogg over the synthesized ones (same names,
about the same loudness). The menu blips, the gunshot and the shield break
stay as sfx.py / story_sfx.py make them.

The recordings and their licences are listed in recordings.py and
audio/CREDITS.txt. They're downloaded into tools/audio/models/recordings/
the first time this runs (needs py7zr: pip install py7zr).

How a ring sounds: a wrestling ring is wooden boards on a steel frame with
springs or a thin foam pad, under canvas. A bump is a body slapping the
canvas, the boards booming underneath, and the frame rattling. So a bump here
is a real body fall, a wet-towel slap on a floor (the old foley trick for
skin), the low boom of a slammed door under it, and a stretched spring for
the frame, all in a big room.

Run from the project folder:  python3 tools/audio/ring_audio.py
"""

import numpy as np

from recordings import *  # noqa: F401,F403

# Loudness of each sound (RMS of its first 0.3 s, dB), from the old set so
# hits, steps and menus keep the same balance.
LOUD = {
    "bell_end": -13.7, "bell_start": -13.9, "block": -20.0, "chair_drop": -18.0, "chair_hit": -9.0,
    "chair_pickup": -22.9, "double_jump": -24.0, "gong": -8.0, "grab": -16.0, "hit_heavy": -5.0,
    "hit_light": -14.0, "hit_medium": -14.0, "jump": -26.3, "ko": -4.0, "ladder_crash": -9.8,
    "land": -17.0, "lift": -18.0, "mat_slap": -14.0, "rope": -16.6, "slam": -4.0, "slam_small": -6.5,
    "step": -27.0, "table_break": -9.0, "throw": -20.0, "whoosh_heavy": -20.5, "whoosh_light": -24.0,
    "whoosh_medium": -21.0,
}


def loudness(x, db):
    """Bring x to `db` RMS, then compress and soft-limit the peaks under -1 dB."""
    x = level(x, db)
    x = compress(x, 0.5, 4.0, 0.001, 0.06)
    return limit(x, 0.89)


ARENA = None


def arena(x, wet=0.18):
    """A touch of a big hall, so a hit sounds like it's in a building."""
    global ARENA
    if ARENA is None:
        seed(1)
        ARENA = make_ir(1.6, 0.45, damp=3500, predelay=0.02)
    return reverb(x, ARENA, wet)


def save(name, x, variant=None):
    base = name if variant is None else "%s_%d" % (name, variant)
    x = np.concatenate([x, np.zeros(secs(0.1))])  # Room for trim()'s fade.
    write_wav("sfx/%s.wav" % base, loudness(fade(x, 0.0, 0.02), LOUD[name]), None)


def loudest(clips, n):
    """The n loudest takes, in recording order."""
    order = sorted(range(len(clips)), key=lambda i: -np.abs(clips[i]).max())[:n]
    return [clips[i] for i in sorted(order)]


def norm(x):
    return x / max(np.abs(x).max(), 1e-9)


def boards(semis=-12, gain=1.0, length=0.6):
    """The boom of the ring's boards: a slammed door, an octave down, with
    only the lows left."""
    return lowpass(k(norm(onset(rec("0103"))), semis, gain, length), 260, 4)


def frame(i, gain=0.3):
    """The ring frame rattling: a short burst of a stretched steel spring."""
    springs = loudest([t for t in takes(rec("0206"), -26) if 0.12 < len(t) / SR < 0.5], 6)
    return highpass(k(norm(springs[i % len(springs)]), -2, gain, 0.35), 300)


def build_sfx():
    slaps = [onset(t) for t in loudest(takes(rec("0597")), 6)]            # Chops: a hand on bare skin.
    punches = [norm(onset(rec(n))) for n in ("2459", "2461", "2463", "2465", "2467", "2468")]
    body_hits = [norm(onset(rec("hit", n))) for n in (20, 30, 10, 1, 5)]
    towel_body = [norm(onset(rec("towel_body", n))) for n in (5, 10, 1, 20)]
    towel_floor = [norm(onset(rec("towel_floor", n))) for n in (3, 5, 8, 2)]
    falls = [norm(onset(rec(n))) for n in ("2454", "2452", "2455", "2453", "2456")]

    # --- Strikes. Light: chops. Medium: punches. Heavy: a punch with a body hit.
    for i in range(3):
        save("hit_light", arena(layer((norm(slaps[i]), 0), (k(towel_body[i], 2, 0.25), 0)), 0.12), i + 1)
        save("hit_medium", arena(layer((punches[i], 0), (k(body_hits[i + 1], 0, 0.4), 0),
                                       (k(slaps[i + 3], -2, 0.3), 0)), 0.14), i + 1)
        save("hit_heavy", arena(layer((k(body_hits[i], -2), 0), (k(punches[i + 3], -3, 0.7), 0),
                                      (k(towel_body[i + 1], -4, 0.5), 0.004), (boards(-12, 0.25, 0.4), 0)), 0.22), i + 1)
    save("block", lowpass(layer((k(punches[4], -2, 0.8), 0), (k(towel_body[3], -3, 0.6), 0)), 1800))
    save("ko", arena(layer((k(body_hits[0], -3), 0), (k(punches[5], -4, 0.6), 0.005),
                           (k(falls[0], -3, 0.7), 0.01), (boards(-12, 0.9, 0.9), 0.01)), 0.35))

    # --- The ring: bodies on canvas over boards, the frame rattling.
    for i in range(2):
        save("slam", arena(layer((k(falls[i], -3), 0), (k(towel_floor[i], -4, 0.8), 0),
                                 (boards(-12, 1.0, 0.9), 0.005), (frame(i, 0.25), 0.02)), 0.3), i + 1)
        save("slam_small", arena(layer((k(falls[i + 2], -1), 0), (k(towel_floor[i + 2], -2, 0.7), 0),
                                       (boards(-10, 0.5, 0.5), 0.005), (frame(i + 2, 0.15), 0.02)), 0.2), i + 1)
        save("mat_slap", arena(layer((k(towel_floor[i + 1], 0), 0), (norm(slaps[i + 2]) * 0.6, 0),
                                     (boards(-8, 0.35, 0.35), 0)), 0.18), i + 1)
    steps = [onset(t) for t in loudest(takes(rec("0165")), 6)]
    for i in range(3):
        save("land", arena(layer((k(falls[i + 2], 3, 0.6, 0.5), 0), (norm(steps[i]), 0),
                                 (boards(-6, 0.3, 0.3), 0)), 0.1), i + 1)
        save("step", norm(steps[i + 3]), i + 1)

    # --- Ropes: the cable taking a body's weight, the turnbuckle spring
    # stretching, the rope creaking as it comes back.
    creaks = [norm(t) for t in takes(rec("3421")) + takes(rec("3420")) if len(t) > secs(0.25)]
    for i in range(3):
        save("rope", arena(layer((k(towel_body[i], -6, 0.7), 0), (frame(i + 3, 0.6), 0.0),
                                 (k(norm(onset(rec(("1818", "1819", "1818")[i]))), 0, 0.4, 0.6), 0.02),
                                 (k(creaks[i % len(creaks)], -3, 0.5), 0.1)), 0.15), i + 1)

    # --- Moving: whooshes of real sticks and ropes through the air.
    whooshes = {"light": [("1797", 4), ("1798", 3), ("1795", 6)],
                "medium": [("1795", 0), ("1796", 0), ("1799", 0)],
                "heavy": [("1800", -3), ("1799", -4), ("1796", -4)]}
    for size, picks in whooshes.items():
        for j, (n, semis) in enumerate(picks):
            save("whoosh_" + size, k(norm(onset(rec(n), -40)), semis), j + 1)
    bounce = loudest([t for t in takes(rec("1535")) if len(t) > secs(0.3)], 3)
    save("jump", layer((k(norm(bounce[0]), -2, 0.8, 0.5), 0), (k(steps[0], 0, 0.6), 0)))
    save("double_jump", k(norm(onset(rec("1795"), -40)), 5))
    save("grab", layer((k(towel_body[2], 3, 0.8), 0), (norm(slaps[5]) * 0.4, 0)))
    save("lift", layer((k(towel_body[3], -5, 0.6), 0), (k(creaks[0], -6, 0.3), 0.05)))
    save("throw", layer((k(norm(onset(rec("1796"), -40)), -3), 0), (k(towel_body[0], -4, 0.4), 0.05)))

    # --- Weapons: a steel chair, a ladder, a wooden table.
    for i, n in enumerate(("dull_metal_collision_10", "dull_metal_collision_07")):
        save("chair_hit", arena(layer((k(norm(onset(rec("metal", n))), -1), 0),
                                      (k(norm(onset(takes(rec("2358"))[0])), 0, 0.6, 0.6), 0),
                                      (k(norm(onset(rec("break", "metal_hit_0%d" % (i + 1)))), -2, 0.5), 0),
                                      (k(body_hits[i], -2, 0.6), 0)), 0.25), i + 1)
    save("chair_drop", arena(layer((k(norm(onset(rec("break", "metal_falling_01"))), -2), 0),
                                   (k(norm(onset(rec("1771"))), -1, 0.6), 0.06)), 0.15))
    save("chair_pickup", layer((k(norm(onset(takes(rec("0360"))[0])), 0, 0.7, 0.6), 0),
                               (k(norm(onset(rec("metal", "wobble_08"))), 0, 0.3), 0)))
    save("ladder_crash", arena(layer((k(norm(onset(rec("1776"))), -2), 0), (k(norm(onset(rec("2360"))), -2, 0.7, 1.5), 0),
                                     (k(falls[1], -3, 0.6), 0), (boards(-12, 0.6, 0.6), 0)), 0.3))
    save("table_break", arena(layer((k(norm(onset(takes(rec("wood", 5))[0])), -2, 1.0, 1.4), 0), (k(norm(onset(rec("crack", 1))), 0, 0.8), 0.01),
                                    (k(norm(onset(rec("break", "wood_breaking_01"))), -2, 0.7), 0.03),
                                    (k(norm(onset(rec("break", "wood_breaking_03"))), 0, 0.5), 0.12),
                                    (k(falls[0], -3, 0.7), 0), (boards(-12, 0.7, 0.7), 0)), 0.3))

    # --- The ring bell (a real boxing bell) and the gong.
    save("bell_start", k(norm(onset(takes(rec("1927"))[0], -30)), 0, 1.0, 2.5))
    save("bell_end", k(norm(onset(rec("1926"), -30)), 0, 1.0, 4.5))
    save("gong", arena(k(norm(onset(rec("1485"))), -5, 1.0, 7.0), 0.3))


# ---------------------------------------------------------------- crowd

def quendel(name):
    return norm(rec("quendel", name))


def beat_loop(x, start, approx):
    """A loop of a rhythmic crowd that keeps the rhythm going across the loop
    point: its length is a whole number of beats near `approx` seconds."""
    seg = x[secs(start):secs(start + 6)]
    env = np.sqrt(np.convolve(seg ** 2, np.ones(441) / 441, "same"))[::441]  # 100 per second
    env = env - env.mean()
    ac = np.correlate(env, env, "full")[len(env) - 1:]
    lag = np.argmax(ac[30:150]) + 30  # A beat between 0.3 s and 1.5 s.
    beats = max(1, round(approx * 100 / lag))
    dur = beats * lag / 100
    return make_loop(x[secs(start):secs(start + dur + 1.5)], dur, 1.5)


def one_shot(x, start, dur, attack=0.15, release=1.5):
    return fade(x[secs(start):secs(start + dur)].copy(), attack, release)


def crowd_of(voice, people, spread, seed_n, pitch=(-5, 4), tail=0.3):
    """One recorded voice turned into a crowd: many copies, each a bit
    higher or lower, a little late, and further away."""
    r = np.random.default_rng(seed_n)
    parts = []
    for _ in range(people):
        semis = r.uniform(*pitch)
        far = r.uniform(0.2, 1.0)
        v = lowpass(k(voice, semis), 1500 + 3500 * far)
        parts.append((v * far * r.uniform(0.6, 1.0), r.uniform(0, spread)))
    out = layer(*parts)
    out = np.concatenate([out, np.zeros(secs(tail))])
    return arena(out, 0.5)


def build_crowd():
    bed = quendel("10 - Ambience")
    write_ogg("crowd/crowd_bed.ogg", make_loop(bed[secs(2):secs(15.5)], 12.0, 1.5), -6)
    hype = quendel("02 - Strong cheering and soft rhythmic cheering")
    write_ogg("crowd/crowd_hype.ogg", make_loop(hype[secs(3):secs(16.5)], 12.0, 1.5), -3)
    write_ogg("crowd/crowd_chant.ogg", beat_loop(quendel("08 - Rhythmic cheering"), 2.0, 8.0), -3)
    write_ogg("crowd/cheer_1.ogg", one_shot(quendel("03 - Strong cheering - I"), 1.0, 7.3), -3)
    write_ogg("crowd/cheer_2.ogg", one_shot(quendel("05 - Soft cheering - I"), 1.0, 7.3), -3)
    write_ogg("crowd/pop.ogg", one_shot(quendel("04 - Strong cheering - II - Short"), 0.2, 8.8, 0.05, 2.5), -2)
    # "Ooh" and the gasp: AuraVoice's "ooooh" (CC0) sung by a whole arena,
    # over the room's murmur.
    ooh = norm(onset(rec("ooh")))
    room = bed[secs(20):secs(26)] * 0.12
    for i in range(2):
        x = crowd_of(ooh, 40, 0.25, 50 + i, (-6 + i, 3 + i))
        write_ogg("crowd/ooh_%d.ogg" % (i + 1), fade(layer((x, 0), (room[:len(x)], 0)), 0.05, 1.0), -3)
    gasp = crowd_of(k(ooh, 2, 1.0, 0.7), 40, 0.08, 60, (-4, 5), 0.6)
    write_ogg("crowd/gasp.ogg", fade(layer((gasp, 0), (room[:len(gasp)], 0)), 0.02, 0.6), -5)


if __name__ == "__main__":
    build_sfx()
    build_crowd()
    print("wrote audio/sfx/ and audio/crowd/ from real recordings")
