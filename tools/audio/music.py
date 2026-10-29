"""Entrance themes (and the menu theme), written as code. Writes
audio/music/*.ogg, each a seamless loop.

A tiny sequencer: each song is a list of tracks, each track a list of
notes (bar, beat, length in beats, pitch). Instruments are synthesized:
distorted power-chord guitar, bass, drums, brass, trumpet, nylon guitar,
808 and organ. Everything is original.

  theme_hank.ogg     Hurricane Hank: 80s arena rock, big and dumb (in the best way)
  theme_duke.ogg     Dazzlin' Duke: a regal glam fanfare with a strut
  theme_rayo.ogg     El Rayo: fast Latin rock, trumpets and nylon guitar
  theme_boulder.ogg  The Boulder: heavy hip-hop rock, 808s and a nasty riff
  theme_colossus.ogg The Colossus: slow, crushing doom riff with timpani
  theme_clover.ogg   Wee Clover: a fast Irish jig on whistle and fiddle-ish lead
  theme_silas.ogg    Silas the Serpent: slow, creeping minor-key menace and a rattle
  theme_clint.ogg    Ice Cold Clint: glass-smash intro into a mean hard-rock riff
  theme_digger.ogg   The Gravedigger: funeral organ, tolling bells, a slow dirge
  theme_rex.ogg      Dandy Rex Royal: a grand, pompous orchestral fanfare
  theme_jacques.ogg  Jacques the Giant: a slow, stomping march with tuba-ish bass
  theme_mangler.ogg  The Mangler: unhinged, clanking industrial grind
  theme_santos.ogg   Switchblade Santos: a cool, swaggering minor groove with a whistle lead
  theme_hustle.ogg   Big Jon Hustle: brassy, bright fanfare-rock
  theme_ronan.ogg    Ronan the Ruler: heavy, brooding riff with war drums
  theme_hayden.ogg   Heartthrob Hayden: a sexy, swinging guitar strut
  theme_mcmann.ogg   Mr. McMann: a rich, self-important stomp with organ and brass
  theme_shay.ogg     Shay McMann: punchy hip-hop beat with synth stabs
  theme_brent.ogg    Brent Hartley: crisp, heroic 80s rock
  theme_johnny.ogg   Jukebox Johnny: a hip-shaking 50s rockabilly shuffle
  theme_spike.ogg    Second City Spike: fast, snarling punk-metal with a chugging riff
  theme_bjorn.ogg    Bjorn the Beast: a slow, pounding industrial stomp in drop D
  theme_creeper.ogg  The Creeper: a creeping swamp-blues stomp, organ and toms
  theme_sarge.ogg    Sgt. Smash: a marching snare and brass call to arms
  theme_vance.ogg    Vance the Viper: a dark, slinky minor-key groove
  theme_wildfire.ogg The Wildfire Warrior: frantic, full-speed guitar rock
  theme_hunter.ogg   Hunter Kingsley: a heavy, swaggering hard-rock riff
  theme_glitter.ogg  Glitterdust: a slow, glamorous, theatrical waltz on organ and strings
  theme_inferno.ogg  Inferno: slow, burning doom with an organ drone and a crash of flame on every bar
  theme_bastion.ogg  Bastion the Animal: a strutting hard-rock groove with brass stabs
  theme_kirk.ogg     Kirk Angler: a proud Olympic fanfare on trumpets over rock drums
  theme_jace.ogg     Jace Harding: moody alt-rock, a clean arpeggio into a heavy chorus
  theme_mack.ogg     Mack Harding: a punchy, cocky rock riff with synth stabs
  theme_goldbrick.ogg Goldbrick: pounding industrial metal with anvil hits
  theme_stingray.ogg Stingray: dark, brooding grunge with tolling bells
  theme_shin.ogg     Shin Nakamachi: sweeping strings and rock with a violin-style lead
  theme_rusty.ogg    Rusty Rhoades: a bluesy, swaggering Texas shuffle
  theme_ricky.ogg    Ricky Riverboat: a fiery, heroic theme with toms and brass
  theme_billion.ogg  The Billion Dollar Man: a smug, rich man's strut with a cash-register clink
  theme_flawless.ogg Mr. Flawless: an elegant, arrogant string line over a proud rock beat
  theme_yokohama.ogg Yokohama: a huge, slow ceremonial march with gongs
  theme_sheik.ogg    The Steel Sheik: a menacing Phrygian march with a reedy lead
  theme_marty.ogg    Marty Jett: bright, cocky 80s hair metal
  theme_anvil.ogg    The Anvil: a thick, stomping mid-tempo riff
  theme_owen.ogg     Owen Hartley: quick, show-off rock with brass
  theme_bulldog.ogg  Bulldog Davies: a proud, marching anthem
  theme_kojo.ogg     Kojo Kingstown: a sunny, bouncing island-pop groove
  theme_bigeli.ogg   Big Eli: a big, brassy gospel-funk strut
  theme_xander.ogg   Xander Woodley: chiptune-flavored funk
  theme_team_*.ogg   The tag teams' and theme_stable_*.ogg the stables' (scripts/tag_teams.gd)
  theme_menu.ogg     Main menu: upbeat driving rock
"""

import numpy as np

from dsp import *  # noqa: F401,F403

NOTE = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
        "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def hz(name):
    """'E2' -> 82.4 Hz.  Also accepts a MIDI number."""
    if isinstance(name, (int, float)):
        return 440 * 2 ** ((name - 69) / 12)
    pitch, octave = name[:-1], int(name[-1])
    return 440 * 2 ** ((NOTE[pitch] + 12 * (octave + 1) - 69) / 12)


def midi(name):
    pitch, octave = name[:-1], int(name[-1])
    return NOTE[pitch] + 12 * (octave + 1)


# ---------------------------------------------------------------- drums

def kick(punch=1.0):
    d = 0.45
    x = sine(sweep(160 * punch, 42, d, 4.0), d) * exp_env(d, 0.16)
    click = mix(highpass(noise(0.006), 2000) * 0.4, length=secs(d))
    return drive(x * 1.4 + click, 1.8)


def snare(tone=190, bright=1.0, decay=0.13):
    d = 0.4
    body = sine(sweep(tone * 1.3, tone, d, 3.0), d) * exp_env(d, 0.05)
    wires = bandpass(noise(d), 1200, 9000 * bright) * exp_env(d, decay)
    return drive(body * 0.7 + wires * 0.9, 1.5)


def clap():
    d = 0.35
    x = np.zeros(secs(d))
    for i, g in enumerate([0.6, 0.8, 1.0]):
        place(x, bandpass(noise(0.03), 900, 4000) * exp_env(0.03, 0.006), i * 0.011, g)
    place(x, bandpass(noise(0.3), 900, 4000) * exp_env(0.3, 0.07), 0.022, 0.9)
    return x


def hat(open_=False):
    d = 0.35 if open_ else 0.06
    x = highpass(noise(d), 7000) * exp_env(d, 0.12 if open_ else 0.015)
    x += highpass(square(sweep(8200, 8000, d), d) * square(5300, d), 6000) * exp_env(d, 0.05) * 0.2
    return x


def crash(d=2.5):
    x = highpass(noise(d), 4000) * exp_env(d, 0.8, 0.001)
    x += bandpass(noise(d), 2500, 6000) * exp_env(d, 0.3) * 0.5
    return x


def tom(f):
    d = 0.6
    return drive(sine(sweep(f * 1.5, f, d, 3), d) * exp_env(d, 0.18) +
                 bandpass(noise(d), 400, 3000) * exp_env(d, 0.03) * 0.3, 1.5)


def conga(f, slap_=False):
    d = 0.3
    x = sine(sweep(f * 1.15, f, d, 4), d) * exp_env(d, 0.09)
    if slap_:
        x += bandpass(noise(d), 1500, 6000) * exp_env(d, 0.015) * 0.8
    return x


def clave():
    d = 0.15
    return sine(2500, d) * exp_env(d, 0.025) + sine(5000, d) * exp_env(d, 0.01) * 0.2


def timbale(f=680):
    d = 0.4
    return metal([f, f * 1.48, f * 2.31], d, [0.12, 0.08, 0.05]) * 0.7 + bandpass(noise(d), 2000, 8000) * exp_env(d, 0.02) * 0.4


def shaker():
    d = 0.08
    return highpass(noise(d), 5000) * smooth_env([(0, 0), (0.02, 1), (0.08, 0)], d) * 0.5


def metal(freqs, dur, decays, gains=None):
    out = np.zeros(secs(dur))
    gains = gains or [1.0] * len(freqs)
    for f, dd, g in zip(freqs, decays, gains):
        out += sine(f, dur, rng.random()) * exp_env(dur, dd, 0.0005) * g
    return out


def timpani(f):
    d = 2.0
    x = sum(sine(f * r, d, rng.random()) * exp_env(d, dd) * g
            for r, dd, g in [(1, 0.8, 1), (1.5, 0.5, 0.4), (1.98, 0.4, 0.3), (2.44, 0.3, 0.2)])
    x += lowpass(noise(d), 400) * exp_env(d, 0.05) * 0.6
    return x


def sub808(f, length):
    d = length + 0.3
    x = sine(sweep(f * 2.2, f, d, 8), d) * exp_env(d, length * 0.9 + 0.1)
    return drive(x * 1.5, 2.0)


# ------------------------------------------------------------ instruments

def guitar(freqs, length, mute=False, gain_drive=8.0, bright=1.0):
    """Distorted electric guitar. freqs: the notes of the chord (a power
    chord is root, fifth and octave). mute = palm-muted chug."""
    d = length + (0.05 if mute else 0.4)
    x = np.zeros(secs(d))
    for i, f in enumerate(freqs):
        for det in (-0.006, 0.006):
            x += saw(f * (1 + det), d) * (1 if i == 0 else 0.8)
        if i == 0:
            x += square(f * 0.5 * (1 + 0.003), d) * 0.15
    env = exp_env(d, 0.08 if mute else length * 1.5 + 0.3, 0.003)
    if not mute:
        env = env * np.minimum(1, np.maximum(0, (d - t_axis(d)) / 0.08))
    x = x * env
    x = highpass(x, 90)
    x = drive(x * gain_drive, 1.0)
    # Speaker cabinet: rolls off the fizz and adds the classic mid bump.
    x = lowpass(x, (2200 if mute else 4200) * bright, 4)
    x = eq_peak(x, 1600, 4, 1.2)
    x = eq_peak(x, 400, -3, 1.0)
    return x


def power(root, fifth=True, octave=True):
    m = midi(root) if isinstance(root, str) else root
    notes = [m]
    if fifth:
        notes.append(m + 7)
    if octave:
        notes.append(m + 12)
    return [hz(n) for n in notes]


def bass(f, length, tone=1.0, pick=True):
    d = length + 0.08
    x = saw(f, d) * 0.6 + square(f * 0.5, d, 0.5) * 0.25 + sine(f, d) * 0.6
    x = lowpass_sweep(x, np.maximum(250, 2500 * tone * exp_env(d, 0.08)), 128)
    env = adsr(d, 0.004, 0.1, 0.75, 0.06)
    x = x * env
    if pick:
        x += bandpass(noise(d), 800, 3000) * exp_env(d, 0.008) * 0.2
    return drive(x * 1.6, 1.2)


def lead(f, length, vib=0.006, kind="saw", drive_=4.0):
    """Lead guitar / synth lead with vibrato that comes in after a moment."""
    d = length + 0.15
    t = t_axis(d)
    depth = vib * np.minimum(1, t / 0.25)
    contour = f * (1 + depth * np.sin(2 * np.pi * 5.5 * t))
    if kind == "saw":
        x = saw(contour, d) + saw(contour * 1.004, d) * 0.6
    else:
        x = square(contour, d, 0.35)
    x *= adsr(d, 0.01, 0.15, 0.85, 0.12)
    x = drive(highpass(x, 150) * drive_, 1.0)
    x = lowpass(x, 4500, 4)
    return eq_peak(x, 1800, 4, 1.0)


def brass(freqs, length, bright=1.0):
    """A brass section stab or swell: saws with a filter that opens up."""
    d = length + 0.2
    x = np.zeros(secs(d))
    for f in freqs:
        for det in (-0.004, 0.0, 0.005):
            x += saw(f * (1 + det), d)
    t = t_axis(d)
    cutoff = 400 + 3500 * bright * np.minimum(1, t / 0.06) * (0.7 + 0.3 * np.exp(-t / 0.3))
    x = lowpass_sweep(x, cutoff, 128)
    x *= adsr(d, 0.025, 0.1, 0.8, 0.15)
    return eq_peak(x, 1200, 3, 1.0) / len(freqs)


def trumpet(f, length, vib=0.012):
    d = length + 0.15
    t = t_axis(d)
    contour = f * (1 + vib * np.minimum(1, t / 0.18) * np.sin(2 * np.pi * 6.0 * t))
    contour *= 1 - 0.03 * np.exp(-t / 0.03)  # lip into the note
    x = saw(contour, d)
    cutoff = 800 + 3500 * np.minimum(1, t / 0.04)
    x = lowpass_sweep(x, cutoff, 128)
    x = peak(x, 1300, 2.0, 1.0) + x * 0.5
    x *= adsr(d, 0.02, 0.08, 0.85, 0.1)
    return x


