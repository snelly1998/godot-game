"""The crowd: hundreds of synthetic voices plus clapping, whistles and stomps.
Writes audio/crowd/*.ogg.

Each "voice" is a buzzy source (like vocal cords) at its own pitch, shaped
into a vowel by formant filters. Filters are linear, so every voice using
the same vowel is summed first and filtered once, which keeps it fast.

  crowd_bed.ogg    loop: a full arena murmuring between moves
  crowd_hype.ogg   loop: cheering, clapping and whistling (fades in as the meters fill)
  crowd_chant.ogg  loop: everyone clapping and stomping in time (both meters high)
  cheer_*.ogg      one-shots: a pop for a big move
  pop.ogg          one-shot: the huge reaction to a KO
  ooh_*.ogg        one-shots: "ooooh" for a nasty slam
  gasp.ogg         one-shot: a sharp intake of breath
"""

import numpy as np

from dsp import *  # noqa: F401,F403

# Formants (Hz) for a few vowels, for an adult male voice. Women and kids
# are scaled up.
VOWELS = {
    "ah": (730, 1090, 2440), "eh": (530, 1840, 2480), "oh": (570, 840, 2410),
    "oo": (300, 870, 2240), "ee": (270, 2290, 3010), "uh": (640, 1190, 2390),
}
FORMANT_GAIN = (1.0, 0.55, 0.3)


def formant(x, vowel, scale=1.0):
    out = np.zeros_like(x)
    for f, g in zip(VOWELS[vowel], FORMANT_GAIN):
        out += peak(x, f * scale, q=5.0, gain=g)
    return out


class Voices:
    """Accumulates many voices, grouped by vowel and voice type."""

    def __init__(self, dur):
        self.dur = dur
        self.groups = {}

    def add(self, src, vowel, scale, start=0):
        """Add a stretch of voice source starting at sample `start`."""
        key = (vowel, scale)
        if key not in self.groups:
            self.groups[key] = np.zeros(secs(self.dur))
        g = self.groups[key]
        m = min(len(g) - start, len(src))
        if m > 0:
            g[start:start + m] += src[:m]

    def render(self):
        out = np.zeros(secs(self.dur))
        for (vowel, scale), src in self.groups.items():
            out += formant(src, vowel, scale)
        return out


def voice_source(f0, dur, jitter=0.02, breath=0.25):
    """Vocal cords: a sawtooth with a wobbly pitch, plus some breath noise."""
    n = secs(dur)
    wob = 1 + jitter * lowpass(rng.standard_normal(n), 6) * 8
    vib = 1 + 0.012 * np.sin(2 * np.pi * rng.uniform(4.5, 6.5) * t_axis(dur) + rng.random() * 6)
    src = saw(f0 * wob * vib, dur)
    src = lowpass(src, 4000, 1)
    return src + highpass(noise(dur), 1000) * breath


def person():
    """A random crowd member: (pitch, formant scale)."""
    kind = rng.random()
    if kind < 0.6:
        return rng.uniform(95, 150), rng.uniform(0.95, 1.05)  # men
    if kind < 0.92:
        return rng.uniform(180, 260), rng.uniform(1.12, 1.2)  # women
    return rng.uniform(260, 340), rng.uniform(1.25, 1.3)      # kids


def scale_key(s):
    return round(s * 20) / 20  # Round so voices share filters.


def murmur(dur, people=160):
    """Lots of people talking: short syllables at random, at speech pitch."""
    v = Voices(dur)
    n = secs(dur)
    for _ in range(people):
        f0, sc = person()
        sc = scale_key(sc)
        talk = np.zeros(n)
        t = rng.uniform(0, 1.0)
        # Speech-like pitch wandering.
        contour = f0 * (1 + 0.15 * lowpass(rng.standard_normal(n), 2) * 10)
        src = voice_source(np.clip(contour, 70, 400), dur, breath=0.4)
        while t < dur:
            # A "phrase": a few syllables, then a pause.
            for _ in range(rng.integers(2, 8)):
                syl = rng.uniform(0.08, 0.22)
                vowel = rng.choice(list(VOWELS))
                s, e = secs(t), min(n, secs(t + syl))
                if s >= n:
                    break
                env = np.sin(np.linspace(0, np.pi, e - s)) ** 0.8
                v.add(src[s:e] * env * rng.uniform(0.4, 1.0), vowel, sc, s)
                t += syl + rng.uniform(0.01, 0.06)
            t += rng.uniform(0.3, 1.8)
    out = v.render()
    return out


