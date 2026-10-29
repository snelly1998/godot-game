"""The ring announcer. Writes audio/voice/*.ogg.

The lines are spoken by Kokoro, an open text-to-speech model (Apache 2.0,
https://github.com/thewh1teagle/kokoro-onnx), then run through a "big arena
PA" chain: EQ, compression, a slapback echo off the far wall and reverb.

You only need this if you want new lines (the .ogg files are in the repo):
    pip install kokoro-onnx soundfile scipy
    download kokoro-v1.0.onnx and voices-v1.0.bin from the kokoro-onnx
    releases page into tools/audio/models/ (or pass --models DIR)
    python3 tools/audio/voice.py
"""

import argparse
import os

import numpy as np
from scipy import signal

from dsp import *  # noqa: F401,F403

VOICE = "am_michael"

# id -> (text, speed). Slower = more drawn out and dramatic.
LINES = {
    "three": ("Three!", 0.85),
    "two": ("Two!", 0.85),
    "one": ("One!", 0.85),
    "go": ("Go!", 0.8),
    "choose": ("Choose your wrestler!", 0.9),
    "training": ("Training mode. Show that bag who's boss!", 0.95),
    "name_hank": ("Hurricane... Hank!", 0.75),
    "name_duke": ("Dazzlin'... Duke!", 0.75),
    "name_rayo": ("El... Rayo!", 0.72),
    "name_boulder": ("The... Boulder!", 0.72),
    "name_colossus": ("The... Colossus!", 0.72),
    "name_clover": ("Wee... Clover!", 0.75),
    "name_silas": ("Silas... the Serpent!", 0.75),
    "name_clint": ("Ice Cold... Clint!", 0.75),
    "name_digger": ("The... Gravedigger!", 0.7),
    "name_rex": ("Dandy... Rex... Royal! Woooo!", 0.78),
    "name_jacques": ("Jacques... the Giant!", 0.72),
    "name_mangler": ("The... Mangler!", 0.72),
    "name_santos": ("Switchblade... Santos!", 0.75),
    "name_hustle": ("Big Jon... Hustle!", 0.75),
    "name_ronan": ("Ronan... the Ruler!", 0.72),
    "name_hayden": ("Heartthrob... Hayden!", 0.75),
    "name_mcmann": ("Mister... McMann!", 0.75),
    "name_shay": ("Shay... McMann!", 0.75),
    "name_brent": ("Brent... Hartley!", 0.75),
    "name_johnny": ("Jukebox... Johnny!", 0.75),
    "name_spike": ("Second City... Spike!", 0.75),
    "name_bjorn": ("Byorn... the Beast!", 0.72),  # Spelled the way it sounds.
    "name_creeper": ("The... Creeper!", 0.7),
    "name_sarge": ("Sergeant... Smash!", 0.75),
    "name_vance": ("Vance... the Viper!", 0.75),
    "name_wildfire": ("The Wildfire... Warrior!", 0.75),
    "name_hunter": ("Hunter... Kingsley!", 0.75),
    "name_glitter": ("Glitter... dust!", 0.72),
    "name_inferno": ("In... ferno!", 0.7),
    "name_bastion": ("Bastion... the Animal!", 0.72),
    "name_kirk": ("Kirk... Angler!", 0.75),
    "name_jace": ("Jace... Harding!", 0.75),
    "name_mack": ("Mack... Harding!", 0.75),
    "name_goldbrick": ("Gold... brick!", 0.72),
    "name_stingray": ("Sting... ray!", 0.72),
    "name_shin": ("Shin... Nakamachi!", 0.75),
    "name_rusty": ("Rusty... Rhoades!", 0.75),
    "name_ricky": ("Ricky... Riverboat!", 0.75),
    "name_billion": ("The Billion... Dollar Man!", 0.75),
    "name_flawless": ("Mister... Flawless!", 0.75),
    "name_yokohama": ("Yoko... hama!", 0.7),
    "name_sheik": ("The Steel... Sheik!", 0.72),
    "name_marty": ("Marty... Jett!", 0.75),
    "name_anvil": ("The... Anvil!", 0.75),
    "name_owen": ("Owen... Hartley!", 0.75),
    "name_bulldog": ("Bulldog... Davies!", 0.75),
    "name_kojo": ("Kojo... Kingstown!", 0.75),
    "name_bigeli": ("Big... Eli!", 0.72),
    "name_xander": ("Xander... Woodley!", 0.75),
    "versus": ("Versus!", 0.8),
    "ko_1": ("Knockout!", 0.85),
    "ko_2": ("Outta here!", 0.85),
    "ko_3": ("Goodbye!", 0.8),
    "ko_4": ("Sent to the cheap seats!", 0.9),
    "last_stock": ("One fall left!", 0.85),
    "game": ("That's the match!", 0.85),
    "winner": ("And your winner...", 0.8),
    "slam_1": ("What a slam!", 0.85),
    "slam_2": ("Oh my!", 0.8),
    "slam_3": ("Lights out!", 0.85),
    "table": ("Through the table!", 0.85),
    "high_flyer": ("High flyer!", 0.85),
    "timber": ("Timber!", 0.8),
    "chair": ("Steel chair!", 0.85),
    "shield_break": ("Shield's broken!", 0.85),
    "comeback": ("The crowd is on its feet!", 0.9),
    "combo": ("What a combo!", 0.9),
    # For the meter / signature / finisher update.
    "meter_full": ("It's time!", 0.8),
    "signature": ("The signature! The finisher is ready!", 0.9),
    "finisher": ("Here it comes!", 0.85),
    "finisher_hit": ("What a finisher!", 0.85),
    # Pins and submissions.
    "cover": ("The cover!", 0.85),
    "kick_out": ("Kicked out!", 0.85),
    "submission": ("Submission hold! Will they tap?", 0.9),
    "tapped": ("They tapped out!", 0.85),
    "reversal": ("Reversal!", 0.85),
}