def nylon(f, length):
    """Plucked nylon-string guitar (Karplus-Strong)."""
    d = length + 0.6
    out = karplus(f, d, 0.996, 3500)
    return out * np.minimum(1, np.maximum(0, (d - t_axis(d)) / 0.1))


def organ(freqs, length):
    d = length + 0.1
    x = np.zeros(secs(d))
    for f in freqs:
        for r, g in [(0.5, 0.6), (1, 1.0), (2, 0.6), (3, 0.3), (4, 0.25)]:
            x += sine(f * r, d, rng.random()) * g
    x *= 1 + 0.15 * np.sin(2 * np.pi * 6.5 * t_axis(d))  # rotary speaker wobble
    return drive(x * adsr(d, 0.01, 0.05, 1.0, 0.08) * 0.3, 1.5) / len(freqs)


def strings(freqs, length):
    d = length + 0.5
    x = np.zeros(secs(d))
    for f in freqs:
        for det in (-0.007, -0.002, 0.003, 0.008):
            x += saw(f * (1 + det) * (1 + 0.004 * np.sin(2 * np.pi * 5 * t_axis(d) + rng.random() * 6)), d)
    x = lowpass(x, 3000, 2)
    return x * adsr(d, 0.25, 0.2, 0.9, 0.45) / (len(freqs) * 3)


def synth_hit(freqs, length=1.5):
    """An orchestra hit: brass + strings + timpani all at once."""
    return mix(brass(freqs, 0.3, 1.2) * 1.2, strings(freqs, 0.4) * 0.6, timpani(freqs[0] / 2) * 0.6,
               crash(length) * 0.25)


# --------------------------------------------------------------- the song

class Song:
    """Collects tracks. Each track is (mono buffer, pan, reverb send)."""

    def __init__(self, bpm, bars, beats_per_bar=4, swing=0.0):
        self.bpm = bpm
        self.beat = 60.0 / bpm
        self.bars = bars
        self.bpb = beats_per_bar
        self.swing = swing
        self.loop = bars * beats_per_bar * self.beat
        self.tracks = {}

    def at(self, bar, beat):
        # Swing pushes every off-beat 8th note later.
        frac = beat % 1.0
        if self.swing and abs(frac - 0.5) < 1e-6:
            beat += self.swing * 0.5
        return (bar * self.bpb + beat) * self.beat

    def track(self, name, pan=0.0, send=0.15, gain=1.0):
        if name not in self.tracks:
            self.tracks[name] = [np.zeros(secs(self.loop + 4.0)), pan, send, gain]
        return self.tracks[name][0]

    def put(self, name, sound, bar, beat, gain=1.0, pan=0.0, send=0.15, humanize=0.004):
        buf = self.track(name, pan, send)
        t = self.at(bar, beat) + rng.normal(0, humanize)
        place(buf, sound, max(0.0, t), gain)

    def beats(self, b):
        return b * self.beat

    def render(self, room=0.5, master_drive=1.3):
        seed(999)
        irl, irr = make_ir(2.2, 0.55 * room + 0.2, damp=5000, predelay=0.015, stereo=True)
        n = secs(self.loop + 4.0)
        dry = np.zeros((2, n))
        send = np.zeros(n)
        for buf, pan, s, g in self.tracks.values():
            dry += stereo(buf * g, pan)
            send += buf * g * s
        wl = signal_conv(send, irl)[:n]
        wr = signal_conv(send, irr)[:n]
        out = dry + np.vstack([wl, wr])
        out = np.vstack([wrap_tail(out[0], self.loop), wrap_tail(out[1], self.loop)])
        # Master: glue compression and a soft limiter.
        peakv = np.abs(out).max()
        out = out / peakv
        out = np.vstack([compress(out[0], 0.5, 3.0, 0.005, 0.15), compress(out[1], 0.5, 3.0, 0.005, 0.15)])
        out = limit(out / np.abs(out).max() * master_drive, 0.9)
        return out


def signal_conv(x, ir):
    from scipy import signal as _s
    return _s.fftconvolve(x, ir)


def drum_beat(song, bars, kick_beats, snare_beats, hats=0.5, hat_gain=0.25, start=0, crash_on=(0,),
              snare_sound=None, kick_sound=None, open_hat_beats=()):
    k = kick_sound if kick_sound is not None else kick()
    s = snare_sound if snare_sound is not None else snare()
    for bar in range(start, start + bars):
        for b in kick_beats:
            song.put("kick", k, bar, b, 1.0, send=0.03)
        for b in snare_beats:
            song.put("snare", s, bar, b, 0.8, send=0.25)
        if hats:
            for i in range(int(song.bpb / hats)):
                b = i * hats
                if b in open_hat_beats:
                    song.put("hat", hat(True), bar, b, hat_gain * 1.2, pan=0.3, send=0.1)
                else:
                    song.put("hat", hat(), bar, b, hat_gain * (1.0 if i % 2 == 0 else 0.6), pan=0.3, send=0.05)
        if (bar - start) in crash_on:
            song.put("cym", crash(), bar, 0, 0.5, pan=-0.3, send=0.2)


def fill(song, bar, toms=(220, 165, 120, 90)):
    for i, f in enumerate(toms):
        song.put("tom", tom(f), bar, 2 + i * 0.5, 0.8, pan=0.4 - i * 0.25, send=0.25)


# ------------------------------------------------------------------ songs

def theme_hank():
    """Arena rock in E. Intro hit, chugging verse riff, then the anthem hook."""
    seed(1)
    s = Song(136, 16)
    chords = ["E2", "E2", "G2", "A2", "E2", "E2", "D2", "A2"]
    # Bars 0-1: big ringing E chord + drum build.
    s.put("gtrL", guitar(power("E2"), s.beats(4)), 0, 0, 0.9, pan=-0.6, send=0.2)
    s.put("gtrR", guitar(power("E2"), s.beats(4)), 0, 0, 0.9, pan=0.6, send=0.2)
    s.put("cym", crash(3.0), 0, 0, 0.6, pan=-0.3)
    s.put("kick", kick(), 0, 0, 1.0)
    s.put("bass", bass(hz("E1"), s.beats(4)), 0, 0, 0.9)
    for i in range(8):
        s.put("snare", snare(), 1, i * 0.5, 0.35 + i * 0.07, send=0.3)
    # Bars 2-15: the riff.
    riff = [(0, 0.5, 0), (0.5, 0.5, 0), (1, 0.5, 0), (1.5, 0.5, 12), (2, 0.5, 0), (2.5, 0.5, 0), (3, 0.5, 10), (3.5, 0.5, 12)]
    for bar in range(2, 16):
        root = chords[(bar - 2) % 8]
        m = midi(root)
        for b, ln, off in riff:
            if off == 0:
                g = guitar(power(m, True, False), s.beats(ln), mute=True)
            else:
                g = guitar(power(m + off - 12 if off else m), s.beats(ln) * 0.9)
            s.put("gtrL", g, bar, b, 0.75, pan=-0.6, send=0.1)
            s.put("gtrR", g, bar, b + 0.01, 0.75, pan=0.6, send=0.1)
            s.put("bass", bass(hz(m - 12), s.beats(ln) * 0.9), bar, b, 0.75)
    drum_beat(s, 14, [0, 1.5, 2], [1, 3], hats=0.5, start=2, crash_on=(0, 8))
    fill(s, 9)
    fill(s, 15)
    # Bars 10-15: the hook on lead guitar, an octave up.
    hook = [  # (bar offset, beat, length, note)
        (0, 0, 1.5, "B4"), (0, 1.5, 0.5, "A4"), (0, 2, 2, "G4"),
        (1, 0, 1, "E4"), (1, 1, 1, "G4"), (1, 2, 2, "A4"),
        (2, 0, 1.5, "B4"), (2, 1.5, 0.5, "D5"), (2, 2, 1, "E5"), (2, 3, 1, "D5"),
        (3, 0, 3, "B4"), (3, 3, 1, "A4"),
        (4, 0, 1.5, "B4"), (4, 1.5, 0.5, "A4"), (4, 2, 2, "G4"),
        (5, 0, 2, "E5"), (5, 2, 2, "F#5"),
    ]
    for bo, b, ln, note in hook:
        s.put("lead", lead(hz(note), s.beats(ln)), 10 + bo, b, 0.5, pan=0.15, send=0.3)
    return s.render(0.6)


def theme_duke():
    """A regal glam fanfare in Bb with a swinging strut underneath."""
    seed(2)
    s = Song(104, 16, swing=0.3)
    # Bars 0-3: the fanfare over timpani rolls and strings.
    fan = [(0, 0, 1.5, ["Bb3", "D4", "F4"]), (0, 1.5, 0.5, ["Bb3", "D4", "F4"]), (0, 2, 2, ["C4", "F4", "A4"]),
           (1, 0, 1.5, ["D4", "F4", "Bb4"]), (1, 1.5, 0.5, ["C4", "F4", "A4"]), (1, 2, 2, ["Bb3", "D4", "G4"]),
           (2, 0, 1, ["Eb4", "G4", "Bb4"]), (2, 1, 1, ["F4", "A4", "C5"]), (2, 2, 2, ["G4", "Bb4", "D5"]),
           (3, 0, 4, ["F4", "A4", "C5"])]
    for bar, b, ln, notes in fan:
        s.put("brass", brass([hz(n) for n in notes], s.beats(ln), 1.1), bar, b, 0.9, pan=-0.15, send=0.35)
    s.put("strings", strings([hz(n) for n in ["Bb2", "F3", "Bb3", "D4"]], s.beats(8)), 0, 0, 0.8, pan=0.3, send=0.4)
    s.put("strings", strings([hz(n) for n in ["Eb3", "G3", "Bb3", "F4"]], s.beats(4)), 2, 0, 0.8, pan=0.3, send=0.4)
    s.put("strings", strings([hz(n) for n in ["F3", "A3", "C4", "F4"]], s.beats(4)), 3, 0, 0.8, pan=0.3, send=0.4)
    for bar in range(4):
        s.put("timp", timpani(hz("Bb1") if bar < 2 else hz("F1")), bar, 0, 0.8, send=0.3)
        s.put("timp", timpani(hz("F1")), bar, 2.5, 0.4, send=0.3)
    s.put("cym", crash(3.0), 0, 0, 0.5)
    for i in range(8):
        s.put("snare", snare(220, 1.2, 0.08), 3, i * 0.5, 0.3 + i * 0.06, send=0.3)
    # Bars 4-15: the strut. Swung drums, slap bass, brass stabs.
    drum_beat(s, 12, [0, 2.5], [1, 3], hats=0.5, start=4, crash_on=(0, 8), snare_sound=mix(snare(220), clap() * 0.6))
    prog = ["Bb1", "Bb1", "Eb2", "F2"]
    bass_line = [(0, 0.75, 0), (0.75, 0.25, 0), (1.5, 0.5, 12), (2, 0.5, 0), (2.5, 0.5, 10), (3, 0.5, 7), (3.5, 0.5, 12)]
    stab_chords = {"Bb1": ["Bb3", "D4", "F4"], "Eb2": ["Bb3", "Eb4", "G4"], "F2": ["C4", "F4", "A4"]}
    for bar in range(4, 16):
        root = prog[(bar - 4) % 4]
        for b, ln, off in bass_line:
            s.put("bass", bass(hz(midi(root) + off), s.beats(ln), 1.3), bar, b, 0.9)
        st = [hz(n) for n in stab_chords[root]]
        s.put("brass", brass(st, s.beats(0.35), 1.3), bar, 1.5, 0.7, pan=-0.2, send=0.25)
        s.put("brass", brass(st, s.beats(0.35), 1.3), bar, 3.5, 0.55, pan=-0.2, send=0.25)
        s.put("organ", organ(st, s.beats(4)), bar, 0, 0.35, pan=0.35, send=0.2)
    # Bars 8-15: a swaggering trumpet melody on top.
    mel = [(0, 0, 0.5, "F5"), (0, 0.5, 0.5, "D5"), (0, 1, 1, "F5"), (0, 2.5, 1.5, "G5"),
           (1, 0, 0.5, "F5"), (1, 0.5, 0.5, "D5"), (1, 1, 1, "Bb4"), (1, 2.5, 1.5, "C5"),
           (2, 0, 0.5, "Eb5"), (2, 0.5, 0.5, "G5"), (2, 1, 1.5, "Bb5"), (2, 3, 1, "G5"),
           (3, 0, 1, "A5"), (3, 1, 1, "G5"), (3, 2, 2, "F5")]
    for rep in (0, 4):
        for bo, b, ln, note in mel:
            s.put("tpt", trumpet(hz(note), s.beats(ln) * 0.95), 8 + rep + bo, b, 0.5, pan=0.2, send=0.35)
    fill(s, 15, (260, 200, 150, 110))
    return s.render(0.7)


