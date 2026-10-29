Sounds for the game. All of it was generated from scratch by the scripts in
tools/audio/ (see the Sound section of the main README):

  sfx/    hits, whooshes, slams, ropes, chairs, tables, KOs, bell, menu blips  (tools/audio/sfx.py)
  crowd/  arena crowd loops and reactions                                     (tools/audio/crowd.py)
  voice/  the ring announcer                                                  (tools/audio/voice.py)
  music/  entrance themes and the menu theme                                  (tools/audio/music.py)

The bumps (slam, slam_small, land, mat) and the tune-up stomps (tune_up) and the ring bell are real recordings made
in a wrestling ring, cut by tools/audio/ring_recordings.py; see CREDITS.txt.
The announcer's voice comes from Kokoro (an Apache 2.0 licensed text-to-speech
model). Everything else is synthesized.

To swap a sound for your own, save it over the file with the same name.
Names ending in _1, _2, _3 are variants that get picked at random.

The mat: mat_1, _2... are a body hitting the canvas. When there are any, every
slam uses them (loud for big slams, softer for small bumps). tune_up_1, _2...
are the stomps and slaps on the mat before a finisher. To use a sound you
downloaded, save it here as mat_1.wav (or .ogg / .mp3), mat_2..., or
tune_up_1... and delete the old ones with that name.
