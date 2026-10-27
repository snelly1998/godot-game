"""Small DSP toolkit for making the game's sounds from scratch.

Everything is plain numpy/scipy: oscillators, envelopes, filters, a
distortion, a reverb, and a few helpers for writing files. The generator
scripts next to this one (sfx.py, crowd.py, music.py, voice.py) use it.

Run any generator from the project folder, e.g.  python3 tools/audio/sfx.py
"""

import os
import subprocess
import tempfile

import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "audio")

rng = np.random.default_rng(7)


def seed(n):
    """Re-seed so each sound comes out the same every time it's generated."""
    global rng
    rng = np.random.default_rng(n)


def secs(n):
    return int(round(n * SR))


def t_axis(dur):
    return np.arange(secs(dur)) / SR


# ---------------------------------------------------------------- sources

def noise(dur):
    return rng.standard_normal(secs(dur))


def pink(dur):
    """Pink-ish noise (more low end than white): softer, like a room."""
    n = secs(dur)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    f[0] = 1.0
    spec /= np.sqrt(f)
    out = np.fft.irfft(spec, n)
    return out / (np.abs(out).max() + 1e-9)


def phase(freq, dur):
    """Running phase (in cycles) for a frequency that can change over time."""
    f = np.broadcast_to(np.asarray(freq, dtype=float), (secs(dur),))
    return np.cumsum(f) / SR


def sine(freq, dur, ph=0.0):
    return np.sin(2 * np.pi * (phase(freq, dur) + ph))


def saw(freq, dur, ph=None):
    p = phase(freq, dur) + (rng.random() if ph is None else ph)
    return 2.0 * (p % 1.0) - 1.0


def square(freq, dur, duty=0.5):
    p = phase(freq, dur) + rng.random()
    return np.where((p % 1.0) < duty, 1.0, -1.0)


def tri(freq, dur):
    p = phase(freq, dur) + rng.random()
    return 2.0 * np.abs(2.0 * (p % 1.0) - 1.0) - 1.0


def sweep(f0, f1, dur, curve=1.0):
    """A frequency contour gliding from f0 to f1 (curve > 1 = fast then slow)."""
    x = np.linspace(0, 1, secs(dur)) ** (1.0 / curve)
    return f0 * (f1 / f0) ** x


# ------------------------------------------------------------- envelopes

def exp_env(dur, decay, attack=0.002):
    """Quick attack, then an exponential decay (decay = seconds to drop ~63%)."""
    t = t_axis(dur)
    env = np.exp(-t / max(decay, 1e-4))
    a = secs(attack)
    if a > 0:
        env[:a] *= np.linspace(0, 1, a)
    return env


def adsr(dur, a=0.01, d=0.1, s=0.7, r=0.1):
    n = secs(dur)
    env = np.full(n, s, dtype=float)
    na, nd, nr = secs(a), secs(d), secs(r)
    na = min(na, n)
    env[:na] = np.linspace(0, 1, na, endpoint=False)
    nd = min(nd, n - na)
    env[na:na + nd] = np.linspace(1, s, nd, endpoint=False)
    nr = min(nr, n)
    if nr > 0:
        env[n - nr:] *= np.linspace(1, 0, nr)
    return env


def fade(x, fin=0.0, fout=0.01):
    x = x.copy()
    a, b = secs(fin), secs(fout)
    if a:
        x[:a] *= np.linspace(0, 1, a)
    if b:
        x[-b:] *= np.linspace(1, 0, b)
    return x


def smooth_env(points, dur):
    """Envelope through (time, level) points, linearly interpolated."""
    t = t_axis(dur)
    pts = np.array(points, dtype=float)
    return np.interp(t, pts[:, 0], pts[:, 1])


# --------------------------------------------------------------- filters

def _sos(kind, freq, order=2):
    nyq = SR / 2
    if np.ndim(freq):
        wn = [min(max(f / nyq, 1e-4), 0.999) for f in freq]
    else:
        wn = min(max(freq / nyq, 1e-4), 0.999)
    return signal.butter(order, wn, btype=kind, output="sos")


def lowpass(x, f, order=2):
    return signal.sosfilt(_sos("lowpass", f, order), x)


