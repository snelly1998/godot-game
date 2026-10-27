Placeholder pixel art (made by tools/gen_sprites.py). Swap in your own!

wrestler_p1.png / wrestler_p2.png
  One row of 36 frames, each 48x48 pixels, facing RIGHT, feet on the bottom row.
  Frame order (left to right):
    0 idle       1 walk A      2 walk B     3 run        4 in the air
    5 jab        6 lariat      7 uppercut   8 dropkick   9 elbow drop
   10 grab/hold 11 hurt       12 shield    13 dizzy     14 rising knee
   15 bouncing off the canvas  16 lying face up  17 lying face down  18 getting up
  (For 15 to 17 the HEAD points right, the way the wrestler "faces".)
   Throwing: 19 clinch  20 suplex lift  21 bridge  22 press overhead
             23 press toss  24 headlock  25 DDT fall back  26 hip toss  27 whip
   28 being thrown (stiff and straight; the game spins it)
   Directional moves: 29 big boot  30 headbutt  31 leg sweep  32 stomp  33 leg drop
   Items: 34 chair swing  35 climbing a ladder
  Keep the same size and order and the game picks them up automatically.
  To add more frames (a separate suplex pose, say), add them at the end and
  add a name to the Frame list in scripts/wrestler_view.gd.

wrestler_bag.png
  The Training mode punching bag. Same 36-frame layout as the wrestlers.

item_chair.png / item_table.png / item_ladder.png
  Two frames each: in one piece, then broken (a bent chair, a snapped table).
  Drawn at the same pixel scale as the wrestlers.

crowd.png
  A strip of fans that gets repeated to fill the stands.

When you import new PNGs, Godot keeps them pixel-crisp because the sprites
use "Nearest" filtering.