def yells(dur, people=200, intensity=1.0, pitch_up=1.3, vowels=("ah", "oh", "eh", "uh"),
          swell=None, glide=None):
    """Sustained cheering: long shouted vowels with swells.
    swell: optional envelope (array) everyone follows (for one-shot cheers).
    glide: optional pitch multiplier over time (array)."""
    v = Voices(dur)
    n = secs(dur)
    for _ in range(people):
        f0, sc = person()
        f0 *= pitch_up * rng.uniform(0.9, 1.15)
        sc = scale_key(sc)
        contour = np.full(n, f0)
        if glide is not None:
            contour = contour * glide
        contour *= 1 + 0.05 * lowpass(rng.standard_normal(n), 1.5) * 10
        src = voice_source(contour, dur, jitter=0.03, breath=0.35)
        t = rng.uniform(-0.5, 0.5) if swell is None else rng.uniform(-0.05, 0.15)
        while t < dur:
            length = rng.uniform(0.6, 2.5) if swell is None else dur
            s, e = max(0, secs(t)), min(n, secs(t + length))
            if e > s:
                k = e - s
                env = np.minimum(1, np.linspace(0, 1, k) * 6) * np.minimum(1, np.linspace(1, 0, k) * 3)
                v.add(src[s:e] * env * rng.uniform(0.5, 1.0), rng.choice(vowels), sc, s)
            t += length + (rng.uniform(0.1, 1.2) if swell is None else dur)
    out = v.render()
    if swell is not None:
        out *= swell
    return out * intensity


def claps(dur, people=180, rate=(3.0, 5.0), env=None):
    """Applause: each clapper claps at their own rate, a bit unevenly."""
    out = np.zeros(secs(dur))
    for _ in range(people):
        r = rng.uniform(*rate)
        t = rng.uniform(0, 1 / r)
        tone = rng.uniform(800, 2200)
        gain = rng.uniform(0.3, 1.0)
        while t < dur:
            k = secs(0.025)
            clap = bandpass(rng.standard_normal(k), tone * 0.6, tone * 2.5, 1)
            clap *= np.exp(-np.arange(k) / (SR * 0.004))
            s = secs(t)
            if s + k < len(out):
                g = gain if env is None else gain * env[s]
                out[s:s + k] += clap * g
            t += 1 / r * rng.uniform(0.85, 1.15)
    return out


def whistles(dur, count=6, env=None):
    out = np.zeros(secs(dur))
    for _ in range(count):
        at = rng.uniform(0, max(dur - 1.0, 0.1))
        length = rng.uniform(0.4, 1.0)
        f = rng.uniform(2000, 3200)
        kind = rng.integers(3)
        if kind == 0:   # wolf whistle up-down
            contour = np.concatenate([sweep(f * 0.7, f * 1.2, length * 0.4), sweep(f * 1.1, f * 0.6, length * 0.6)])
        elif kind == 1:  # long rising
            contour = sweep(f * 0.8, f * 1.25, length)
        else:            # flat with vibrato
            contour = np.full(secs(length), f) * (1 + 0.02 * np.sin(2 * np.pi * 7 * t_axis(length)))
        x = sine(contour, len(contour) / SR) * np.sin(np.linspace(0, np.pi, len(contour))) ** 0.5
        x += highpass(rng.standard_normal(len(x)), 3000) * 0.05
        g = rng.uniform(0.1, 0.25)
        if env is not None:
            g *= env[min(secs(at), len(env) - 1)]
        place(out, x, at, g)
    return out


def arena(x, wet=0.5):
    seed(4242)
    ir = make_ir(2.8, 0.9, damp=2800, predelay=0.03)
    y = reverb(x, ir, wet=wet, dry=1.0 - wet * 0.5)
    return highpass(lowpass(y, 6000), 80)


def room_tone(dur):
    return lowpass(pink(dur), 500) * 0.15


def crowd_bed():
    seed(10)
    dur = 14.0
    x = murmur(dur, 220) * 0.8 + yells(dur, 25, 0.25, 1.05) + room_tone(dur)
    x += claps(dur, 10, (1.5, 3.0)) * 0.3  # a few people clapping anyway
    x = arena(x, 0.55)
    return make_loop(x, 12.0, 1.5)


def crowd_hype():
    seed(11)
    dur = 14.0
    x = yells(dur, 260, 1.0, 1.35) + claps(dur, 220, (3.5, 5.5)) * 0.9
    x += whistles(dur, 9) * 6 + murmur(dur, 60) * 0.3
    x = arena(x, 0.5)
    return make_loop(x, 12.0, 1.5)