def highpass(x, f, order=2):
    return signal.sosfilt(_sos("highpass", f, order), x)


def bandpass(x, lo, hi, order=2):
    return signal.sosfilt(_sos("bandpass", [lo, hi], order), x)


def peak(x, f, q=4.0, gain=1.0):
    """A resonant peak (formant) at f: returns only the resonant part times gain."""
    b, a = signal.iirpeak(min(f, SR / 2 - 100) / (SR / 2), q)
    return signal.lfilter(b, a, x) * gain


def eq_peak(x, f, gain_db, q=1.0):
    """Standard peaking EQ (boost or cut around f)."""
    A = 10 ** (gain_db / 40)
    w = 2 * np.pi * f / SR
    alpha = np.sin(w) / (2 * q)
    b = [1 + alpha * A, -2 * np.cos(w), 1 - alpha * A]
    a = [1 + alpha / A, -2 * np.cos(w), 1 - alpha / A]
    return signal.lfilter(np.array(b) / a[0], np.array(a) / a[0], x)


def svf_sweep(x, cutoff, q=1.0, mode="bp"):
    """State-variable filter with a cutoff that moves over time (array).
    Slow (pure python), so only for short sounds."""
    cutoff = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    low = band = 0.0
    out = np.empty_like(x)
    damp = 1.0 / q
    for i in range(len(x)):
        f = 2 * np.sin(np.pi * min(cutoff[i], SR / 6) / SR)
        high = x[i] - low - damp * band
        band += f * high
        low += f * band
        out[i] = band if mode == "bp" else (low if mode == "lp" else high)
    return out


def lowpass_sweep(x, cutoffs, block=256):
    """A cheaper moving lowpass: filter in blocks, carrying filter state."""
    out = np.zeros_like(x)
    zi = None
    cutoffs = np.broadcast_to(np.asarray(cutoffs, dtype=float), x.shape)
    for s in range(0, len(x), block):
        sos = _sos("lowpass", float(cutoffs[s]), 2)
        if zi is None:
            zi = np.zeros((sos.shape[0], 2))
        out[s:s + block], zi = signal.sosfilt(sos, x[s:s + block], zi=zi)
    return out


def karplus(f, dur, damping=0.996, tone=3500):
    """Karplus-Strong plucked string: a burst of noise fed round a short,
    slightly lossy delay line (done as one IIR filter, so it's fast)."""
    period = max(2, int(SR / f))
    exc = np.zeros(secs(dur))
    exc[:period] = lowpass(noise(period / SR + 0.002), tone)[:period]
    a = np.zeros(period + 2)
    a[0] = 1.0
    a[period] = -0.5 * damping
    a[period + 1] = -0.5 * damping
    return signal.lfilter([1.0], a, exc)


# --------------------------------------------------------------- effects

def drive(x, amount=3.0):
    return np.tanh(x * amount) / np.tanh(amount)


def bitcrush(x, bits=8):
    q = 2 ** (bits - 1)
    return np.round(x * q) / q


def make_ir(dur=2.0, decay=0.6, damp=4000.0, predelay=0.012, early=True, stereo=False):
    """Synthetic room impulse response: decaying filtered noise plus a few
    early reflections. Long + damped = a big arena."""
    def one():
        n = noise(dur) * exp_env(dur, decay, attack=0.0)
        n = lowpass(n, damp)
        n = highpass(n, 120)
        ir = np.zeros(secs(dur + predelay))
        ir[secs(predelay):secs(predelay) + len(n)] = n
        if early:
            for d, g in [(0.017, 0.5), (0.029, 0.35), (0.041, 0.3), (0.063, 0.22), (0.089, 0.16)]:
                k = secs(d + predelay * 0.5)
                ir[k] += g * rng.choice([-1, 1]) * 6
        return ir / np.sqrt(np.sum(ir ** 2))
    if stereo:
        return one(), one()
    return one()


def reverb(x, ir, wet=0.3, dry=1.0):
    y = signal.fftconvolve(x, ir)[: len(x) + len(ir)]
    out = np.zeros(len(y))
    out[: len(x)] += x * dry
    out += y * wet
    return out