def theme_rayo():
    """Fast Latin rock in A Phrygian dominant: trumpets in thirds, nylon
    guitar strums, congas, timbales and a rock beat."""
    seed(3)
    s = Song(160, 16)
    # A, Bb, A, G-F-E... the classic flamenco/mariachi colour.
    prog = ["A2", "A2", "Bb2", "A2", "D3", "C3", "Bb2", "A2"]
    triad = {"A2": [0, 4, 7], "Bb2": [0, 4, 7], "D3": [0, 3, 7], "C3": [0, 4, 7]}
    # Intro bar 0-1: rasgueado strums and a timbale roll.
    for bar in range(2):
        root = midi("A2")
        for b in [0, 1.5, 3]:
            for k, n in enumerate([0, 7, 12, 16, 19]):
                s.put("nylon", nylon(hz(root + n), s.beats(1.5)), bar, b + k * 0.03, 0.4, pan=-0.35, send=0.25)
    for i in range(8):
        s.put("timb", timbale(680 if i % 2 else 540), 1, i * 0.5, 0.4 + i * 0.05, pan=0.4, send=0.2)
    s.put("cym", crash(), 2, 0, 0.5)
    # Bars 2-15: the groove.
    drum_beat(s, 14, [0, 1.5, 2.5], [1, 3], hats=0.5, hat_gain=0.2, start=2, crash_on=(0, 8))
    for bar in range(2, 16):
        root = prog[(bar - 2) % 8]
        m = midi(root)
        for b in [0, 1.5, 2, 3]:
            for k, n in enumerate(triad[root] + [12]):
                s.put("nylon", nylon(hz(m + 12 + n), s.beats(0.5)), bar, b + k * 0.015, 0.3, pan=-0.35, send=0.2)
        for b, ln, off in [(0, 1, 0), (1.5, 0.5, 7), (2, 1, 0), (3, 0.5, 7), (3.5, 0.5, 12)]:
            s.put("bass", bass(hz(m - 12 + off), s.beats(ln)), bar, b, 0.85)
        for b, f, sl in [(0, 200, False), (0.5, 300, True), (1, 200, False), (1.5, 300, False), (2, 200, False),
                         (2.5, 300, True), (3, 240, False), (3.5, 300, True)]:
            s.put("conga", conga(f, sl), bar, b, 0.45, pan=0.45, send=0.1)
        for b in [0, 0.75, 1.5, 2.5, 3]:  # 3-2 son clave
            if bar % 2 == 0 or b in (2.5, 3):
                s.put("clave", clave(), bar, b if bar % 2 == 0 else b, 0.25, pan=-0.5, send=0.15)
        for i in range(8):
            s.put("shaker", shaker(), bar, i * 0.5, 0.3, pan=0.6)
    # Trumpets in thirds, bars 6-13.
    mel = [(0, 0, 0.5, "E5"), (0, 0.5, 0.5, "F5"), (0, 1, 1, "E5"), (0, 2, 0.5, "D5"), (0, 2.5, 0.5, "C#5"), (0, 3, 1, "D5"),
           (1, 0, 0.5, "E5"), (1, 0.5, 0.5, "F5"), (1, 1, 1, "G5"), (1, 2, 2, "F5"),
           (2, 0, 0.5, "A5"), (2, 0.5, 0.5, "G5"), (2, 1, 0.5, "F5"), (2, 1.5, 0.5, "E5"), (2, 2, 1, "F5"), (2, 3, 1, "D5"),
           (3, 0, 3, "E5"), (3, 3, 0.5, "F5"), (3, 3.5, 0.5, "E5")]
    for rep in (0, 4):
        for bo, b, ln, note in mel:
            f = hz(note)
            s.put("tpt1", trumpet(f, s.beats(ln) * 0.9), 6 + rep + bo, b, 0.45, pan=0.2, send=0.35)
            s.put("tpt2", trumpet(f * 2 ** (-4 / 12) if note[0] in "EAB" else f * 2 ** (-3 / 12), s.beats(ln) * 0.9),
                  6 + rep + bo, b + 0.01, 0.3, pan=-0.1, send=0.35)
    fill(s, 13, (300, 240, 180, 130))
    return s.render(0.6)


def theme_boulder():
    """Heavy hip-hop rock: 808 boom, a big clap, and a drop-D riff."""
    seed(4)
    s = Song(92, 16)
    k808 = kick(0.8)
    # Bar 0: a huge orchestral hit and silence (the eyebrow goes up).
    s.put("hit", synth_hit([hz(n) for n in ["D3", "A3", "D4", "F4"]], 3.0), 0, 0, 1.0, send=0.4)
    s.put("sub", sub808(hz("D1"), s.beats(3)), 0, 0, 1.0, send=0.0)
    s.put("hit", synth_hit([hz(n) for n in ["C3", "G3", "C4", "E4"]], 2.0), 1, 2, 0.9, send=0.4)
    s.put("hit", synth_hit([hz(n) for n in ["D3", "A3", "D4", "F4"]], 2.0), 1, 3, 1.0, send=0.4)
    # Bars 2-15: the beat.
    for bar in range(2, 16):
        for b in [0, 0.75, 2.5]:
            s.put("kick", k808, bar, b, 1.0, send=0.02)
        for b in [1, 3]:
            s.put("snare", mix(snare(170, 0.9, 0.18), clap() * 0.8), bar, b, 0.9, send=0.3)
        for i in range(16):
            if i % 4 != 0 or i == 0:
                s.put("hat", hat(i in (6, 14)), bar, i * 0.25, 0.18 if i % 2 else 0.24, pan=0.35, send=0.05)
        root = ["D1", "D1", "F1", "C1"][(bar - 2) % 4]
        s.put("sub", sub808(hz(root), s.beats(1.5)), bar, 0, 0.9, send=0.0)
        s.put("sub", sub808(hz(root), s.beats(1.0)), bar, 2.5, 0.7, send=0.0)
    # The riff: drop-D chugs with a bend-y lick, on both sides.
    riff = [(0, 0.25, "D2", True), (0.25, 0.25, "D2", True), (0.5, 0.5, "F2", False), (1.5, 0.25, "D2", True),
            (1.75, 0.25, "D2", True), (2, 0.5, "G#2", False), (2.5, 0.5, "G2", False), (3, 0.5, "F2", False), (3.5, 0.5, "D2", True)]
    for bar in range(6, 16):
        shift = [0, 0, 3, -2][(bar - 2) % 4]
        for b, ln, note, mute in riff:
            g = guitar(power(midi(note) + shift, True, not mute), s.beats(ln), mute=mute, gain_drive=12)
            s.put("gtrL", g, bar, b, 0.6, pan=-0.7, send=0.1)
            s.put("gtrR", g, bar, b + 0.012, 0.6, pan=0.7, send=0.1)
    s.put("cym", crash(), 2, 0, 0.5)
    s.put("cym", crash(), 6, 0, 0.6)
    s.put("cym", crash(), 10, 0, 0.5)
    # Brass stabs answering the riff.
    for bar in range(10, 16):
        st = [hz(n) for n in (["D4", "F4", "A4"] if bar % 2 == 0 else ["C4", "E4", "G4"])]
        s.put("brass", brass(st, s.beats(0.5), 1.3), bar, 3, 0.7, send=0.3)
    return s.render(0.5, 1.4)


def theme_menu():
    """Upbeat, driving rock for the menu: synth arps over guitars."""
    seed(5)
    s = Song(144, 8)
    prog = [("A2", [0, 3, 7]), ("F2", [0, 4, 7]), ("C3", [0, 4, 7]), ("G2", [0, 4, 7])]
    drum_beat(s, 8, [0, 1.5, 2, 3.5], [1, 3], hats=0.5, start=0, crash_on=(0, 4))
    for bar in range(8):
        root, tri_ = prog[bar % 4]
        m = midi(root)
        for i in range(8):
            g = guitar(power(m, True, False), s.beats(0.5), mute=True)
            s.put("gtrL", g, bar, i * 0.5, 0.55, pan=-0.6, send=0.08)
            s.put("gtrR", g, bar, i * 0.5 + 0.01, 0.55, pan=0.6, send=0.08)
            s.put("bass", bass(hz(m - 12), s.beats(0.45)), bar, i * 0.5, 0.75)
        arp = [m + 24 + tri_[k % 3] + 12 * (k // 3) for k in range(6)]
        for i in range(16):
            f = hz(arp[[0, 1, 2, 3, 4, 5, 4, 3][i % 8]])
            s.put("arp", lead(f, s.beats(0.2), 0.0, "square", 1.5), bar, i * 0.25, 0.16, pan=0.25 if i % 2 else -0.25, send=0.3)
        if bar >= 4:
            s.put("pad", strings([hz(m + 12 + n) for n in tri_], s.beats(4)), bar, 0, 0.6, send=0.4)
    fill(s, 7)
    return s.render(0.5)


def theme_colossus():
    """A giant's doom riff in drop C: slow, huge, timpani on every step."""
    seed(6)
    s = Song(72, 8)
    riff = [(0, 1.5, "C2"), (1.5, 0.5, "C2"), (2, 1, "Eb2"), (3, 1, "C2")]
    turn = [(0, 1.5, "Ab1"), (1.5, 0.5, "Ab1"), (2, 1, "G1"), (3, 1, "Bb1")]
    for bar in range(8):
        for b, ln, note in (riff if bar % 2 == 0 else turn):
            g = guitar(power(midi(note)), s.beats(ln) * 0.95, gain_drive=12.0, bright=0.7)
            s.put("gtrL", g, bar, b, 0.85, pan=-0.6, send=0.2)
            s.put("gtrR", g, bar, b + 0.012, 0.85, pan=0.6, send=0.2)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.95, 0.8), bar, b, 0.9)
        s.put("timp", timpani(hz("C2")), bar, 0, 0.9, send=0.35)
        s.put("timp", timpani(hz("G1")), bar, 2, 0.6, send=0.35)
    drum_beat(s, 8, [0, 1.5], [2], hats=1.0, hat_gain=0.2, crash_on=(0, 4))
    s.put("brass", brass([hz(n) for n in ["C3", "G3", "C4"]], s.beats(8), 0.7), 4, 0, 0.6, send=0.4)
    s.put("brass", brass([hz(n) for n in ["Ab2", "Eb3", "Ab3"]], s.beats(8), 0.7), 6, 0, 0.6, send=0.4)
    fill(s, 7, (140, 110, 85, 65))
    return s.render(0.8)


def theme_clover():
    """A quick Irish jig in D, in 6/8: whistle melody, bodhran and plucks."""
    seed(7)
    s = Song(300, 16, beats_per_bar=6)   # Six fast eighths to the bar.
    prog = ["D3", "D3", "G2", "A2"]
    for bar in range(16):
        root = midi(prog[bar % 4])
        for b in (0, 3):
            for k, n in enumerate([0, 7, 12, 16]):
                s.put("pluck", nylon(hz(root + 12 + n), s.beats(2.5)), bar, b + k * 0.08, 0.3, pan=-0.35, send=0.25)
            s.put("bass", bass(hz(root - 12), s.beats(2.5), 1.2), bar, b, 0.7)
        for b, g in [(0, 1.0), (1, 0.4), (2, 0.5), (3, 0.9), (4, 0.4), (5, 0.6)]:
            s.put("bodhran", tom(95 if g > 0.8 else 140), bar, b, 0.6 * g, pan=0.3, send=0.15)
    tune = ["F#5", "A5", "A5", "B5", "A5", "F#5", "E5", "D5", "E5", "F#5", "E5", "D5",
            "G5", "B5", "B5", "A5", "B5", "G5", "A5", "F#5", "E5", "D5", "E5", "A4"]
    for rep in range(4):
        for i, note in enumerate(tune):
            bar, b = 4 * rep + i // 6, i % 6
            if rep == 0 and bar < 2:
                continue  # Let the band count in.
            s.put("whistle", lead(hz(note), s.beats(0.9), 0.004, kind="square", drive_=1.2), bar, b, 0.35,
                  pan=0.2, send=0.3)
    s.put("cym", crash(2.0), 2, 0, 0.3)
    return s.render(0.6, 1.1)


def theme_silas():
    """Slow and creeping in E minor: low strings, a lurking bass, a rattle."""
    seed(8)
    s = Song(84, 8)
    for bar in range(8):
        chord = ["E2", "B2", "E3", "G3"] if bar % 4 < 2 else ["C2", "G2", "C3", "E3"]
        if bar % 4 == 3:
            chord = ["B1", "F#2", "B2", "D#3"]
        if bar % 2 == 0 or bar % 4 == 3:
            s.put("strings", strings([hz(n) for n in chord], s.beats(8 if bar % 4 != 3 else 4)), bar, 0, 0.8,
                  pan=-0.2, send=0.5)
        for b, note in [(0, chord[0]), (1.5, chord[0]), (3, chord[1])]:
            s.put("bass", bass(hz(note), s.beats(1.2), 0.7), bar, b, 0.8)
        for i in range(4):  # The rattle.
            s.put("rattle", mix(*[shaker() for _ in range(3)]), bar, 2 + i * 0.25, 0.25 + 0.1 * (i == 0), pan=0.6,
                  send=0.2)
        s.put("kick", kick(0.8), bar, 0, 0.9, send=0.1)
        s.put("snare", snare(160, 0.6, 0.2), bar, 2, 0.5, send=0.4)
    mel = [(2, 0, 1, "E4"), (2, 1, 0.5, "F#4"), (2, 1.5, 1.5, "G4"), (2, 3, 1, "F#4"),
           (3, 0, 2, "D#4"), (3, 2, 2, "B3"),
           (6, 0, 1, "E4"), (6, 1, 0.5, "G4"), (6, 1.5, 1.5, "B4"), (6, 3, 1, "A4"),
           (7, 0, 2, "F#4"), (7, 2, 2, "D#4")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.01, drive_=2.5), bar, b, 0.35, pan=0.15, send=0.45)
    return s.render(0.8)


