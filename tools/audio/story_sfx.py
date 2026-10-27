"""Story mode sounds: the gunshot at the end of chapter 1, echoing down an
empty street. Writes audio/sfx/gunshot.wav.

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


if __name__ == "__main__":
    write_wav("sfx/gunshot.wav", gunshot(), peak_db=-1.0)
    print("wrote gunshot")