def delay(x, time, feedback=0.3, mix=0.3, taps=4, lp=3000):
    out = np.concatenate([x, np.zeros(secs(time * taps))])
    d = secs(time)
    echo = x.copy()
    for k in range(1, taps + 1):
        echo = lowpass(echo, lp) * (feedback if k > 1 else 1.0)
        out[k * d:k * d + len(echo)] += echo * mix
    return out


def compress(x, threshold=0.3, ratio=4.0, attack=0.003, release=0.08):
    """Simple feed-forward compressor (peak envelope follower)."""
    env = np.abs(x)
    a = np.exp(-1 / (SR * attack))
    r = np.exp(-1 / (SR * release))
    # Follow the envelope in blocks so it's fast enough in numpy.
    out_env = signal.lfilter([1 - r], [1, -r], env)
    out_env = np.maximum(out_env, signal.lfilter([1 - a], [1, -a], env))
    gain = np.ones_like(x)
    over = out_env > threshold
    gain[over] = (threshold + (out_env[over] - threshold) / ratio) / out_env[over]
    return x * gain


def normalize(x, peak_db=-1.0):
    p = np.abs(x).max()
    if p == 0:
        return x
    return x / p * 10 ** (peak_db / 20)


def limit(x, ceiling=0.95):
    """Soft limiter: gentle saturation above the ceiling."""
    return np.tanh(x / ceiling) * ceiling


def mix(*parts, length=None):
    """Sum arrays of different lengths (pads the short ones)."""
    n = length or max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        m = min(n, len(p))
        out[:m] += p[:m]
    return out


def place(buf, x, at, gain=1.0):
    """Add x into buf starting at `at` seconds (grows nothing, clips at the end)."""
    s = secs(at)
    if s < 0:
        x, s = x[-s:], 0
    if s >= len(buf):
        return
    m = min(len(buf) - s, len(x))
    buf[s:s + m] += x[:m] * gain


def make_loop(x, loop_dur, xfade=1.0):
    """Turn a slightly-too-long recording into a seamless loop: the part
    after loop_dur is crossfaded back into the start."""
    n = secs(loop_dur)
    tail = x[n:]
    out = x[:n].copy()
    k = min(len(tail), secs(xfade), n)
    ramp = np.linspace(0, 1, k)
    out[:k] = out[:k] * ramp + tail[:k] * (1 - ramp)
    return out


def wrap_tail(x, loop_dur):
    """For music: anything ringing past the loop point is added back onto
    the start, so reverb tails carry across the loop."""
    n = secs(loop_dur)
    out = x[:n].copy()
    tail = x[n:]
    while len(tail):
        m = min(n, len(tail))
        out[:m] += tail[:m]
        tail = tail[m:]
    return out


# ------------------------------------------------------------------ files

def trim(x, floor_db=-60.0, tail=0.05):
    """Cut the silent end off a sound (with a short fade)."""
    level = np.abs(x) if np.ndim(x) == 1 else np.abs(x).max(axis=0)
    loud = np.nonzero(level > np.abs(x).max() * 10 ** (floor_db / 20))[0]
    end = min(level.shape[-1], (loud[-1] if len(loud) else 0) + secs(tail))
    x = x[..., :end]
    return fade(x, 0, tail) if np.ndim(x) == 1 else x


def write_wav(path, x, peak_db=-1.0):
    full = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    x = normalize(np.asarray(x, dtype=float), peak_db) if peak_db is not None else x
    x = trim(x)
    sf.write(full, x.T if np.ndim(x) == 2 else x, SR, subtype="PCM_16")
    return full


def write_ogg(path, x, peak_db=-1.0, quality=5):
    full = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    x = np.asarray(x, dtype=float)
    if peak_db is not None:
        x = normalize(x, peak_db)
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as f:
        tmp = f.name
    sf.write(tmp, x.T if np.ndim(x) == 2 else x, SR, subtype="PCM_16")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis",
                    "-q:a", str(quality), full], check=True)
    os.remove(tmp)
    return full


def stereo(x, pan=0.0, width=0.0):
    """Mono -> stereo with constant-power pan (-1 left .. 1 right)."""
    a = (pan + 1) * np.pi / 4
    return np.vstack([x * np.cos(a), x * np.sin(a)])