def theme_clint():
    """Breaking glass, then a mean mid-tempo hard-rock riff in A."""
    seed(9)
    s = Song(120, 16)
    # Bar 0: the glass. A bright crash, shimmering metal and a noise burst.
    glass = mix(crash(2.5) * 0.8, metal([3100, 4700, 6200, 7900, 9600], 1.5, [0.3, 0.25, 0.2, 0.15, 0.1]) * 0.6,
                highpass(noise(0.4), 3000) * exp_env(0.4, 0.08))
    s.put("glass", glass, 0, 0, 1.0, send=0.4)
    s.put("glass", glass * 0.6, 0, 2, 1.0, pan=0.3, send=0.4)
    riff = [(0, 0.5, 0, True), (0.5, 0.5, 0, True), (1, 0.75, 3, False), (1.75, 0.25, 0, True),
            (2, 0.5, 5, False), (2.5, 0.5, 0, True), (3, 1, 7, False)]
    for bar in range(1, 16):
        m = midi("A2") if bar % 4 != 3 else midi("D3")
        for b, ln, off, mute in riff:
            g = guitar(power(m + off - (12 if off >= 7 else 0)), s.beats(ln) * 0.92, mute=mute)
            s.put("gtrL", g, bar, b, 0.8, pan=-0.6, send=0.1)
            s.put("gtrR", g, bar, b + 0.01, 0.8, pan=0.6, send=0.1)
            s.put("bass", bass(hz(m - 12 + off), s.beats(ln) * 0.9), bar, b, 0.8)
    drum_beat(s, 15, [0, 0.5, 2.5], [1, 3], hats=0.5, start=1, crash_on=(0, 8), open_hat_beats=(3.5,))
    fill(s, 8)
    fill(s, 15)
    hook = [(0, 0, 1, "A4"), (0, 1, 1, "C5"), (0, 2, 2, "D5"), (1, 0, 1, "E5"), (1, 1, 1, "D5"), (1, 2, 2, "C5"),
            (2, 0, 1, "A4"), (2, 1, 1, "C5"), (2, 2, 1, "D5"), (2, 3, 1, "G5"), (3, 0, 4, "E5")]
    for bo, b, ln, note in hook:
        s.put("lead", lead(hz(note), s.beats(ln)), 9 + bo, b, 0.45, pan=0.15, send=0.3)
    return s.render(0.55)


def theme_digger():
    """A funeral march in D minor: church organ, tolling bells, a slow dirge."""
    seed(10)
    s = Song(60, 8)
    bell = lambda f: metal([f, f * 2.01, f * 2.76, f * 4.07, f * 5.43], 4.0, [2.5, 1.5, 1.0, 0.6, 0.4],
                           [1.0, 0.6, 0.4, 0.25, 0.15])
    chords = [["D3", "F3", "A3", "D4"], ["Bb2", "F3", "Bb3", "D4"], ["G2", "D3", "G3", "Bb3"], ["A2", "E3", "A3", "C#4"]]
    for bar in range(8):
        ch = chords[bar % 4]
        s.put("organ", organ([hz(n) for n in ch], s.beats(4)), bar, 0, 0.9, pan=-0.1, send=0.6)
        s.put("organ", organ([hz(midi(ch[0]) - 12)], s.beats(4)), bar, 0, 0.6, send=0.5)
        s.put("bell", bell(hz("D4")), bar, 0, 0.5, pan=0.4, send=0.6)
        s.put("timp", timpani(hz("D2")), bar, 0, 0.7, send=0.5)
        s.put("timp", timpani(hz("D2")), bar, 2.5, 0.35, send=0.5)
        s.put("timp", timpani(hz("D2")), bar, 3, 0.45, send=0.5)
    s.put("gong", mix(crash(5.0) * 0.6, timpani(hz("D1"))), 0, 0, 0.8, send=0.6)
    s.put("gong", mix(crash(5.0) * 0.6, timpani(hz("D1"))), 4, 0, 0.8, send=0.6)
    return s.render(0.95, 1.1)


def theme_rex():
    """A grand, pompous fanfare in C: timpani, brass, strings, cymbals."""
    seed(11)
    s = Song(96, 8)
    prog = [["C3", "E3", "G3", "C4"], ["F3", "A3", "C4", "F4"], ["G3", "B3", "D4", "G4"], ["C3", "E3", "G3", "C4"]]
    for bar in range(8):
        ch = prog[(bar // 2) % 4]
        s.put("strings", strings([hz(n) for n in ch], s.beats(8 if bar % 2 == 0 else 0.1)), bar, 0, 0.8 if bar % 2 == 0 else 0,
              pan=0.25, send=0.45)
        s.put("timp", timpani(hz(ch[0]) / 2), bar, 0, 0.8, send=0.4)
        s.put("timp", timpani(hz(ch[0]) / 2), bar, 3, 0.4, send=0.4)
    s.put("hit", synth_hit([hz(n) for n in ["C3", "G3", "C4", "E4"]], 3.0), 0, 0, 0.9, send=0.4)
    s.put("hit", synth_hit([hz(n) for n in ["C3", "G3", "C4", "E4"]], 3.0), 4, 0, 0.9, send=0.4)
    fan = [(0, 2, 1, "G4"), (0, 3, 1, "C5"), (1, 0, 3, "E5"), (1, 3, 1, "D5"), (2, 0, 1, "C5"), (2, 1, 1, "D5"),
           (2, 2, 2, "F5"), (3, 0, 4, "G5"), (5, 0, 1, "A5"), (5, 1, 1, "G5"), (5, 2, 2, "F5"), (6, 0, 2, "E5"),
           (6, 2, 2, "D5"), (7, 0, 4, "C5")]
    for bar, b, ln, note in fan:
        s.put("brass", brass([hz(note), hz(note) / 2], s.beats(ln) * 0.95, 1.1), bar, b, 0.7, pan=-0.15, send=0.4)
    return s.render(0.85)


def theme_jacques():
    """A slow, stomping march: big low brass and bass drum on every step."""
    seed(12)
    s = Song(80, 8)
    line = ["G1", "D2", "G1", "D2", "C2", "G1", "D2", "D2"]
    for bar in range(8):
        for b in range(4):
            note = line[(bar * 2 + b // 2) % 8]
            s.put("tuba", bass(hz(note), s.beats(0.9), 0.6), bar, b, 0.9)
            s.put("kick", kick(0.7), bar, b, 0.9, send=0.15)
        s.put("snare", snare(170, 0.8, 0.18), bar, 1, 0.5, send=0.3)
        s.put("snare", snare(170, 0.8, 0.18), bar, 3, 0.5, send=0.3)
        root = midi(line[(bar * 2) % 8])
        s.put("brass", brass([hz(root + 12), hz(root + 19), hz(root + 24)], s.beats(1.5), 0.8), bar, 0, 0.7, send=0.4)
        s.put("brass", brass([hz(root + 12), hz(root + 19), hz(root + 24)], s.beats(1.5), 0.8), bar, 2, 0.55, send=0.4)
    s.put("cym", crash(3.0), 0, 0, 0.5)
    s.put("cym", crash(3.0), 4, 0, 0.5)
    return s.render(0.7)


def theme_mangler():
    """Unhinged, clanking industrial grind: metal hits and a sludgy riff."""
    seed(13)
    s = Song(100, 8)
    clank = lambda: metal([410, 980, 1530, 2210], 0.5, [0.25, 0.15, 0.1, 0.08])
    for bar in range(8):
        for b, ln, note in [(0, 0.75, "D2"), (0.75, 0.25, "D2"), (1, 0.5, "Eb2"), (2, 0.75, "D2"), (3, 0.5, "Ab1"),
                            (3.5, 0.5, "A1")]:
            g = guitar(power(midi(note)), s.beats(ln) * 0.9, mute=ln < 0.5, gain_drive=14.0, bright=0.6)
            s.put("gtrL", g, bar, b, 0.8, pan=-0.6, send=0.1)
            s.put("gtrR", g, bar, b + 0.015, 0.8, pan=0.6, send=0.1)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.9, 0.7), bar, b, 0.8)
        for b in (0.5, 1.75, 2.5, 3.75):
            s.put("clank", clank(), bar, b, 0.45, pan=0.5 if b % 1 else -0.5, send=0.35)
    drum_beat(s, 8, [0, 0.75, 2, 2.5], [1, 3], hats=0.25, hat_gain=0.15, crash_on=(0, 4))
    return s.render(0.6)


def theme_santos():
    """A cool, swaggering groove in A minor with a whistled lead."""
    seed(14)
    s = Song(92, 8, swing=0.25)
    for bar in range(8):
        root = ["A1", "A1", "D2", "E2"][bar % 4]
        for b, ln, off in [(0, 0.75, 0), (1, 0.5, 12), (1.5, 0.5, 10), (2, 0.75, 7), (3, 0.5, 0), (3.5, 0.5, 3)]:
            s.put("bass", bass(hz(midi(root) + off), s.beats(ln), 1.2), bar, b, 0.85)
        ch = [midi(root) + 24 + n for n in (0, 3, 7, 10)]
        s.put("organ", organ([hz(n) for n in ch], s.beats(0.4)), bar, 1, 0.5, pan=0.3, send=0.25)
        s.put("organ", organ([hz(n) for n in ch], s.beats(0.4)), bar, 3, 0.5, pan=0.3, send=0.25)
    drum_beat(s, 8, [0, 2.5], [1, 3], hats=0.5, crash_on=(0,), snare_sound=mix(snare(210), clap() * 0.7))
    mel = [(2, 0, 1, "E5"), (2, 1, 0.5, "D5"), (2, 1.5, 1.5, "C5"), (2, 3, 1, "A4"), (3, 0, 2, "B4"), (3, 2, 2, "E4"),
           (6, 0, 1, "A5"), (6, 1, 0.5, "G5"), (6, 1.5, 1.5, "E5"), (6, 3, 1, "C5"), (7, 0, 4, "A4")]
    for bar, b, ln, note in mel:
        s.put("whistle", lead(hz(note), s.beats(ln), 0.012, kind="square", drive_=1.1), bar, b, 0.3, pan=-0.2, send=0.45)
    return s.render(0.6)


def theme_hustle():
    """Brassy, bright fanfare-rock in Bb: horns up front, driving drums."""
    seed(15)
    s = Song(126, 8)
    prog = ["Bb1", "Bb1", "Eb2", "F2"]
    for bar in range(8):
        m = midi(prog[bar % 4])
        for b in [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]:
            s.put("gtr", guitar(power(m + 12, True, False), s.beats(0.45), mute=True), bar, b, 0.6, pan=-0.5, send=0.1)
            s.put("bass", bass(hz(m), s.beats(0.45)), bar, b, 0.7)
    drum_beat(s, 8, [0, 2, 2.5], [1, 3], hats=0.5, crash_on=(0, 4))
    horn = [(0, 0, 0.5, "F4"), (0, 0.5, 0.5, "F4"), (0, 1, 1, "Bb4"), (0, 2.5, 1.5, "D5"),
            (1, 0, 0.5, "C5"), (1, 0.5, 0.5, "Bb4"), (1, 1, 3, "C5"),
            (2, 0, 0.5, "Eb5"), (2, 0.5, 0.5, "D5"), (2, 1, 1, "C5"), (2, 2.5, 1.5, "Bb4"), (3, 0, 4, "F5")]
    for rep in (0, 4):
        for bo, b, ln, note in horn:
            f = hz(note)
            s.put("brass", brass([f, f * 2 ** (-5 / 12)], s.beats(ln) * 0.92, 1.3), rep + bo, b, 0.7, pan=0.2, send=0.3)
    return s.render(0.55)


def theme_ronan():
    """A heavy, brooding riff in D with tribal war drums."""
    seed(16)
    s = Song(88, 8)
    for bar in range(8):
        notes = [("D2", 1.5), ("D2", 0.5), ("F2", 1), ("C2", 1)] if bar % 2 == 0 else [("Bb1", 1.5), ("Bb1", 0.5), ("A1", 2)]
        b = 0.0
        for note, ln in notes:
            g = guitar(power(midi(note)), s.beats(ln) * 0.95, gain_drive=11.0, bright=0.8)
            s.put("gtrL", g, bar, b, 0.8, pan=-0.6, send=0.2)
            s.put("gtrR", g, bar, b + 0.012, 0.8, pan=0.6, send=0.2)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.95, 0.8), bar, b, 0.85)
            b += ln
        for b2, f, g2 in [(0, 110, 1.0), (0.5, 140, 0.5), (1.5, 110, 0.7), (2, 90, 1.0), (2.75, 140, 0.5), (3.5, 110, 0.7)]:
            s.put("war", tom(f), bar, b2, 0.7 * g2, pan=-0.3 if f > 100 else 0.3, send=0.3)
    drum_beat(s, 8, [0, 2], [1, 3], hats=0, crash_on=(0, 4))
    return s.render(0.75)


