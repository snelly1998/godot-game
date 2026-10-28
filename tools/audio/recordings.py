"""Real recordings for the game's sounds: where each one comes from, a cache
that fetches them the first time they're used, and helpers to cut a take out
of a longer recording.

The sources and their licences are credited in audio/CREDITS.txt.
The downloads go in tools/audio/models/recordings/ (not committed).
"""

import io
import os
import subprocess
import urllib.request
import zipfile

import numpy as np

from dsp import *  # noqa: F401,F403

CACHE = os.path.join(ROOT, "tools", "audio", "models", "recordings")
BSB = "https://bigsoundbank.com/UPLOAD/bwf-en/%s.wav"
OGA = "https://opengameart.org/sites/default/files/"

# BigSoundBank (Joseph Sardin, CC0): number -> what it is.
BIGSOUNDBANK = {
    "1926": "boxing bell, three hits", "1927": "boxing bell, three hits",
    "1483": "gong, strong", "1485": "gong, very strong",
    "2452": "body fall", "2453": "body fall", "2454": "body fall", "2455": "body fall", "2456": "body fall",
    "2459": "punch", "2460": "punch", "2461": "punch", "2462": "punch", "2463": "punch",
    "2464": "punch", "2465": "punch", "2466": "punch", "2467": "punch", "2468": "punch",
    "0444": "9 punches", "0806": "6 foley punches",
    "0597": "slaps", "1152": "20 spanks",
    "0206": "large spring stretched", "0360": "medium chain", "0361": "medium chain",
    "1818": "rope sliding", "1819": "rope sliding", "1820": "rope sliding",
    "3420": "rope creak", "3421": "rope creak", "3422": "rope creak", "3423": "rope creak",
    "1771": "steel bar falls", "1772": "steel bar falls", "1776": "two steel bars fall", "1777": "two steel bars fall",
    "0235": "iron bar falls", "2358": "metal gate slams", "2360": "metal gate slams",
    "1795": "whoosh, rope", "1796": "whoosh, rope", "1797": "whoosh, wooden stick",
    "1798": "whoosh, bamboo", "1799": "whoosh, wooden sheet", "1800": "whoosh, metal tube",
    "0165": "footsteps on a wooden floor", "1535": "trampoline",
    "0103": "door slam", "0223": "door slam", "1339": "door slam",
    "0516": "wooden chair falling",
}

# OpenGameArt: key -> (file or archive, member inside the archive, page).
OPENGAMEART = {
    "towel_floor": ("wet_towel_on_floor.7z", "wet_towel_on_floor/wet_towel_on_floor-%02d.flac",
                    "12-wet-towel-hittingfallingpunching-floor-sounds"),
    "towel_body": ("wet_towel_on_body.7z", "wet_towel_on_body/wet_towel_on_body-%02d.flac",
                   "40-wet-towel-clubpoundhitattack-sounds"),
    "hit": ("independent_nu_ljudbank-hits_and_punches.7z", "hits/hit%02d.mp3.flac", "37-hitspunches"),
    "wood": ("independent_nu_ljudbank-wood_crack_hit_destruction.7z", "wood_impact/impactwood%02d.mp3.flac",
             "35-wooden-crackshitsdestructions"),
    "crack": ("independent_nu_ljudbank-wood_crack_hit_destruction.7z", "wood_impact/crack%02d.mp3.flac",
              "35-wooden-crackshitsdestructions"),
    "break": ("sfx_breaking_and_falling.zip", "bfh1_%s.ogg", "75-cc0-breaking-falling-hit-sfx"),
    "metal": ("27-Metal-Audio-Samples-blacklodgegames.com_.zip",
              "27-Metal-Audio-Samples-blacklodgegames.com/%s_44k_32bit_stereo.wav", "27-metal-audio-samples-sfx"),
    "ooh": ("oooooooooo.ogg", None, "oooooooooooooo"),
    "quendel": ("gregor_quendel_-_free_crowd_cheering_sounds_-_mp3.zip",
                "Gregor Quendel - Free Crowd Cheering Sounds - MP3/Gregor Quendel - Crowd Cheering Sounds - %s.mp3",
                "free-crowd-cheering-sounds"),
}


# Freesound recordings made in a real wrestling ring. Freesound doesn't let
# scripts download, so get these by hand (free account) and save them under
# tools/audio/models/recordings/uploads/ with these names.
FREESOUND = {
    "ring_thud": ("kyles_454221.flac", "https://freesound.org/people/kyles/sounds/454221/"),
    "ring_bell": ("demon1696_531061.wav", "https://freesound.org/people/Demon1696/sounds/531061/"),
}