def pa_chain(x, sr_in):
    # Resample to the project rate.
    x = signal.resample_poly(x, SR, sr_in)
    x = x / (np.abs(x).max() + 1e-9)
    x = highpass(x, 140, 2)
    x = eq_peak(x, 250, -3, 1.0)   # less boxiness
    x = eq_peak(x, 3200, 5, 0.9)   # presence: cuts through a crowd
    x = eq_peak(x, 120, 3, 1.0)    # a little chest
    x = compress(x, 0.25, 5.0, 0.002, 0.12)
    x = drive(x * 1.6, 1.3)        # a PA pushed hard
    x = normalize(x, -1)
    # Big room: slapback off the far wall, then a long reverb.
    seed(77)
    ir = make_ir(2.6, 0.75, damp=3500, predelay=0.03)
    slap = np.concatenate([np.zeros(secs(0.14)), lowpass(x, 2500) * 0.22])
    y = mix(x, slap)
    y = reverb(y, ir, wet=0.28, dry=1.0)
    return fade(np.concatenate([np.zeros(secs(0.01)), y]), 0, 0.3)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--models", default=os.path.join(os.path.dirname(__file__), "models"))
    ap.add_argument("--only", nargs="*")
    args = ap.parse_args()
    from kokoro_onnx import Kokoro
    k = Kokoro(os.path.join(args.models, "kokoro-v1.0.onnx"), os.path.join(args.models, "voices-v1.0.bin"))
    for line_id, (text, speed) in LINES.items():
        if args.only and line_id not in args.only:
            continue
        samples, sr = k.create(text, voice=VOICE, speed=speed, lang="en-us")
        write_ogg(f"voice/{line_id}.ogg", pa_chain(np.asarray(samples, dtype=float), sr), -1, quality=4)
        print(line_id)


if __name__ == "__main__":
    main()