def theme_hayden():
    """A sexy, swinging guitar strut in E, slow and full of itself."""
    seed(17)
    s = Song(84, 8, swing=0.35)
    for bar in range(8):
        root = ["E2", "E2", "A2", "B2"][bar % 4]
        m = midi(root)
        for b, ln, off in [(0, 0.5, 0), (0.5, 0.5, 7), (1, 0.5, 9), (1.5, 0.5, 7), (2, 0.5, 0), (2.5, 0.5, 7),
                           (3, 0.5, 10), (3.5, 0.5, 9)]:
            s.put("gtr", guitar([hz(m + off), hz(m + off + 7)], s.beats(ln) * 0.9, mute=False, gain_drive=4.0), bar, b,
                  0.55, pan=-0.4, send=0.2)
            s.put("bass", bass(hz(m - 12 + off), s.beats(ln) * 0.9), bar, b, 0.7)
    drum_beat(s, 8, [0, 1.5, 2], [1, 3], hats=0.5, crash_on=(0, 4), snare_sound=mix(snare(200), clap() * 0.5))
    mel = [(4, 0, 1.5, "G#4"), (4, 1.5, 0.5, "B4"), (4, 2, 2, "E5"), (5, 0, 1, "D5"), (5, 1, 1, "B4"), (5, 2, 2, "G#4"),
           (6, 0, 1.5, "A4"), (6, 1.5, 0.5, "C#5"), (6, 2, 2, "E5"), (7, 0, 2, "F#5"), (7, 2, 2, "D#5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln)), bar, b, 0.4, pan=0.2, send=0.35)
    return s.render(0.6)


def theme_mcmann():
    """A rich, self-important stomp: organ, brass and a stomp-clap."""
    seed(18)
    s = Song(100, 8)
    chords = [["F2", "C3", "F3", "A3"], ["D2", "A2", "D3", "F3"], ["Bb1", "F2", "Bb2", "D3"], ["C2", "G2", "C3", "E3"]]
    for bar in range(8):
        ch = chords[bar % 4]
        s.put("organ", organ([hz(n) for n in ch], s.beats(4)), bar, 0, 0.8, send=0.4)
        for b in (0, 2):
            s.put("kick", kick(0.9), bar, b, 1.0, send=0.1)
        for b in (1, 3):
            s.put("clap", mix(clap(), snare(190) * 0.5), bar, b, 0.8, send=0.35)
        s.put("bass", bass(hz(ch[0]), s.beats(1.8)), bar, 0, 0.8)
        s.put("bass", bass(hz(ch[0]), s.beats(1.8)), bar, 2, 0.7)
    stabs = [(0, 0, "F4"), (1, 0, "D4"), (2, 0, "Bb3"), (3, 0, "C4"), (3, 2, "E4")]
    for rep in (0, 4):
        for bo, b, note in stabs:
            f = hz(note)
            s.put("brass", brass([f, f * 2 ** (4 / 12), f * 2 ** (7 / 12)], s.beats(1.2), 1.1), rep + bo, b, 0.7, send=0.35)
    s.put("cym", crash(3.0), 0, 0, 0.5)
    return s.render(0.7)


def theme_shay():
    """A punchy hip-hop beat with synth stabs, a little cocky."""
    seed(19)
    s = Song(96, 8)
    for bar in range(8):
        root = ["G1", "G1", "Eb2", "F2"][bar % 4]
        s.put("808", sub808(hz(root), s.beats(1.5)), bar, 0, 0.9)
        s.put("808", sub808(hz(root), s.beats(0.75)), bar, 2.5, 0.8)
        f = hz(midi(root) + 24)
        for b in (0.5, 1.5, 3, 3.5):
            s.put("stab", synth_hit([f, f * 2 ** (3 / 12), f * 2 ** (7 / 12)], 0.4) * 0.6, bar, b, 0.5, pan=0.3, send=0.2)
    drum_beat(s, 8, [0, 1.75, 2.5], [1, 3], hats=0.25, hat_gain=0.18, crash_on=(0,), snare_sound=mix(snare(230), clap()))
    return s.render(0.5)


def theme_brent():
    """Crisp, heroic 80s rock in A: chiming guitars and a soaring lead."""
    seed(20)
    s = Song(132, 8)
    prog = ["A2", "F2", "G2", "A2"]
    for bar in range(8):
        m = midi(prog[bar % 4])
        for b in [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]:
            s.put("gtrL", guitar(power(m), s.beats(0.45), mute=b % 1 == 0.5), bar, b, 0.65, pan=-0.6, send=0.1)
            s.put("gtrR", guitar(power(m), s.beats(0.45), mute=b % 1 == 0.5), bar, b + 0.01, 0.65, pan=0.6, send=0.1)
            s.put("bass", bass(hz(m - 12), s.beats(0.45)), bar, b, 0.7)
    drum_beat(s, 8, [0, 2, 2.5], [1, 3], hats=0.5, crash_on=(0, 4))
    mel = [(0, 0, 2, "E5"), (0, 2, 1, "C#5"), (0, 3, 1, "E5"), (1, 0, 2, "F5"), (1, 2, 2, "C5"), (2, 0, 2, "D5"),
           (2, 2, 1, "B4"), (2, 3, 1, "D5"), (3, 0, 4, "E5"), (4, 0, 2, "A5"), (4, 2, 2, "E5"), (5, 0, 2, "F5"),
           (5, 2, 2, "A5"), (6, 0, 2, "G5"), (6, 2, 2, "D5"), (7, 0, 4, "E5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln)), bar, b, 0.42, pan=0.15, send=0.35)
    fill(s, 7)
    return s.render(0.6)


def theme_johnny():
    """A hip-shaking 50s rockabilly shuffle in E: slap bass, twangy guitar."""
    seed(21)
    s = Song(168, 12, swing=0.4)
    prog = ["E2", "E2", "E2", "E2", "A2", "A2", "E2", "E2", "B2", "A2", "E2", "B2"]  # Twelve-bar blues.
    for bar in range(12):
        m = midi(prog[bar])
        for b, off in [(0, 0), (1, 4), (2, 7), (3, 9)]:  # Walking boogie bass.
            s.put("bass", bass(hz(m - 12 + off), s.beats(0.9), 1.4), bar, b, 0.85)
            s.put("slap", snare(260, 1.4, 0.04), bar, b + 0.5, 0.25, send=0.1)
        for b in (0, 1, 2, 3):
            s.put("gtr", guitar([hz(m + 12), hz(m + 19 if b % 2 == 0 else m + 21)], s.beats(0.45), mute=False,
                  gain_drive=3.0), bar, b, 0.4, pan=-0.4, send=0.25)
            s.put("gtr", guitar([hz(m + 12), hz(m + 19 if b % 2 == 0 else m + 21)], s.beats(0.35), mute=False,
                  gain_drive=3.0), bar, b + 0.5, 0.3, pan=-0.4, send=0.25)
    drum_beat(s, 12, [0, 2], [1, 3], hats=0.5, hat_gain=0.18, crash_on=(0,))
    lick = [(0, 0, 0.5, "G4"), (0, 0.5, 0.5, "G#4"), (0, 1, 1, "B4"), (0, 2, 0.5, "E5"), (0, 2.5, 1.5, "D5"),
            (1, 0, 0.5, "B4"), (1, 0.5, 0.5, "G4"), (1, 1, 2, "E4")]
    for start in (4, 8):
        for bo, b, ln, note in lick:
            s.put("lead", lead(hz(note), s.beats(ln), 0.004, drive_=2.0), start + bo, b, 0.4, pan=0.3, send=0.35)
    return s.render(0.5)


def theme_spike():
    """Fast, snarling punk-metal in E minor: a chugging riff and big open chords."""
    seed(22)
    s = Song(176, 8)
    riff = ["E2", "E2", "G2", "E2", "A2", "E2", "Bb2", "A2"]  # One power chord per eighth.
    for bar in range(8):
        for i, b in enumerate([0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]):
            note = riff[i] if bar % 4 != 3 else ["C3", "C3", "B2", "B2", "A2", "A2", "G2", "G2"][i]
            chug = i in (0, 1, 3, 5) and bar % 4 != 3
            g = guitar(power(midi(note)), s.beats(0.45), mute=chug, gain_drive=11.0)
            s.put("gtrL", g, bar, b, 0.7, pan=-0.65, send=0.08)
            s.put("gtrR", g, bar, b + 0.01, 0.7, pan=0.65, send=0.08)
            s.put("bass", bass(hz(midi(note) - 12), s.beats(0.45)), bar, b, 0.75)
    drum_beat(s, 8, [0, 0.5, 2, 2.5], [1, 3], hats=0.5, hat_gain=0.22, crash_on=(0, 4))
    mel = [(4, 0, 1.5, "B4"), (4, 1.5, 0.5, "A4"), (4, 2, 2, "G4"), (5, 0, 1, "E4"), (5, 1, 1, "G4"), (5, 2, 2, "A4"),
           (6, 0, 1.5, "B4"), (6, 1.5, 0.5, "D5"), (6, 2, 2, "E5"), (7, 0, 4, "B4")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.008, drive_=6.0), bar, b, 0.38, pan=0.1, send=0.3)
    fill(s, 7)
    return s.render(0.6)


def theme_bjorn():
    """A slow, pounding industrial stomp in drop D: 808s, timpani and a grinding riff."""
    seed(23)
    s = Song(88, 8)
    riff = [(0, 0.5, "D2"), (0.5, 0.5, "D2"), (1, 0.5, "D2"), (1.5, 0.5, "F2"), (2, 0.5, "D2"), (2.5, 0.5, "D2"),
            (3, 1, "Ab2")]
    for bar in range(8):
        for b, ln, note in riff:
            g = guitar(power(midi(note)), s.beats(ln) * 0.9, mute=ln < 1, gain_drive=13.0, bright=0.8)
            s.put("gtrL", g, bar, b, 0.8, pan=-0.6, send=0.12)
            s.put("gtrR", g, bar, b + 0.012, 0.8, pan=0.6, send=0.12)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.9, 0.7), bar, b, 0.85)
        s.put("808", sub808(hz("D1"), s.beats(1.5)), bar, 0, 0.9)
        s.put("808", sub808(hz("D1"), s.beats(1.0)), bar, 2, 0.7)
        s.put("timp", timpani(hz("D2")), bar, 0, 0.8, send=0.3)
    drum_beat(s, 8, [0, 0.75, 2], [1, 3], hats=0.25, hat_gain=0.15, crash_on=(0, 4))
    for bar in (4, 6):
        s.put("brass", brass([hz(n) for n in ["D3", "A3", "D4"]], s.beats(4), 0.8), bar, 0, 0.55, send=0.4)
        s.put("brass", brass([hz(n) for n in ["Eb3", "Bb3", "Eb4"]], s.beats(4), 0.8), bar + 1, 0, 0.55, send=0.4)
    fill(s, 7, (150, 115, 90, 70))
    return s.render(0.75)


def theme_creeper():
    """A creeping swamp-blues stomp in E minor: low organ, toms and a dirty slide riff."""
    seed(24)
    s = Song(76, 8)
    for bar in range(8):
        root = ["E2", "E2", "G2", "E2", "E2", "E2", "A2", "B2"][bar]
        s.put("organ", organ([hz(root), hz(midi(root) + 7 - 12 + 12), hz(midi(root) + 12)], s.beats(4)), bar, 0, 0.35, send=0.4)
        for b in (0, 1.5, 2, 3.5):
            s.put("tom", tom(95 if b in (0, 2) else 130), bar, b, 0.7, send=0.3)
        for b, ln, off in [(0, 1, 0), (1, 0.5, 3), (1.5, 0.5, 5), (2, 1.5, 6), (3.5, 0.5, 5)]:
            s.put("gtr", guitar([hz(midi(root) + 12 + off)], s.beats(ln), gain_drive=6.0, bright=0.6), bar, b, 0.4, pan=-0.3, send=0.35)
    drum_beat(s, 8, [0, 2], [3], hats=1.0, hat_gain=0.12, crash_on=(0,))
    return s.render(0.75)


def theme_sarge():
    """A marching call to arms in Bb: snare rolls, a brass bugle line and a stomping beat."""
    seed(25)
    s = Song(116, 8)
    for bar in range(8):
        for b in (0, 1, 2, 3):
            s.put("kick", kick(1.2), bar, b, 0.8)
        for b in (0, 0.25, 0.5, 0.75, 1.5, 2, 2.25, 2.5, 2.75, 3.5):
            s.put("snare", snare(210, 1.0, 0.08), bar, b, 0.35 if b % 1 else 0.55, send=0.15)
        root = ["Bb2", "Bb2", "F2", "Bb2"][bar % 4]
        s.put("brass", brass([hz(root), hz(midi(root) + 7), hz(midi(root) + 12)], s.beats(4), 0.8), bar, 0, 0.45, send=0.3)
    bugle = [(0, 0, 0.5, "F4"), (0, 0.5, 0.5, "Bb4"), (0, 1, 1, "D5"), (0, 2, 2, "F5"), (1, 0, 1, "D5"), (1, 1, 1, "Bb4"),
             (1, 2, 2, "F4"), (2, 0, 0.5, "F4"), (2, 0.5, 0.5, "Bb4"), (2, 1, 1, "D5"), (2, 2, 1, "F5"), (2, 3, 1, "G5"),
             (3, 0, 4, "F5")]
    for start in (0, 4):
        for bo, b, ln, note in bugle:
            s.put("trumpet", trumpet(hz(note), s.beats(ln)), start + bo, b, 0.4, pan=0.2, send=0.3)
    return s.render(0.6)


def theme_vance():
    """A dark, slinky minor-key groove in D minor: muted guitar, deep bass and a slow build."""
    seed(26)
    s = Song(96, 8)
    prog = ["D2", "D2", "Bb1", "C2"]
    for bar in range(8):
        root = prog[bar % 4]
        for b in (0, 0.75, 1.5, 2.5, 3, 3.5):
            s.put("bass", bass(hz(root), s.beats(0.4), 0.8), bar, b, 0.8)
        for b in (0.5, 1.5, 2.5, 3.5):
            s.put("gtr", guitar([hz(midi(root) + 24), hz(midi(root) + 27)], s.beats(0.3), mute=True, gain_drive=4.0),
                  bar, b, 0.35, pan=-0.4, send=0.3)
        if bar >= 4:
            s.put("gtrR", guitar(power(midi(root) + 12), s.beats(3.8), gain_drive=10.0), bar, 0, 0.45, pan=0.5, send=0.2)
    drum_beat(s, 8, [0, 1.75, 2.5], [1, 3], hats=0.5, hat_gain=0.15, crash_on=(4,))
    return s.render(0.6)


def theme_wildfire():
    """Frantic, full-speed guitar rock in A: a galloping riff and a screaming lead."""
    seed(27)
    s = Song(200, 8)
    for bar in range(8):
        root = ["A2", "A2", "F2", "G2"][bar % 4]
        for b in [0, 0.5, 0.75, 1, 1.5, 1.75, 2, 2.5, 2.75, 3, 3.5, 3.75]:  # Gallop.
            g = guitar(power(midi(root)), s.beats(0.3), mute=b % 0.5 != 0, gain_drive=11.0)
            s.put("gtrL", g, bar, b, 0.6, pan=-0.6, send=0.08)
            s.put("gtrR", g, bar, b + 0.01, 0.6, pan=0.6, send=0.08)
            s.put("bass", bass(hz(midi(root) - 12), s.beats(0.3)), bar, b, 0.7)
    drum_beat(s, 8, [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], [1, 3], hats=0.5, hat_gain=0.2, crash_on=(0, 2, 4, 6))
    mel = [(4, 0, 2, "E5"), (4, 2, 2, "A5"), (5, 0, 2, "F5"), (5, 2, 2, "C5"), (6, 0, 2, "D5"), (6, 2, 2, "G5"),
           (7, 0, 4, "A5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.012, drive_=6.0), bar, b, 0.4, send=0.35)
    fill(s, 7)
    return s.render(0.6)


def theme_hunter():
    """A heavy, swaggering hard-rock riff in E: big, slow and sure of itself."""
    seed(28)
    s = Song(100, 8)
    riff = [(0, 1, "E2"), (1, 0.5, "G2"), (1.5, 0.5, "E2"), (2, 1, "A2"), (3, 0.5, "G2"), (3.5, 0.5, "D2")]
    for bar in range(8):
        for b, ln, note in riff:
            g = guitar(power(midi(note)), s.beats(ln) * 0.95, gain_drive=10.0, bright=0.85)
            s.put("gtrL", g, bar, b, 0.75, pan=-0.6, send=0.12)
            s.put("gtrR", g, bar, b + 0.012, 0.75, pan=0.6, send=0.12)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.95), bar, b, 0.8)
    drum_beat(s, 8, [0, 2, 2.5], [1, 3], hats=0.5, hat_gain=0.2, crash_on=(0, 4))
    for bar in (4, 6):
        s.put("organ", organ([hz("E3"), hz("B3"), hz("E4")], s.beats(8)), bar, 0, 0.3, send=0.4)
    fill(s, 7)
    return s.render(0.65)


def theme_glitter():
    """A slow, glamorous waltz in A minor: organ, strings and a music-box lead."""
    seed(29)
    s = Song(84, 16, beats_per_bar=3)
    prog = ["A2", "A2", "D3", "D3", "E2", "E2", "A2", "A2"]
    for bar in range(16):
        root = prog[bar % 8]
        m = midi(root)
        s.put("bass", bass(hz(m), s.beats(1)), bar, 0, 0.6)
        for b in (1, 2):
            s.put("organ", organ([hz(m + 12), hz(m + 15), hz(m + 19)], s.beats(0.9)), bar, b, 0.25, send=0.3)
        s.put("strings", strings([hz(m + 12), hz(m + 19)], s.beats(3)), bar, 0, 0.25, send=0.45)
    mel = ["E5", "C5", "A4", "F5", "D5", "A4", "E5", "B4", "G#4", "A4", "C5", "E5"]
    for i, note in enumerate(mel):
        bar = 4 + i
        s.put("lead", lead(hz(note), s.beats(2), 0.004, kind="tri", drive_=1.0), bar, 0, 0.35, pan=0.2, send=0.5)
    return s.render(0.7)


def theme_inferno():
    """Slow, burning doom in drop B: an organ drone, crushing chords and a crash of flame on every bar."""
    seed(30)
    s = Song(66, 8)
    riff = [(0, 2, "B1"), (2, 1, "C2"), (3, 1, "B1")]
    for bar in range(8):
        for b, ln, note in riff:
            g = guitar(power(midi(note)), s.beats(ln) * 0.95, gain_drive=13.0, bright=0.6)
            s.put("gtrL", g, bar, b, 0.85, pan=-0.6, send=0.25)
            s.put("gtrR", g, bar, b + 0.012, 0.85, pan=0.6, send=0.25)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.95, 0.7), bar, b, 0.9)
        s.put("timp", timpani(hz("B1")), bar, 0, 0.9, send=0.4)
        s.put("crash", crash(3.0), bar, 0, 0.35, send=0.3)
    for bar in (0, 4):
        s.put("organ", organ([hz("B2"), hz("F#3"), hz("B3")], s.beats(16)), bar, 0, 0.3, send=0.5)
    drum_beat(s, 8, [0, 2], [3], hats=1.0, hat_gain=0.15, crash_on=(0, 4))
    return s.render(0.8)