def crowd_chant():
    """Everyone in time: clap clap, clap-clap-clap, with stomps on the beat
    and a "HEY!" on the downbeat. 120 bpm, 4 bars = 8 seconds."""
    seed(12)
    bpm = 120
    beat = 60 / bpm
    bars = 4
    loop = bars * 4 * beat
    dur = loop + 3.0
    out = np.zeros(secs(dur))
    # A two-bar clap pattern (in beats).
    pattern = [0, 1, 2, 2.5, 3, 4, 5, 6, 6.5, 7]
    for b in range(0, bars, 2):
        for p in pattern:
            at = (b * 4 + p) * beat
            for _ in range(140):  # every person claps a hair early or late
                k = secs(0.03)
                tone = rng.uniform(800, 2200)
                clap = bandpass(rng.standard_normal(k), tone * 0.6, tone * 2.5, 1) * np.exp(-np.arange(k) / (SR * 0.005))
                place(out, clap, at + rng.normal(0, 0.012), rng.uniform(0.3, 1.0))
    # Stomps on every beat: low thuds from the bleachers.
    for i in range(bars * 4):
        at = i * beat
        k = 0.25
        thud = sine(sweep(90, 45, k), k) * exp_env(k, 0.06) + lowpass(noise(k), 300) * exp_env(k, 0.04)
        place(out, thud, at, 14.0)
    # "HEY!" shouts on the first beat of each bar.
    for b in range(bars):
        at = b * 4 * beat
        length = 0.35
        env = np.zeros(secs(dur))
        s = secs(at)
        k = secs(length)
        env[s:s + k] = np.minimum(1, np.linspace(0, 8, k)) * np.linspace(1, 0, k) ** 1.5
        out += yells(dur, 90, 1.0, 1.4, vowels=("eh", "ah"), swell=env) * 1.2
    out += yells(dur, 100, 0.35, 1.3) + murmur(dur, 60) * 0.3
    out = arena(out, 0.45)
    return wrap_tail(out, loop)


def one_shot_env(dur, attack, hold, release):
    return smooth_env([(0, 0), (attack, 1), (attack + hold, 0.85), (attack + hold + release, 0), (dur, 0)], dur)


def cheer(v, big=False):
    seed(20 + v + big * 10)
    dur = 6.0 if big else 4.5
    env = one_shot_env(dur, 0.25 if big else 0.35, 1.6 if big else 0.9, 3.0 if big else 2.4)
    glide = smooth_env([(0, 0.85), (0.4, 1.1), (1.5, 1.05), (dur, 0.9)], dur)
    x = yells(dur, 320 if big else 220, 1.0, 1.4 if big else 1.3, swell=env, glide=glide)
    x += claps(dur, 260 if big else 160, (4.0, 6.5), env=smooth_env([(0, 0), (0.4, 1), (dur * 0.8, 0.4), (dur, 0)], dur)) * 1.2
    x += whistles(dur, 12 if big else 5, env=env) * 6
    return arena(x, 0.5)


def ooh(v):
    """Sympathy "ooooh": everyone on 'oo', pitch falling, then swelling up."""
    seed(40 + v)
    dur = 3.0
    env = one_shot_env(dur, 0.15, 0.9, 1.5)
    glide = smooth_env([(0, 1.25), (0.5, 1.0), (1.2, 0.93), (dur, 0.9)], dur)
    x = yells(dur, 260, 1.0, 1.2, vowels=("oo", "oh"), swell=env, glide=glide)
    return arena(x, 0.5)


def gasp():
    seed(50)
    dur = 2.0
    n = secs(dur)
    env = one_shot_env(dur, 0.06, 0.25, 0.6)
    breath = bandpass(noise(dur), 800, 5000) * env * 0.6
    x = yells(dur, 140, 0.5, 1.3, vowels=("uh", "ah"), swell=env * one_shot_env(dur, 0.08, 0.1, 0.3))
    return arena(breath + x, 0.5)


def main():
    write_ogg("crowd/crowd_bed.ogg", crowd_bed(), -8)
    write_ogg("crowd/crowd_hype.ogg", crowd_hype(), -3)
    write_ogg("crowd/crowd_chant.ogg", crowd_chant(), -3)
    write_ogg("crowd/cheer_1.ogg", cheer(0), -3)
    write_ogg("crowd/cheer_2.ogg", cheer(1), -3)
    write_ogg("crowd/pop.ogg", cheer(0, big=True), -1)
    write_ogg("crowd/ooh_1.ogg", ooh(0), -3)
    write_ogg("crowd/ooh_2.ogg", ooh(1), -3)
    write_ogg("crowd/gasp.ogg", gasp(), -5)
    print("crowd done")


if __name__ == "__main__":
    main()
