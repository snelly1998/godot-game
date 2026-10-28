Sounds for the game. All of it was generated from scratch by the scripts in
tools/audio/ (see the Sound section of the main README):

  sfx/    hits, whooshes, slams, ropes, chairs, tables, KOs, bell, menu blips  (tools/audio/sfx.py)
  crowd/  arena crowd loops and reactions                                     (tools/audio/crowd.py)
  voice/  the ring announcer                                                  (tools/audio/voice.py)
  music/  entrance themes and the menu theme                                  (tools/audio/music.py)

The bumps (slam, slam_small, land) and the ring bell are real recordings made
in a wrestling ring, cut by tools/audio/ring_recordings.py; see CREDITS.txt.
The announcer's voice comes from Kokoro (an Apache 2.0 licensed text-to-speech
model). Everything else is synthesized.

To swap a sound for your own, save it over the file with the same name.
Names ending in _1, _2, _3 are variants that get picked at random.