def theme_bastion():
    """A big, strutting hard-rock groove in E with a hip-hop backbeat and brass stabs."""
    seed(31)
    s = Song(92, 8)
    riff = [(0, 0.75, "E2"), (0.75, 0.75, "E2"), (1.5, 0.5, "G2"), (2, 1, "A2"), (3, 0.5, "G2"), (3.5, 0.5, "E2")]
    for bar in range(8):
        for b, ln, note in riff:
            g = guitar(power(midi(note)), s.beats(ln) * 0.9, gain_drive=10.0, bright=0.8)
            s.put("gtrL", g, bar, b, 0.75, pan=-0.6, send=0.12)
            s.put("gtrR", g, bar, b + 0.012, 0.75, pan=0.6, send=0.12)
            s.put("bass", bass(hz(note), s.beats(ln) * 0.9), bar, b, 0.85)
        if bar % 2 == 1:
            s.put("brass", brass([hz("E3"), hz("B3"), hz("E4")], s.beats(0.5), 1.0), bar, 3, 0.5, send=0.25)
    drum_beat(s, 8, [0, 0.75, 2.5], [1, 3], hats=0.5, hat_gain=0.2, crash_on=(0, 4))
    fill(s, 7)
    return s.render(0.65)


def theme_kirk():
    """A proud, Olympic-style fanfare in C: trumpets over a marching snare and big rock drums."""
    seed(32)
    s = Song(120, 8)
    for bar in range(8):
        root = ["C3", "F3", "G3", "C3"][bar % 4]
        s.put("brass", brass([hz(root), hz(midi(root) + 4), hz(midi(root) + 7)], s.beats(4), 0.9), bar, 0, 0.45, send=0.35)
        s.put("bass", bass(hz(midi(root) - 12), s.beats(1)), bar, 0, 0.7)
        s.put("bass", bass(hz(midi(root) - 12), s.beats(1)), bar, 2, 0.6)
    fanfare = [(0, 0, 0.5, "G4"), (0, 0.5, 0.5, "C5"), (0, 1, 1, "E5"), (0, 2, 2, "G5"), (1, 0, 1.5, "A5"), (1, 1.5, 0.5, "G5"),
               (1, 2, 2, "F5"), (2, 0, 1, "E5"), (2, 1, 1, "D5"), (2, 2, 2, "G5"), (3, 0, 4, "C6")]
    for start in (0, 4):
        for bo, b, ln, note in fanfare:
            s.put("trumpet", trumpet(hz(note), s.beats(ln)), start + bo, b, 0.4, pan=0.15, send=0.35)
    drum_beat(s, 8, [0, 2], [1, 3], hats=0.5, hat_gain=0.15, crash_on=(0, 4))
    fill(s, 7)
    return s.render(0.6)


def theme_jace():
    """Moody alt-rock in D minor: a clean arpeggio that breaks into a heavy, fast chorus."""
    seed(33)
    s = Song(140, 8)
    prog = ["D2", "Bb1", "F2", "C2"]
    for bar in range(8):
        root = prog[bar % 4]
        m = midi(root)
        if bar < 4:
            for i, b in enumerate([0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5]):
                note = [m + 24, m + 27, m + 31, m + 36][i % 4]
                s.put("clean", guitar([hz(note)], s.beats(0.6), gain_drive=1.5, bright=0.7), bar, b, 0.35, pan=-0.2, send=0.4)
            s.put("bass", bass(hz(m), s.beats(4)), bar, 0, 0.6)
        else:
            g = guitar(power(m + 12), s.beats(1.9), gain_drive=11.0)
            for b in (0, 2):
                s.put("gtrL", g, bar, b, 0.65, pan=-0.6, send=0.15)
                s.put("gtrR", g, bar, b + 0.012, 0.65, pan=0.6, send=0.15)
            for b in (0, 1, 2, 3):
                s.put("bass", bass(hz(m), s.beats(0.9)), bar, b, 0.8)
    drum_beat(s, 4, [0, 2.5], [2], hats=0.5, hat_gain=0.12, start=0, crash_on=(0,))
    drum_beat(s, 4, [0, 1, 2, 2.5, 3], [1, 3], hats=0.5, hat_gain=0.2, start=4, crash_on=(0, 2))
    fill(s, 3)
    return s.render(0.6)


def theme_mack():
    """A punchy, cocky rock riff in A with a synth stab on every fourth beat."""
    seed(34)
    s = Song(128, 8)
    riff = [(0, 0.5, "A2"), (0.5, 0.5, "A2"), (1, 0.5, "C3"), (1.5, 0.5, "A2"), (2, 1, "D3"), (3, 0.5, "C3"), (3.5, 0.5, "G2")]
    for bar in range(8):
        for b, ln, note in riff:
            g = guitar(power(midi(note) - 12), s.beats(ln) * 0.9, gain_drive=9.0)
            s.put("gtrL", g, bar, b, 0.65, pan=-0.6, send=0.12)
            s.put("gtrR", g, bar, b + 0.012, 0.65, pan=0.6, send=0.12)
            s.put("bass", bass(hz(midi(note) - 12), s.beats(ln) * 0.9), bar, b, 0.8)
        s.put("stab", synth_hit([hz("A4"), hz("C5"), hz("E5")], 0.4), bar, 3, 0.25, send=0.3)
    drum_beat(s, 8, [0, 1.5, 2], [1, 3], hats=0.5, hat_gain=0.2, crash_on=(0, 4))
    fill(s, 7)
    return s.render(0.6)


def theme_goldbrick():
    """Heavy, pounding industrial metal in drop D: a machine-gun riff and anvil hits."""
    seed(35)
    s = Song(150, 8)
    for bar in range(8):
        root = ["D2", "D2", "F2", "C2"][bar % 4]
        for b in [0, 0.25, 0.5, 1, 1.25, 1.5, 2, 2.25, 2.5, 3, 3.5]:
            g = guitar(power(midi(root)), s.beats(0.22), mute=True, gain_drive=12.0)
            s.put("gtrL", g, bar, b, 0.7, pan=-0.6, send=0.06)
            s.put("gtrR", g, bar, b + 0.01, 0.7, pan=0.6, send=0.06)
            s.put("bass", bass(hz(root), s.beats(0.22)), bar, b, 0.75)
        s.put("anvil", metal([620, 1420, 2650], 0.6, [0.4, 0.25, 0.15]), bar, 2, 0.25, send=0.3)
    drum_beat(s, 8, [0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5], [1, 3], hats=0.5, hat_gain=0.15, crash_on=(0, 2, 4, 6))
    fill(s, 7)
    return s.render(0.6)


