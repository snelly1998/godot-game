Sounds for the game (see the Sound section of the main README):

  sfx/    hits, chops, whooshes, bumps, ropes, chairs, tables, ladders, KOs, the ring bell
          (real recordings, tools/audio/ring_audio.py) and menu blips (tools/audio/sfx.py)
  crowd/  the arena crowd: loops and reactions (real recordings, tools/audio/ring_audio.py)
  voice/  the ring announcer                                     (tools/audio/voice.py)
  music/  entrance themes and the menu theme                     (tools/audio/music.py)

Where every recording comes from, and the one credit that's required, is in
CREDITS.txt. The announcer's voice comes from Kokoro (an Apache 2.0 licensed
text-to-speech model); the music is synthesized.

To swap a sound for your own, save it over the file with the same name.
Names ending in _1, _2, _3 are variants that get picked at random.
