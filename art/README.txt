Placeholder pixel art (made by tools/gen_sprites.py). Swap in your own!

wrestler_p1.png / wrestler_p2.png
  191 frames, each 48x48 pixels, in a grid 16 across (left to right, then down),
  facing RIGHT, feet on the bottom row.
  Frame order:
    0 idle       1 walk A      2 walk B     3 run        4 in the air
    5 jab        6 lariat      7 uppercut   8 dropkick   9 elbow drop
   10 grab/hold 11 hurt       12 shield    13 dizzy     14 rising knee
   15 bouncing off the canvas  16 lying face up  17 lying face down  18 getting up
  (For 15 to 17 the HEAD points right, the way the wrestler "faces".)
   Throwing: 19 clinch  20 suplex lift  21 bridge  22 press overhead
             23 press toss  24 headlock  25 DDT fall back  26 hip toss  27 whip
   28 being thrown (stiff and straight; the game spins it)
   Directional moves: 29 big boot  30 headbutt  31 leg sweep  32 stomp  33 leg drop
   Items: 34 chair swing  35 climbing a ladder  36 chair windup  37 chair follow-through
   38 taunt
   Movement: 39-46 walk cycle (8 frames)  47-52 run cycle (6)  53 idle breathing
             54 crouch (landing)  55 jump rising  56 top of the jump  57 falling
             58 tuck (double-jump flip; the game spins it)
   Windups (held before the hit comes out): 59 jab  60 lariat  61 uppercut
             62 big boot  63 headbutt  64 leg sweep  65 spear  66 stomp  67 grab
             68 elbow drop  69 dropkick  70 leg drop
   Finishers: 71 hanging from a rope (straight, the game swings it)  72 the same, kicking
             73 doubled over  74 flying splash (belly down, head right)  75 hand signs
             76 double biceps  77 pointing  78 pointing at the sky  79 crouched on the top rope
             80 powering up  81 holding someone across the chest  82 one knee, slammed down
   Legends: 83 choke lift  84 "shhh"  85 sat down hard (stunner)  86 reaching back over the shoulder
             87 toast (with cans, if the look has them)  88 sitting up from flat  89 throat slash
             90 kneeling upright  91 kneeling over someone (laying a snake, if they have one)
             92 holding something out (a snake)  93 jig  94 figure four  95 hand wave
             96 sharpshooter  97 claw (with a sock)  98 power walk  99 one knee up (backbreaker)
             100 playing a guitar  101 guitar wound up  102 guitar smashed (if they have one)
   In-betweens: 103 jab coming back  104 lariat swinging through  105 lariat follow-through
             106 lariat settling  107 uppercut rising  108 uppercut coming down  109 boot coming down
             110 headbutt coming back  111 missed grab  112 hurt, doubled over  113 staggering back
             114 pushing up off the mat  115 hands and knees  116 hands on knees, nearly up
   Fighting styles (WrestlerView.STYLES), each stance then its breathing frame:
             117/118 brawler  119/120 giant  121/122 boxer  123/124 showman  125/126 low crouch
             127/128 deadman  129-134 strut walk  135-140 lumbering walk  141-146 head-down charge
             147 chop windup  148 chop  149 chop follow-through  150 double axe handle up  151 brought down
             152 haymaker cocked  153 haymaker  154 superkick chambered  155 superkick  156 boxer's jab
             157 kip-up, legs over the head  158 kip-up, springing up
   More legends: 159 eating worms (if the look has them)  160 spitting water  161 sledgehammer wound up
             162 sledgehammer swung (if the look has one)  163 salute
   Archetypes' own moves: 164 spinning heel kick windup  165 spinning heel kick
             166 flying knee  167 crossbody  168 headfirst dive  169 flying forearm
             170 European uppercut  171 drop toe hold  172 full nelson  173 discus lariat windup
             174 headbutt, hands on their head  175 headbutt  176 forearm cocked  177 forearm smash
             178 shoulder tackle  179 overhand chop raised  180 overhand chop
   Pins: 181 pinned, near leg hooked up  182 the cover: kneeling across them, hooking the leg
             (drawn facing their legs)  183 rolled up in a cradle  184 kneeling on them for the cradle
   Rope crawl (in a submission, head toward the ropes): 185 face down, near arm reaching
             186 dragging up to it  187 far arm reaching  188 face up, reaching back over the head
             189 heaving along on the back  190 kneeling, one hand reaching out
   (1 and 2, the old walk frames, and 3/4, the old run and air frames, are
   no longer used but stay so the numbering doesn't shift.)
  Keep the same size and order and the game picks them up automatically.
  To add more frames (a separate suplex pose, say), add them at the end and
  add a name to the Frame list in scripts/wrestler_view.gd.

commentator_a.png / commentator_b.png
  The two commentators at the front announce table (made by tools/gen_story.py).
  Same layout as the wrestlers, except frames 1-3 are theirs: sitting at the
  desk, sitting and pointing, and standing with both arms up.

wrestler_bag.png
  The Training mode punching bag. Same 117-frame layout as the wrestlers.

item_chair.png / item_table.png / item_ladder.png
  Two frames each: in one piece, then broken (a bent chair, a snapped table).
  Drawn at the same pixel scale as the wrestlers.

crowd.png
  A strip of fans that gets repeated to fill the stands.

poses.json / looks.json
  Written by tools/gen_sprites.py: every pose's joint positions, and every
  sheet's colors and look. scripts/sprite_maker.gd draws sheets in the game
  from them (Create a Wrestler). If you draw your own art for a built-in
  wrestler, it's used as is unless their look is edited in the game.

When you import new PNGs, Godot keeps them pixel-crisp because the sprites
use "Nearest" filtering.