def theme_stingray():
    """Dark, brooding grunge in E minor: a slow, heavy sway with tolling bells and a crow's cry of a lead."""
    seed(36)
    s = Song(76, 8)
    prog = ["E2", "C2", "G2", "D2"]
    for bar in range(8):
        root = prog[bar % 4]
        g = guitar(power(midi(root)), s.beats(1.9), gain_drive=9.0, bright=0.6)
        for b in (0, 2):
            s.put("gtrL", g, bar, b, 0.6, pan=-0.6, send=0.3)
            s.put("gtrR", g, bar, b + 0.012, 0.6, pan=0.6, send=0.3)
        s.put("bass", bass(hz(root), s.beats(3.8), 0.7), bar, 0, 0.8)
        if bar % 2 == 0:
            s.put("bell", metal([330, 830, 1240], 2.5, [1.8, 1.0, 0.6]), bar, 0, 0.2, send=0.6)
    mel = [(4, 0, 3, "B4"), (4, 3, 1, "G4"), (5, 0, 4, "E5"), (6, 0, 3, "D5"), (6, 3, 1, "B4"), (7, 0, 4, "E5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.014, drive_=5.0), bar, b, 0.35, send=0.5)
    drum_beat(s, 8, [0, 2.5], [2], hats=0.5, hat_gain=0.12, crash_on=(0, 4))
    return s.render(0.7)


def theme_shin():
    """A dramatic, sweeping strings-and-rock theme in B minor with a soaring violin-style lead."""
    seed(37)
    s = Song(104, 8)
    prog = ["B2", "G2", "D3", "A2"]
    for bar in range(8):
        root = prog[bar % 4]
        m = midi(root)
        s.put("strings", strings([hz(m), hz(m + 7), hz(m + 12)], s.beats(4)), bar, 0, 0.3, send=0.45)
        s.put("bass", bass(hz(m - 12), s.beats(1.9)), bar, 0, 0.7)
        s.put("bass", bass(hz(m - 12), s.beats(1.9)), bar, 2, 0.6)
        if bar >= 4:
            g = guitar(power(m - 12), s.beats(1.9), gain_drive=9.0)
            for b in (0, 2):
                s.put("gtrL", g, bar, b, 0.55, pan=-0.6, send=0.2)
                s.put("gtrR", g, bar, b + 0.012, 0.55, pan=0.6, send=0.2)
    mel = [(0, 0, 2, "F#5"), (0, 2, 2, "D5"), (1, 0, 4, "B4"), (2, 0, 1, "A5"), (2, 1, 1, "F#5"), (2, 2, 2, "D5"),
           (3, 0, 4, "E5"), (4, 0, 2, "F#5"), (4, 2, 2, "B5"), (5, 0, 4, "G5"), (6, 0, 2, "A5"), (6, 2, 2, "F#5"), (7, 0, 4, "B5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.018, kind="saw", drive_=1.5), bar, b, 0.3, pan=0.2, send=0.5)
    drum_beat(s, 4, [0, 2], [2], hats=0.5, hat_gain=0.1, start=0, crash_on=(0,))
    drum_beat(s, 4, [0, 1.5, 2], [1, 3], hats=0.5, hat_gain=0.18, start=4, crash_on=(0,))
    fill(s, 7)
    return s.render(0.6)


def theme_rusty():
    """A bluesy, swaggering Texas shuffle in E: honky-tonk piano-ish organ, slide-style lead and a strutting beat."""
    seed(38)
    s = Song(104, 8, swing=0.2)
    prog = ["E2", "E2", "A2", "E2", "B2", "A2", "E2", "B2"]
    for bar in range(8):
        root = prog[bar]
        m = midi(root)
        for b in (0, 1, 2, 3):
            s.put("bass", bass(hz(m + (7 if b % 2 else 0)), s.beats(0.9)), bar, b, 0.75)
            s.put("gtr", guitar([hz(m + 12), hz(m + 19)], s.beats(0.45), gain_drive=5.0), bar, b, 0.4, pan=-0.4, send=0.15)
            s.put("gtr", guitar([hz(m + 12), hz(m + 21)], s.beats(0.45), gain_drive=5.0), bar, b + 0.5, 0.35, pan=-0.4, send=0.15)
        s.put("organ", organ([hz(m + 12), hz(m + 16), hz(m + 19)], s.beats(4)), bar, 0, 0.18, send=0.35)
    mel = [(4, 0, 1, "B4"), (4, 1, 1, "D5"), (4, 2, 2, "E5"), (5, 0, 2, "G5"), (5, 2, 2, "E5"), (6, 0, 1, "D5"),
           (6, 1, 1, "B4"), (6, 2, 2, "E5"), (7, 0, 4, "B4")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.02, drive_=4.0), bar, b, 0.35, pan=0.3, send=0.4)
    drum_beat(s, 8, [0, 2], [1, 3], hats=0.5, hat_gain=0.18, crash_on=(0, 4))
    fill(s, 7)
    return s.render(0.65)


def theme_ricky():
    """A fiery, heroic theme in A minor: taiko-style toms, a big brass line and driving rock guitar."""
    seed(39)
    s = Song(132, 8)
    prog = ["A2", "F2", "G2", "E2"]
    for bar in range(8):
        root = prog[bar % 4]
        m = midi(root)
        g = guitar(power(m), s.beats(0.45), mute=True, gain_drive=9.0)
        for b in (0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5):
            s.put("gtrL", g, bar, b, 0.5, pan=-0.6, send=0.1)
            s.put("gtrR", g, bar, b + 0.01, 0.5, pan=0.6, send=0.1)
        s.put("bass", bass(hz(m), s.beats(3.8)), bar, 0, 0.7)
        for b, f in ((0, 160), (1.5, 120), (2, 160), (3, 95)):
            s.put("tom", tom(f), bar, b, 0.45, send=0.3)
    mel = [(0, 0, 2, "E5"), (0, 2, 2, "A5"), (1, 0, 4, "C6"), (2, 0, 2, "B5"), (2, 2, 2, "G5"), (3, 0, 4, "E5"),
           (4, 0, 2, "E5"), (4, 2, 2, "A5"), (5, 0, 2, "C6"), (5, 2, 2, "D6"), (6, 0, 2, "B5"), (6, 2, 2, "G5"), (7, 0, 4, "A5")]
    for bar, b, ln, note in mel:
        s.put("brass", brass([hz(note), hz(midi(note) - 12)], s.beats(ln), 1.0), bar, b, 0.35, pan=0.15, send=0.35)
    drum_beat(s, 8, [0, 2.5], [1, 3], hats=0.5, hat_gain=0.15, crash_on=(0, 4))
    return s.render(0.6)


def theme_billion():
    """A smug, rich man's strut in C minor: a cash-register clink, fat brass and a slow, bouncing groove."""
    seed(40)
    s = Song(88, 8)
    prog = ["C2", "C2", "Ab1", "G1"]
    for bar in range(8):
        root = prog[bar % 4]
        m = midi(root)
        for b in (0, 0.75, 1.5, 2, 3):
            s.put("bass", bass(hz(m), s.beats(0.6), 0.9), bar, b, 0.85)
        s.put("brass", brass([hz(m + 24), hz(m + 27), hz(m + 31)], s.beats(1.5), 1.0), bar, 0, 0.4, send=0.3)
        s.put("brass", brass([hz(m + 24), hz(m + 27), hz(m + 31)], s.beats(0.5), 1.0), bar, 2.5, 0.35, send=0.3)
        s.put("clink", metal([2100, 3300, 4700], 0.5, [0.2, 0.15, 0.1]), bar, 3.5, 0.15, pan=0.4, send=0.3)
    mel = [(4, 0, 1, "G4"), (4, 1, 1, "C5"), (4, 2, 2, "Eb5"), (5, 0, 2, "D5"), (5, 2, 2, "C5"), (6, 0, 1, "Ab4"),
           (6, 1, 1, "C5"), (6, 2, 2, "Eb5"), (7, 0, 4, "D5")]
    for bar, b, ln, note in mel:
        s.put("trumpet", trumpet(hz(note), s.beats(ln)), bar, b, 0.35, pan=-0.2, send=0.35)
    drum_beat(s, 8, [0, 1.75, 2.5], [1, 3], hats=0.5, hat_gain=0.16, crash_on=(0, 4))
    return s.render(0.65)


def theme_flawless():
    """An elegant, arrogant theme in D: a stately string line over a tight, proud rock beat."""
    seed(41)
    s = Song(112, 8)
    prog = ["D3", "A2", "B2", "G2"]
    for bar in range(8):
        root = prog[bar % 4]
        m = midi(root)
        s.put("strings", strings([hz(m), hz(m + 4), hz(m + 7), hz(m + 12)], s.beats(4)), bar, 0, 0.3, send=0.45)
        for b in (0, 1, 2, 3):
            s.put("bass", bass(hz(m - 12), s.beats(0.9)), bar, b, 0.65)
        g = guitar(power(m - 12), s.beats(0.9), gain_drive=7.0)
        for b in (0, 2):
            s.put("gtrL", g, bar, b, 0.45, pan=-0.6, send=0.15)
            s.put("gtrR", g, bar, b + 0.012, 0.45, pan=0.6, send=0.15)
    mel = [(0, 0, 2, "F#5"), (0, 2, 1, "E5"), (0, 3, 1, "D5"), (1, 0, 4, "E5"), (2, 0, 2, "D5"), (2, 2, 1, "C#5"),
           (2, 3, 1, "B4"), (3, 0, 4, "D5"), (4, 0, 2, "A5"), (4, 2, 2, "F#5"), (5, 0, 4, "E5"), (6, 0, 2, "F#5"),
           (6, 2, 2, "G5"), (7, 0, 4, "A5")]
    for bar, b, ln, note in mel:
        s.put("lead", lead(hz(note), s.beats(ln), 0.008, kind="tri", drive_=1.2), bar, b, 0.35, pan=0.2, send=0.45)
    drum_beat(s, 8, [0, 2], [1, 3], hats=0.5, hat_gain=0.15, crash_on=(0, 4))
    return s.render(0.65)


def theme_yokohama():
    """A huge, slow ceremonial march in D: a giant drum on every step, gongs and a low brass call."""
    seed(42)
    s = Song(70, 8)
    for bar in range(8):
        s.put("timp", timpani(hz("D2")), bar, 0, 1.0, send=0.4)
        s.put("timp", timpani(hz("D2")), bar, 2, 0.7, send=0.4)
        s.put("tom", tom(70), bar, 1, 0.5, send=0.3)
        s.put("tom", tom(70), bar, 3, 0.5, send=0.3)
        s.put("bass", bass(hz("D1"), s.beats(3.8), 0.6), bar, 0, 0.7)
        if bar % 2 == 0:
            s.put("gong", metal([110, 237, 391, 523], 4.0, [3.0, 2.2, 1.6, 1.0], [1.0, 0.7, 0.5, 0.3]), bar, 0, 0.3, send=0.5)
    call = [(0, 0, 2, "D3"), (0, 2, 2, "A3"), (1, 0, 4, "G3"), (2, 0, 2, "F3"), (2, 2, 2, "E3"), (3, 0, 4, "D3")]
    for start in (0, 4):
        for bo, b, ln, note in call:
            s.put("brass", brass([hz(note), hz(midi(note) + 7)], s.beats(ln), 0.7), start + bo, b, 0.45, send=0.4)
    return s.render(0.75)


def theme_sheik():
    """A menacing march in D Phrygian: a reedy lead over a stomping beat and a droning bass."""
    seed(43)
    s = Song(100, 8)
    for bar in range(8):
        for b in (0, 1, 2, 3):
            s.put("kick", kick(1.2), bar, b, 0.75)
        for b in (1, 3):
            s.put("snare", snare(200, 1.0, 0.1), bar, b, 0.5, send=0.15)
        s.put("bass", bass(hz("D2"), s.beats(3.8), 0.7), bar, 0, 0.8)
        root = ["D3", "Eb3", "D3", "C3"][bar % 4]
        s.put("organ", organ([hz(root), hz(midi(root) + 7)], s.beats(4)), bar, 0, 0.2, send=0.35)
    mel = ["D5", "Eb5", "F#5", "G5", "F#5", "Eb5", "D5", "C5", "D5", "Eb5", "G5", "A5", "G5", "F#5", "Eb5", "D5"]
    for i, note in enumerate(mel):
        s.put("lead", lead(hz(note), s.beats(1), 0.02, kind="square", drive_=2.0), i // 4 + 4 * (i // 16), i % 4, 0.3,
              pan=0.2, send=0.35)
    for i, note in enumerate(mel):
        s.put("lead", lead(hz(note), s.beats(1), 0.02, kind="square", drive_=2.0), 4 + i // 4, i % 4, 0.3, pan=0.2, send=0.35)
    return s.render(0.65)


# --- Tag partners, tag teams and stables (scripts/tag_teams.gd) ---

def _band(seed_n, bpm, prog, riff_beats=(0, 0.5, 1, 1.5, 2, 2.5, 3, 3.5), melody=(), lead_kind="saw",
          kicks=(0, 2), snares=(1, 3), hats=0.5, brass_hits=(), organ_pad=False, swing=0.0, room=0.6,
          melody_start=4, bars=8, mute_off=True):
    """A rock band loop: a power-chord riff on `prog` (one root per bar),
    bass, drums, and a lead line (bar, beat, beats, note) over the second half."""
    seed(seed_n)
    s = Song(bpm, bars, swing=swing)
    for bar in range(bars):
        m = midi(prog[bar % len(prog)])
        for b in riff_beats:
            s.put("gtrL", guitar(power(m), s.beats(0.45), mute=mute_off and b % 1 == 0.5), bar, b, 0.6, pan=-0.55, send=0.1)
            s.put("gtrR", guitar(power(m), s.beats(0.45), mute=mute_off and b % 1 == 0.5), bar, b + 0.01, 0.55, pan=0.55, send=0.1)
        s.put("bass", bass(hz(m - 12), s.beats(1.9), 0.8), bar, 0, 0.7)
        s.put("bass", bass(hz(m - 12), s.beats(1.9), 0.8), bar, 2, 0.6)
        if organ_pad:
            s.put("organ", organ([hz(m + 12), hz(m + 19)], s.beats(4)), bar, 0, 0.18, send=0.35)
        for b in brass_hits:
            s.put("brass", brass([hz(m + 12), hz(m + 19), hz(m + 24)], s.beats(0.5), 1.1), bar, b, 0.4, send=0.3)
    drum_beat(s, bars, list(kicks), list(snares), hats=hats, hat_gain=0.2, crash_on=(0, 4))
    for bar, beat, ln, note in melody:
        s.put("lead", lead(hz(note), s.beats(ln), 0.008, kind=lead_kind), melody_start + bar, beat, 0.32, pan=0.15, send=0.35)
    return s.render(room)


def theme_marty():
    """Bright, cocky 80s hair-metal: a fast gallop and a screaming lead."""
    return _band(51, 150, ["E2", "E2", "C2", "D2"], melody=[(0, 0, 1, "B4"), (0, 1, 1, "E5"), (0, 2, 2, "G5"),
                 (1, 0, 2, "F#5"), (1, 2, 2, "E5"), (2, 0, 1, "C5"), (2, 1, 1, "E5"), (2, 2, 2, "G5"), (3, 0, 4, "F#5")])


def theme_anvil():
    """A thick, stomping mid-tempo riff with a big cowbell-ish clank."""
    return _band(52, 104, ["A1", "A1", "G1", "C2"], riff_beats=(0, 0.75, 1.5, 2, 3), kicks=(0, 0.75, 2, 2.75),
                 brass_hits=(3.5,), melody=[(0, 0, 2, "A3"), (0, 2, 2, "C4"), (1, 0, 4, "D4"), (2, 0, 2, "E4"), (3, 0, 4, "A3")])


def theme_owen():
    """Quick, bright, show-off rock in D with brass on top."""
    return _band(53, 140, ["D2", "B1", "G1", "A1"], brass_hits=(0, 2.5), melody=[(0, 0, 1, "F#5"), (0, 1, 1, "A5"),
                 (0, 2, 2, "D6"), (1, 0, 2, "B5"), (1, 2, 2, "A5"), (2, 0, 2, "G5"), (2, 2, 2, "B5"), (3, 0, 4, "A5")], lead_kind="square")


def theme_bulldog():
    """A proud, marching anthem: brass fanfare over a stomping beat."""
    return _band(54, 112, ["C2", "F2", "G2", "C2"], riff_beats=(0, 1, 2, 3), kicks=(0, 1, 2, 3), snares=(1, 3),
                 brass_hits=(0, 2), organ_pad=True, mute_off=False,
                 melody=[(0, 0, 2, "G4"), (0, 2, 2, "C5"), (1, 0, 3, "A4"), (1, 3, 1, "C5"), (2, 0, 2, "D5"),
                         (2, 2, 2, "B4"), (3, 0, 4, "C5")])


def _funk(seed_n, bpm, roots, stab_beats, melody, kind="square"):
    """A bouncy funk-pop loop: 808 bass, stabs, claps, and a hook."""
    seed(seed_n)
    s = Song(bpm, 8, swing=0.15)
    for bar in range(8):
        root = roots[bar % len(roots)]
        s.put("808", sub808(hz(root), s.beats(1.5)), bar, 0, 0.9)
        s.put("808", sub808(hz(root), s.beats(0.75)), bar, 2.5, 0.8)
        f = hz(midi(root) + 24)
        for b in stab_beats:
            s.put("stab", brass([f, f * 2 ** (4 / 12), f * 2 ** (7 / 12)], s.beats(0.3), 1.2) * 0.8, bar, b, 0.5, pan=0.25, send=0.2)
    drum_beat(s, 8, [0, 1.5, 2.5], [1, 3], hats=0.25, hat_gain=0.18, crash_on=(0,), snare_sound=mix(snare(220), clap()))
    for bar, beat, ln, note in melody:
        s.put("lead", lead(hz(note), s.beats(ln), 0.01, kind=kind, drive_=2.0), 4 + bar, beat, 0.3, pan=-0.15, send=0.3)
    return s.render(0.5)


def theme_kojo():
    """A sunny, bouncing island-pop groove with steel-drum-ish plucks."""
    return _funk(55, 108, ["G1", "C2", "D2", "G1"], (0.5, 1.5, 2.5, 3.5),
                 [(0, 0, 1, "B4"), (0, 1, 1, "D5"), (0, 2, 2, "G5"), (1, 0, 2, "E5"), (1, 2, 2, "D5"), (2, 0, 4, "C5"), (3, 0, 4, "B4")])


def theme_bigeli():
    """A big, brassy gospel-funk strut."""
    return _funk(56, 96, ["Bb1", "Eb2", "F2", "Bb1"], (0, 1, 2.5),
                 [(0, 0, 2, "F4"), (0, 2, 2, "Bb4"), (1, 0, 4, "D5"), (2, 0, 2, "C5"), (2, 2, 2, "Bb4"), (3, 0, 4, "F4")], kind="saw")


def theme_xander():
    """Chiptune-flavored funk: square-wave arps over the beat."""
    return _funk(57, 116, ["A1", "F1", "C2", "G1"], (0.5, 2, 3.5),
                 [(0, 0, 0.5, "A5"), (0, 0.5, 0.5, "C6"), (0, 1, 0.5, "E6"), (0, 1.5, 0.5, "C6"), (0, 2, 2, "A5"),
                  (1, 0, 0.5, "F5"), (1, 0.5, 0.5, "A5"), (1, 1, 0.5, "C6"), (1, 2, 2, "A5"), (2, 0, 4, "E5"), (3, 0, 4, "G5")])


def theme_team_mega_powers():
    """Two big themes in one: arena rock with a regal brass fanfare on top."""
    return _band(61, 128, ["E2", "A2", "B2", "E2"], brass_hits=(0, 3), melody=[(0, 0, 2, "E5"), (0, 2, 2, "G#5"),
                 (1, 0, 2, "A5"), (1, 2, 2, "B5"), (2, 0, 3, "C#6"), (2, 3, 1, "B5"), (3, 0, 4, "E5")], lead_kind="square")


def theme_team_rock_n_sock():
    """Heavy hip-hop rock that falls into a clanking, off-kilter grind."""
    seed(62)
    s = Song(92, 8)
    for bar in range(8):
        root = ["D1", "D1", "F1", "C1"][bar % 4]
        s.put("808", sub808(hz(root), s.beats(1.5)), bar, 0, 0.9)
        m = midi(root) + 12
        for b in (0, 0.75, 1.5, 3):
            s.put("gtr", guitar(power(m), s.beats(0.6)), bar, b, 0.6, pan=-0.4, send=0.1)
        if bar >= 4:
            s.put("metal", metal([310, 470, 740], 0.6, [0.4, 0.3, 0.2]), bar, 2.5, 0.35, pan=0.4, send=0.3)
    drum_beat(s, 8, [0, 1.75, 2.5], [1, 3], hats=0.5, hat_gain=0.2, crash_on=(0, 4), snare_sound=mix(snare(200), clap()))
    return s.render(0.55)


def theme_team_rockers():
    """Fast, flashy 80s glam rock with a twin-guitar hook."""
    return _band(63, 156, ["A2", "F2", "G2", "E2"], melody=[(0, 0, 1, "E5"), (0, 1, 1, "A5"), (0, 2, 1, "C6"),
                 (0, 3, 1, "B5"), (1, 0, 2, "A5"), (1, 2, 2, "G5"), (2, 0, 2, "F5"), (2, 2, 2, "A5"), (3, 0, 4, "G#5")])


def theme_team_hart_foundation():
    """A crisp, heroic, driving rock anthem in A with brass stabs."""
    return _band(64, 136, ["A2", "D2", "E2", "A2"], brass_hits=(0, 2.5), melody=[(0, 0, 2, "A4"), (0, 2, 2, "C#5"),
                 (1, 0, 2, "D5"), (1, 2, 2, "E5"), (2, 0, 3, "F#5"), (2, 3, 1, "E5"), (3, 0, 4, "A5")])


def theme_team_degeneration():
    """A loud, sneering hard-rock riff with a shouty brass hit."""
    return _band(65, 118, ["E1", "E1", "G1", "A1"], riff_beats=(0, 0.5, 1.5, 2, 2.5, 3.5), kicks=(0, 0.5, 2, 2.5),
                 brass_hits=(3,), melody=[(0, 0, 1, "E4"), (0, 1, 1, "G4"), (0, 2, 2, "A4"), (1, 0, 2, "B4"),
                 (1, 2, 2, "A4"), (2, 0, 4, "G4"), (3, 0, 4, "E4")])


def theme_team_new_day():
    """A big, bright gospel-pop clap-along."""
    return _funk(66, 100, ["C2", "F2", "A1", "G1"], (0, 1, 2, 3),
                 [(0, 0, 2, "E5"), (0, 2, 2, "G5"), (1, 0, 4, "A5"), (2, 0, 2, "G5"), (2, 2, 2, "E5"), (3, 0, 4, "C5")], kind="saw")


def theme_stable_evolution():
    """A slow, heavy, menacing rock march: the whole group at once."""
    return _band(71, 96, ["D1", "D1", "F1", "C1"], riff_beats=(0, 1, 1.5, 3), kicks=(0, 1.5, 2), organ_pad=True,
                 melody=[(0, 0, 4, "D4"), (1, 0, 2, "F4"), (1, 2, 2, "E4"), (2, 0, 4, "C4"), (3, 0, 4, "D4")])


def theme_stable_corporation():
    """A self-important stomp: organ, brass and a cold drum machine."""
    return _band(72, 100, ["C2", "C2", "Ab1", "G1"], riff_beats=(0, 2), kicks=(0, 1, 2, 3), brass_hits=(0, 1.5),
                 organ_pad=True, mute_off=False,
                 melody=[(0, 0, 2, "C5"), (0, 2, 2, "Eb5"), (1, 0, 4, "G5"), (2, 0, 2, "Ab5"), (2, 2, 2, "G5"), (3, 0, 4, "C5")])


def theme_stable_nwo():
    """A slow, sleazy, half-time rock groove: too cool to hurry."""
    return _band(73, 84, ["E1", "E1", "D1", "E1"], riff_beats=(0, 1.5, 2.5), kicks=(0, 2.5), snares=(2,), hats=1.0,
                 melody=[(0, 0, 4, "E4"), (1, 0, 2, "G4"), (1, 2, 2, "A4"), (2, 0, 4, "G4"), (3, 0, 4, "E4")], lead_kind="square")


def theme_stable_heenan_family():
    """A smug, grand ballroom fanfare on brass and organ."""
    return _band(74, 112, ["F2", "Bb1", "C2", "F2"], riff_beats=(0, 2), brass_hits=(0, 1, 2, 3), organ_pad=True,
                 mute_off=False, melody=[(0, 0, 2, "F5"), (0, 2, 2, "A5"), (1, 0, 2, "Bb5"), (1, 2, 2, "D6"),
                 (2, 0, 4, "C6"), (3, 0, 4, "F5")])


def main():
    import sys
    songs = {"theme_hank": theme_hank, "theme_duke": theme_duke, "theme_rayo": theme_rayo,
             "theme_boulder": theme_boulder, "theme_colossus": theme_colossus, "theme_clover": theme_clover,
             "theme_silas": theme_silas, "theme_clint": theme_clint, "theme_digger": theme_digger,
             "theme_rex": theme_rex, "theme_jacques": theme_jacques, "theme_mangler": theme_mangler,
             "theme_santos": theme_santos, "theme_hustle": theme_hustle, "theme_ronan": theme_ronan,
             "theme_hayden": theme_hayden, "theme_mcmann": theme_mcmann, "theme_shay": theme_shay,
             "theme_brent": theme_brent, "theme_johnny": theme_johnny,
             "theme_spike": theme_spike, "theme_bjorn": theme_bjorn, "theme_creeper": theme_creeper,
             "theme_sarge": theme_sarge, "theme_vance": theme_vance, "theme_wildfire": theme_wildfire,
             "theme_hunter": theme_hunter, "theme_glitter": theme_glitter,
             "theme_inferno": theme_inferno, "theme_bastion": theme_bastion, "theme_kirk": theme_kirk,
             "theme_jace": theme_jace, "theme_mack": theme_mack, "theme_goldbrick": theme_goldbrick,
             "theme_stingray": theme_stingray, "theme_shin": theme_shin,
             "theme_rusty": theme_rusty, "theme_ricky": theme_ricky, "theme_billion": theme_billion,
             "theme_flawless": theme_flawless, "theme_yokohama": theme_yokohama, "theme_sheik": theme_sheik,
             "theme_marty": theme_marty, "theme_anvil": theme_anvil, "theme_owen": theme_owen,
             "theme_bulldog": theme_bulldog, "theme_kojo": theme_kojo, "theme_bigeli": theme_bigeli,
             "theme_xander": theme_xander,
             "theme_team_mega_powers": theme_team_mega_powers, "theme_team_rock_n_sock": theme_team_rock_n_sock,
             "theme_team_rockers": theme_team_rockers, "theme_team_hart_foundation": theme_team_hart_foundation,
             "theme_team_degeneration": theme_team_degeneration, "theme_team_new_day": theme_team_new_day,
             "theme_stable_evolution": theme_stable_evolution, "theme_stable_corporation": theme_stable_corporation,
             "theme_stable_nwo": theme_stable_nwo, "theme_stable_heenan_family": theme_stable_heenan_family,
             "theme_menu": theme_menu}
    only = sys.argv[1:]
    for name, fn in songs.items():
        if only and name not in only:
            continue
        write_ogg(f"music/{name}.ogg", fn(), -1.0, quality=4)
        print(name)


if __name__ == "__main__":
    main()
