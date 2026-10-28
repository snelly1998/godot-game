"""Sound effects from real recordings: hits, slams, steps, ropes, chairs,
tables, ladders, the ring bell and menu blips. Writes audio/sfx/*.wav over
the synthesized ones from sfx.py (same names, about the same loudness).

The recordings are Kenney's CC0 packs (Impact Sounds, RPG Audio, Interface
Sounds; www.kenney.nl). They're fetched from a GitHub mirror of kenney.nl
into tools/audio/models/kenney/ (not committed) the first time this runs.
Each game sound is one or more recordings, re-pitched, layered and given a
touch of arena reverb so a punch sounds like it's in a building.

Run from the project folder:  python3 tools/audio/recorded_sfx.py
"""

import os
import subprocess

import numpy as np

from dsp import *  # noqa: F401,F403

KENNEY_REPO = "https://github.com/ETdoFresh/kenney.nl"
KENNEY_COMMIT = "45df48c4d45f8716216b1a9e22df0b69cd9f5932"
PACKS = ["kenney_impactsounds", "kenney_rpgaudio", "kenney_interfacesounds"]
CACHE = os.path.join(ROOT, "tools", "audio", "models", "kenney")

# Loudness of each sound (RMS of its first 0.3 s, dB), taken from the old
# synthesized set so hits, steps and menus keep the same balance, except the
# loudest ones: those were squashed flat to get that loud, so they sit a few
# dB lower (capped at -9) and keep some punch.
LOUD = {
    "bell_end": -13.7, "bell_start": -13.9, "block": -20.0, "chair_drop": -21.8, "chair_hit": -9.0,
    "chair_pickup": -22.9, "double_jump": -26.6, "gong": -9.0, "grab": -18.8, "hit_heavy": -9.0,
    "hit_light": -23.9, "hit_medium": -19.7, "jump": -26.3, "ko": -9.0, "ladder_crash": -9.8,
    "land": -23.7, "lift": -23.7, "mat_slap": -16.9, "respawn": -18.7, "rope": -16.6,
    "shield_break": -18.6, "slam": -9.0, "slam_small": -10.0, "step": -30.5, "table_break": -9.0,
    "throw": -23.8, "tick": -21.7, "ui_back": -27.1, "ui_lock": -13.6, "ui_move": -26.9,
    "ui_select": -24.6, "whoosh_heavy": -22.8, "whoosh_light": -24.0, "whoosh_medium": -23.5,
}


def loudness(x, db):
    """Bring x to `db` RMS, then compress and soft-limit the peaks under -1 dB."""
    rms = np.sqrt(np.mean(x[:secs(0.3)] ** 2))
    x = x * 10 ** (db / 20) / max(rms, 1e-9)
    x = compress(x, 0.5, 4.0, 0.001, 0.06)
    return limit(x, 0.89)


def fetch():
    if os.path.isdir(os.path.join(CACHE, PACKS[0])):
        return
    os.makedirs(os.path.dirname(CACHE), exist_ok=True)
    run = lambda *a: subprocess.run(["git", *a], check=True, cwd=CACHE if os.path.isdir(CACHE) else None)
    run("clone", "--filter=blob:none", "--no-checkout", KENNEY_REPO, CACHE)
    run("sparse-checkout", "set", "--no-cone", *[p + "/" for p in PACKS])
    run("checkout", KENNEY_COMMIT)


_loaded = {}


def rec(name):
    """A recording by file name (no extension), as mono floats at SR."""
    if name not in _loaded:
        for pack in PACKS:
            path = os.path.join(CACHE, pack, "Audio", name + ".ogg")
            if os.path.exists(path):
                x, sr = sf.read(path, always_2d=True)
                x = x.mean(axis=1)
                if sr != SR:
                    x = signal.resample_poly(x, SR, sr)
                _loaded[name] = x
                break
        else:
            raise FileNotFoundError(name)
    return _loaded[name]


def k(name, semis=0.0, gain=1.0):
    """A recording re-pitched by `semis` semitones (tape style: lower is
    also longer, which makes things sound bigger and heavier)."""
    x = rec(name)
    if semis:
        rate = 2 ** (semis / 12)
        n = int(len(x) / rate)
        x = np.interp(np.arange(n) * rate, np.arange(len(x)), x)
    return x * gain


def layer(*parts):
    """parts: (sound, start seconds) pairs, summed into one buffer."""
    end = max(secs(at) + len(x) for x, at in parts)
    out = np.zeros(end)
    for x, at in parts:
        out[secs(at):secs(at) + len(x)] += x
    return out


ARENA = None


def arena(x, wet=0.18):
    global ARENA
    if ARENA is None:
        seed(1)
        ARENA = make_ir(1.4, 0.4, damp=3500, predelay=0.02)
    return reverb(x, ARENA, wet)


def save(name, x, variant=None):
    base = name if variant is None else "%s_%d" % (name, variant)
    x = np.concatenate([x, np.zeros(secs(0.1))])  # Room for trim()'s fade.
    write_wav("sfx/%s.wav" % base, loudness(fade(x, 0.0, 0.02), LOUD[name]), None)


def v(n):
    """Kenney numbers its takes 000..004."""
    return "%03d" % n


