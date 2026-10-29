"""Story mode sounds: the gunshot at the end of chapter 1, echoing down an
empty street, and the gong that means the Night Warden is here. Writes
audio/sfx/gunshot.wav and audio/sfx/gong.wav.

Run from the project folder:  python3 tools/audio/story_sfx.py
"""

import numpy as np

from dsp import *  # noqa: F401,F403


def gunshot():
    """A sharp crack, a low boom, and the street throwing it back."""
    seed(1300)
    dur = 2.4
    buf = np.zeros(secs(dur))
    crack = highpass(noise(0.03), 1500) * exp_env(0.03, 0.006, 0.0002) * 1.6
    boom = drive(sine(sweep(160, 40, 0.5, 2.0), 0.5) * exp_env(0.5, 0.12, 0.0005), 4.0)
    body = lowpass(noise(0.4), 1800) * exp_env(0.4, 0.07, 0.0005)
    place(buf, crack, 0.0)
    place(buf, boom, 0.0, 1.2)
    place(buf, body, 0.0, 0.9)
    # Slap-back off the buildings, then a long tail.
    street = make_ir(2.2, 0.7, damp=2500, predelay=0.03)
    buf = reverb(buf, street, wet=0.45)
    for i, at in enumerate((0.16, 0.34, 0.55)):
        place(buf, lowpass(buf[:secs(0.25)], 2500 - i * 600), at, 0.32 / (i + 1))
    return fade(limit(buf), 0, 0.4)


def gong():
    """One huge, slow gong in a dark arena: a soft mallet thud, then a cluster
    of out-of-tune partials that beat against each other and fade for ages."""
    seed(1301)
    dur = 7.0
    buf = np.zeros(secs(dur))
    base = 58.0
    for ratio, gain, decay in ((1.0, 1.0, 2.6), (1.52, 0.55, 1.9), (2.03, 0.5, 1.6), (2.41, 0.35, 1.3),
                               (2.94, 0.3, 1.1), (3.6, 0.18, 0.8), (4.33, 0.12, 0.6)):
        for detune in (-0.004, 0.004):  # Two close tones per partial: the shimmer.
            tone = sine(base * ratio * (1.0 + detune), dur) * exp_env(dur, decay, 0.04)
            place(buf, tone, 0.0, gain * 0.5)
    thud = lowpass(noise(0.12), 400) * exp_env(0.12, 0.04, 0.003)
    place(buf, thud, 0.0, 1.2)
    hall = make_ir(4.0, 1.6, damp=2200, predelay=0.04)
    buf = reverb(buf, hall, wet=0.5)
    return fade(limit(buf), 0, 1.5)


if __name__ == "__main__":
    write_wav("sfx/gunshot.wav", gunshot(), peak_db=-1.0)
    write_wav("sfx/gong.wav", gong(), peak_db=-1.0)
    print("wrote gunshot, gong")