def _download(url, path):
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with urllib.request.urlopen(url, timeout=120) as r:
            data = r.read()
        with open(path + ".part", "wb") as f:
            f.write(data)
        os.replace(path + ".part", path)
    return path


def _decode(data, name):
    """Any audio file's bytes -> mono floats at SR (ffmpeg does the work)."""
    out = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", "pipe:0", "-f", "f32le", "-ac", "1",
                          "-ar", str(SR), "pipe:1"], input=data, capture_output=True, check=True).stdout
    x = np.frombuffer(out, dtype=np.float32).astype(float)
    if not len(x):
        raise ValueError("could not decode " + name)
    return x


_loaded = {}


def rec(key, n=None):
    """A recording: rec("2452") from BigSoundBank, or rec("towel_floor", 3)
    / rec("break", "wood_hit_01") from an OpenGameArt pack."""
    tag = (key, n)
    if tag in _loaded:
        return _loaded[tag]
    if key in FREESOUND:
        file, page = FREESOUND[key]
        path = os.path.join(CACHE, "uploads", file)
        if not os.path.exists(path):
            raise FileNotFoundError("download %s from %s and save it as %s" % (key, page, path))
        with open(path, "rb") as f:
            data = f.read()
    elif key in BIGSOUNDBANK:
        path = _download(BSB % key, os.path.join(CACHE, "bigsoundbank", key + ".wav"))
        with open(path, "rb") as f:
            data = f.read()
    else:
        file, member, _page = OPENGAMEART[key]
        path = _download(OGA + file, os.path.join(CACHE, "opengameart", file))
        if member is None:
            with open(path, "rb") as f:
                data = f.read()
        else:
            folder = path + ".d"
            if not os.path.isdir(folder):
                if file.endswith(".zip"):
                    zipfile.ZipFile(path).extractall(folder + ".part")
                else:
                    import py7zr  # pip install py7zr (only needed for the .7z packs)
                    with py7zr.SevenZipFile(path) as z:
                        z.extractall(folder + ".part")
                os.replace(folder + ".part", folder)
            with open(os.path.join(folder, member % n), "rb") as f:
                data = f.read()
    _loaded[tag] = _decode(data, "%s %s" % tag)
    return _loaded[tag]


def takes(x, floor_db=-30.0, gap=0.08, min_len=0.05):
    """Split a recording of several hits into the separate hits: each one
    starts where the level jumps above `floor_db` (from the loudest) and
    runs to the next one."""
    hop = secs(0.005)
    env = np.sqrt(np.convolve(x ** 2, np.ones(hop) / hop, "same"))[::hop]
    loud = env > env.max() * 10 ** (floor_db / 20)
    starts = []
    quiet_for = gap
    for i, on in enumerate(loud):
        if on and quiet_for >= gap:
            starts.append(i)
        quiet_for = 0.0 if on else quiet_for + hop / SR
    out = []
    for j, s in enumerate(starts):
        a = max(0, s * hop - secs(0.004))
        b = starts[j + 1] * hop - secs(0.004) if j + 1 < len(starts) else len(x)
        if b - a >= secs(min_len):
            out.append(fade(x[a:b].copy(), 0.002, min(0.03, (b - a) / SR / 3)))
    return out


def onset(x, floor_db=-14.0):
    """The recording from just before it gets loud, so a hit lands on the
    first frame (drops lead-in silence and handling noise)."""
    return takes(x, floor_db, gap=1e9)[0] if np.abs(x).max() > 0 else x


def at_peak(x, pre=0.012):
    """The recording from just before its loudest moment (for a take with
    breathing or shuffling before the hit)."""
    i = max(0, int(np.argmax(np.abs(x))) - secs(pre))
    return fade(x[i:].copy(), 0.002, 0.0)


def k(x, semis=0.0, gain=1.0, length=None):
    """A recording re-pitched by `semis` semitones, tape style (lower is also
    longer, which makes it sound bigger), cut to `length` seconds."""
    if semis:
        rate = 2 ** (semis / 12)
        n = int(len(x) / rate)
        x = np.interp(np.arange(n) * rate, np.arange(len(x)), x)
    if length is not None and len(x) > secs(length):
        x = fade(x[:secs(length)].copy(), 0, min(0.05, length / 3))
    return x * gain


def layer(*parts):
    """parts: (sound, start seconds) pairs, summed into one buffer."""
    end = max(secs(at) + len(x) for x, at in parts)
    out = np.zeros(end)
    for x, at in parts:
        out[secs(at):secs(at) + len(x)] += x
    return out


def level(x, db, window=0.3):
    """Scale x so its first `window` seconds sit at `db` RMS."""
    rms = np.sqrt(np.mean(x[:secs(window)] ** 2))
    return x * 10 ** (db / 20) / max(rms, 1e-9)
