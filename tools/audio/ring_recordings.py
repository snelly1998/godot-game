"""The sounds recorded in a real wrestling ring, cut straight from the
recordings (no pitching, layering or added reverb):

  slam, slam_small, land  kyles: "thud impact wrestling ring heavy wrestler
                          fall on mat +breath exhale" (freesound 454221, CC0)
  mat, tune_up            kyles again: the last 4 falls of the same recording
                          (Jared's pick). mat = the whole fall, as loud as the
                          slams (every slam uses them); tune_up = just the
                          thud, softer, for stomping/slapping the mat before
                          a finisher.
  bell_start, bell_end    Demon1696: "Ring the Bell! Wrestling.wav"
                          (freesound 531061, CC-BY 3.0)

Freesound doesn't let scripts download, so get the two files by hand (free
account) and save them in tools/audio/models/recordings/ as
kyles_454221.flac and demon1696_531061.wav. Each cut is set to the loudness
of the sound it replaces, so the mix stays balanced. Credits: audio/CREDITS.txt.

Run from the project folder, after sfx.py:  python3 tools/audio/ring_recordings.py
"""

import os
import subprocess

import numpy as np
import soundfile as sf

from dsp import *  # noqa: F401,F403

SRC = os.path.join(ROOT, "tools", "audio", "models", "recordings")


def load(name):
    out = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(SRC, name), "-f", "f32le",
                          "-ac", "1", "-ar", str(SR), "pipe:1"], capture_output=True, check=True).stdout
    return np.frombuffer(out, dtype=np.float32).astype(float)


def falls(x):
    """The separate falls in kyles' recording: each one cut from just before
    its thud to just before the next fall starts (dropping the shuffling and
    breathing before it)."""
    hop = secs(0.01)
    env = np.sqrt(np.convolve(x ** 2, np.ones(hop) / hop, "same"))
    quiet = env < env.max() * 10 ** (-50 / 20)
    cuts, out = [], []
    i = 0
    while i < len(x):
        # A fall: a stretch of sound between silences longer than 0.5 s.
        while i < len(x) and quiet[i]:
            i += 1
        start = i
        gap = 0
        while i < len(x) and gap < secs(0.5):
            gap = gap + 1 if quiet[i] else 0
            i += 1
        if i - start > secs(0.3):
            cuts.append((start, i))
    for a, b in cuts:
        peak = a + int(np.argmax(np.abs(x[a:b])))
        out.append(fade(x[max(a, peak - secs(0.01)):b].copy(), 0.003, 0.15))
    return out


def save(name, x):
    """Write x over audio/sfx/<name>.wav at the old file's peak level."""
    path = os.path.join(OUT, "sfx", name + ".wav")
    old, _ = sf.read(path)
    peak_db = 20 * np.log10(np.abs(old).max())
    write_wav("sfx/%s.wav" % name, x, peak_db)


def save_like(name, x, like, db=0.0):
    """Write x as audio/sfx/<name>.wav at the peak level of sfx/<like>.wav (+ db)."""
    old, _ = sf.read(os.path.join(OUT, "sfx", like + ".wav"))
    write_wav("sfx/%s.wav" % name, x, 20 * np.log10(np.abs(old).max()) + db)


def main():
    takes = falls(load("kyles_454221.flac"))
    # Biggest, deepest falls for slams; the rest for smaller bumps and landings.
    for i, n in enumerate((5, 0)):
        save("slam_%d" % (i + 1), takes[n])
    for i, n in enumerate((6, 8)):
        save("slam_small_%d" % (i + 1), takes[n])
    for i, n in enumerate((4, 9, 3)):
        save("land_%d" % (i + 1), takes[n])

    # The mat: the last 4 falls, loud for slams, and a short soft thud for tune-ups.
    for i, take in enumerate(takes[-4:]):
        save_like("mat_%d" % (i + 1), take, "slam_1")
        save_like("tune_up_%d" % (i + 1), fade(take[:secs(0.45)].copy(), 0, 0.2), "slam_small_1", -6.0)

    bell = load("demon1696_531061.wav")
    start = int(np.argmax(np.abs(bell) > np.abs(bell).max() * 0.1)) - secs(0.01)
    bell = bell[max(0, start):]
    save("bell_start", fade(bell[:secs(2.4)], 0, 0.3))
    save("bell_end", fade(bell[:secs(5.6)], 0, 0.6))
    print("wrote %d falls' worth of bumps and the bell" % len(takes))


if __name__ == "__main__":
    main()