def build():
    # --- Strikes: a real punch, with a lower soft body hit under the big ones.
    for i in range(3):
        save("hit_light", arena(layer((k("impactPunch_medium_" + v(i), 3), 0),
                                      (k("impactSoft_medium_" + v(i), 2, 0.3), 0)), 0.08), i + 1)
        save("hit_medium", arena(layer((k("impactPunch_medium_" + v(i + 2)), 0),
                                       (k("impactSoft_heavy_" + v(i), 0, 0.45), 0)), 0.12), i + 1)
        save("hit_heavy", arena(layer((k("impactPunch_heavy_" + v(i), -1), 0),
                                      (k("impactSoft_heavy_" + v(i + 1), -4, 0.7), 0),
                                      (k("impactWood_heavy_" + v(i), -6, 0.25), 0.005)), 0.2), i + 1)
    save("block", layer((k("impactSoft_medium_003", 0, 0.8), 0), (k("impactPlate_light_001", -3, 0.25), 0)))
    save("ko", arena(layer((k("impactPunch_heavy_003", -3), 0), (k("impactPunch_heavy_004", -5, 0.6), 0.01),
                           (k("impactSoft_heavy_004", -7, 0.8), 0), (k("impactWood_heavy_004", -8, 0.4), 0.01)), 0.35))

    # --- The ring: bodies hitting a canvas over wooden boards.
    for i in range(2):
        save("slam", arena(layer((k("impactSoft_heavy_" + v(i), -5), 0),
                                 (k("impactWood_heavy_" + v(i + 1), -7, 0.8), 0.004),
                                 (k("impactPlank_medium_" + v(i), -6, 0.5), 0.01),
                                 (k("impactPunch_heavy_" + v(i + 2), -6, 0.4), 0)), 0.3), i + 1)
        save("slam_small", arena(layer((k("impactSoft_heavy_" + v(i + 2), -2), 0),
                                       (k("impactWood_medium_" + v(i), -5, 0.6), 0.004)), 0.18), i + 1)
        save("mat_slap", arena(layer((k("impactSoft_medium_" + v(i), -2), 0),
                                     (k("impactWood_light_" + v(i), -4, 0.7), 0)), 0.15), i + 1)
    for i in range(3):
        save("land", layer((k("impactSoft_medium_" + v(i + 1), -3), 0), (k("footstep_wood_" + v(i), -2, 0.6), 0)), i + 1)
        save("step", k("footstep_wood_" + v(i + 1)), i + 1)
        # Ropes: the creak of a rope taking weight, with the thud of the body.
        save("rope", arena(layer((k("creak%d" % (i + 1), -2), 0), (k("impactSoft_medium_" + v(i), -4, 0.5), 0)), 0.12), i + 1)

    # --- Moving around: cloth and leather.
    for i, size in enumerate(["light", "medium", "heavy"]):
        for j in range(3):
            save("whoosh_" + size, k("cloth%d" % (j + 1), [5, 1, -3][i]), j + 1)
    save("jump", layer((k("cloth2", 3), 0), (k("footstep_wood_003", 2, 0.5), 0)))
    save("double_jump", k("cloth4", 6))
    save("grab", layer((k("handleSmallLeather"), 0), (k("cloth1", 0, 0.6), 0)))
    save("lift", layer((k("clothBelt"), 0), (k("cloth3", -2, 0.6), 0.05)))
    save("throw", layer((k("cloth4", -2), 0), (k("clothBelt2", 0, 0.6), 0.03)))

    # --- Weapons.
    for i in range(2):
        save("chair_hit", arena(layer((k("impactMetal_heavy_" + v(i), -2), 0),
                                      (k("impactPlate_heavy_" + v(i), -3, 0.7), 0),
                                      (k("impactPunch_heavy_" + v(i), -2, 0.4), 0)), 0.25), i + 1)
    save("chair_drop", arena(layer((k("impactMetal_medium_000", -2), 0), (k("impactMetal_light_001", -1, 0.5), 0.14),
                                   (k("impactMetal_light_002", 0, 0.25), 0.24)), 0.15))
    save("chair_pickup", layer((k("impactMetal_light_003", 0, 0.6), 0), (k("cloth2", 0, 0.5), 0)))
    save("ladder_crash", arena(layer((k("impactMetal_heavy_002", -4), 0), (k("impactSoft_heavy_003", -5, 0.8), 0),
                                     (k("impactMetal_heavy_003", -2, 0.7), 0.09), (k("impactMetal_medium_001", -1, 0.6), 0.2),
                                     (k("impactMetal_light_004", 0, 0.4), 0.33)), 0.3))
    save("table_break", arena(layer((k("impactSoft_heavy_004", -6), 0), (k("impactWood_heavy_000", -3), 0),
                                    (k("impactWood_heavy_002", -1, 0.8), 0.03), (k("impactPlank_medium_002", 0, 0.7), 0.06),
                                    (k("impactWood_medium_003", 2, 0.6), 0.12), (k("impactWood_light_004", 4, 0.4), 0.2),
                                    (k("impactWood_light_002", 3, 0.3), 0.31)), 0.3))
    save("shield_break", arena(layer((k("impactGlass_heavy_000"), 0), (k("impactGlass_medium_002", 2, 0.6), 0.05)), 0.2))

    # --- The bell: a real bell hit, rung like a ring bell.
    ding = lambda n, gap: layer(*[(k("impactBell_heavy_" + v(j % 5), 0, 1.0 - 0.05 * j), j * gap) for j in range(n)])
    save("bell_start", arena(ding(3, 0.33), 0.2))
    save("bell_end", arena(ding(6, 0.2), 0.2))
    save("gong", arena(layer((k("impactBell_heavy_000", -19), 0), (k("impactMetal_heavy_000", -17, 0.4), 0)), 0.4))

    # --- Menus and match UI.
    save("ui_move", k("tick_002"))
    save("ui_select", k("select_002"))
    save("ui_back", k("back_002"))
    save("ui_lock", k("confirmation_002"))
    save("tick", k("tick_001"))
    save("respawn", k("maximize_006"))


if __name__ == "__main__":
    fetch()
    build()
    print("wrote audio/sfx/ from Kenney recordings")
