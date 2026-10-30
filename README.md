# Wrestling Platform Fighter HD-2D (Godot 4 starter)

A Smash Bros-style platform fighter with pro wrestling moves, for up to four
players (two on one keyboard, or four controllers), or one player against the computer. Pixel-art wrestlers fight in a 3D arena
with lighting, a crowd and a TV-style camera (the "HD-2D" look), and you can
walk around the whole ring, like the console wrestling games.

## Open it
1. Install Godot 4.3 or newer (the standard version, not .NET): https://godotengine.org/download
2. Open Godot, click **Import**, and pick the `project.godot` file in this folder.
3. Press **F5** (or the ▶ Play button) to run.

It uses the **Forward+** renderer, which needs a graphics card that supports
Vulkan (almost any PC from the last ~8 years). That's what gives you the soft
depth-of-field blur on the crowd and the foreground ropes. If Godot complains,
switch to **Compatibility** in the top-right corner of the editor: everything
still works, just without the blur.

### Steam Deck
See [docs/steam_deck.md](docs/steam_deck.md): export with the **Steam Deck
(Linux)** preset from `export_presets.example.cfg`, then **Add to Steam** in
Desktop Mode.

## Modes
The game opens on a menu. Use the mouse, the arrow keys and Enter, or a
controller (stick/d-pad to move, **A** to pick, **B** to go back).

- **Story:** see "Story mode" below.
- **Career:** see "Career" below.
- **Training:** you against a punching bag. It never fights back, never runs
  out of stocks and gets back up after every pin or submission. The screen shows your
  current combo (hits in a row before the bag recovers), the damage it did and
  your best combo. Press **R** / **Start** to reset the bag to 0%.
- **Vs:** set each player slot to **Human**, **CPU Easy**, **CPU Normal** or
  **CPU Hard** and press **FIGHT!**. Every match is one fall: get pinned or
  tap out and you're done (for more than one fall, play an **Iron Man**). Two
  CPUs can fight each other too.
  - Easy CPUs think slowly, make lots of mistakes, barely shield or mash, and
    often back off between attacks instead of swinging again.
  - Normal CPUs shield sometimes, mash out of grabs and use the rising knee to get back.
  - Hard CPUs react fast, shield often, parry now and then, mash hard and save the hip toss for when you're at a high %.
- **Tournament:** see "Tournament" below.

## Career
Make your own wrestler in **Create a Wrestler**, then pick them on the Career
screen (it has a **Create a Wrestler** button too, which comes straight
back). Pick how good your opponents are (**Easy**, **Normal** or **Hard**).

The roster is split between two brands, **Monday Mayhem** and **Friday Fury**. Every
month there's one match on your brand's weekly show, then that month's big
show (both brands). Play a match (**FIGHT!**) or **Sim it**: a simmed
result comes from your popularity, the difficulty and who's in it. Win or
lose, the career moves on, and after December a new year starts. A career
starts in **May**, so the Massive Show comes at the end of your first year.

| Month | Big show | Match |
|---|---|---|
| January | First Bell | Standard |
| February | Over the Top | Over the Top (8 entrants) |
| March | Steel Survival | The Chamber (6 wrestlers) |
| April | the Massive Show | Standard |
| May | Aftershock | Standard |
| June | The Gauntlet | Gauntlet (3 opponents) |
| July | Hardcore Rules | Hardcore |
| August | Heatwave | Standard |
| September | Grudge Night | Ten Count |
| October | Cash Grab | Cash Grab |
| November | Last Team Standing | Tag Team, Monday Mayhem vs Friday Fury |
| December | End of Days | Satan's Shed |

- **Popularity** (0-100): wins (more at a big show, more again for a title
  win), storylines and the match's star rating raise it; losses (a little)
  and turning lower it. The more popular you are, the less each win adds,
  and above 60 it slips by 2 a month unless you keep it up. It sets your
  spot: Opener, Midcard, Upper midcard, Main event. A decent record on
  Normal gets a World title shot in about a year to a year and a half
  (`tests/career_balance.gd` sims careers and prints the numbers).
- **Belts:** the World Heavyweight, TV, House, Tag Team and Hardcore
  Championships, each held by someone on the roster (and changing hands now
  and then, the Hardcore title most of all). Get popular enough (House 20,
  TV 30, Hardcore 35, Tag Team 25 with a partner, World 70) and win two in a
  row for a title shot. The TV title is on the line on your weekly show, the
  Hardcore title always in a Hardcore Rules match, the House and World
  titles at the big shows. You hold one of the TV, House and Hardcore titles
  at a time, and give it up when you win the World title. Once in a while a
  big show's title match is a ladder or Wood & Steel match: the belt hangs over the
  ring and whoever pulls it down is champion. Win **Over the Top** or **The Chamber** (once
  you're popular enough, 45) for a World title shot.
- **The Cash Grab briefcase:** from 40 popularity you're in October's ladder
  match (otherwise a CPU wins it). Win it and you can **Cash in** from the
  career screen any time in the next 12 months: before the champion's
  match, during it, after it (they start beaten up) or ambush them
  backstage, for a World title match right then. A CPU with the briefcase
  cashes in too: on the CPU champion, or on you right after a big show if
  you're the champion.
- **Rivalries:** lose to someone (or get jumped) and it can start. Your rival
  runs in on your next TV match, then you face them at the big show. Beat
  them and it's over; lose and they run in again, then it ends in a gimmick
  match (Cage, Backstage Brawl, Ten Count, Satan's Shed, Tap Out, No Holds
  Barred, Casket, Staple Gun, Barbed Wire, Falls Count Anywhere or Hardcore).
- **Manager:** an offer comes up once you're popular. They sometimes come
  out to help you. Brush them off too often and they run in against you.
- **Partner:** someone offers to team up. They're with you in tag matches
  and for the Tag Team titles. Lose with them, or be on the other side
  (face/heel), and they're more likely to turn on you after a match.
- **Mr. Bigsby** runs the company. A popular face he doesn't like gets
  handicap matches on TV and can find him running in on a title match. A heel
  he backs gets his help instead. He'll ask you to lose on purpose sometimes.
- **Turn heel / face** on the career screen, or through the choices. A
  manager (or a stable) from the other side walks out.
- **Injuries:** a rough match (Cage, Backstage, Satan's Shed, Wood & Steel, Ten
  Count, Over the Top) or a loss can hurt you. **Rest** sits out the month;
  **Wrestle hurt** starts the match at 40% (simmed: worse odds), and it can
  make the injury worse.
- **Training:** wins earn points (more at the big shows, for titles and for
  awards). Spend them on **Strength** (damage), **Speed** (running) and
  **Stamina** (harder to throw around, fewer injuries), or to learn any
  finisher or signature move in the game.
- **Contracts:** a year at a time. When it's up, re-sign or jump to the other
  brand; once you're popular the other brand makes offers too.
- **Stables:** an invitation to join a group comes up. Your stable mates
  run in to help you, team with you when you have no partner, and are never
  booked against you.
- **Year-end awards:** after December, Match of the Year (your best match, if
  it's 4 stars or more) and Wrestler of the Year (a big year, or the World
  title).
- **Money:** every match pays a purse (more higher up the card, at the big
  shows, for title matches and for a win), and your merchandise sells every
  month (more the more popular you are, and for each belt you hold). It's on
  the career screen next to your popularity. Spend it on the Training page:
  **Hire a trainer** (a training point, a bit dearer each time), a **Physio**
  (an injury heals a month sooner) or, once you're getting on, a **Recovery
  program** (you don't slow down at the end of this year).
- **The booker** wants something from most matches: a 2 1/2 star match, go
  at least 3 minutes, win with your finisher, win by submission, win without a
  weapon (faces), use a weapon (heels, in no-DQ matches), or a quick win. It's
  on the Next Match line and in the corner of the match (it goes green once
  it's done). Do it for a bonus, a little popularity and Mr. Bigsby's favor;
  miss it and he notices. Simmed matches don't count either way.
- **Age:** pick your **Starting age** for a new career (21, 25, 29, 33 or 37).
  You're a year older every January. From 35 a trained stat drops each year
  and you're a little slower and weaker; injuries come easier too.
- **The farewell tour:** from 38, Mr. Bigsby asks once a year if you want one.
  It's a storyline of four matches against the people you've faced most (and
  one more tag match with the partner you've teamed with most), the last one
  at a big show against your nemesis. After it, you retire.
- **Head to head:** **Records** on the career screen lists your record
  against everyone you've faced, most-faced first, and the Next Match line
  shows it for a one-on-one match.
- **Retire** offers the farewell tour, or retiring now (press it twice). It
  shows your career: title reigns, best matches, awards, record, your age,
  career earnings and your biggest rivals. A main-eventer, a World champion,
  three title reigns or two awards gets you into the **Hall of Fame**, which
  is kept (in `user://hall_of_fame.cfg`) and shown on the Career screen.

- **Storylines** run over a few months: one beat per match (TV, then the
  big show, then TV...), each with its own booking, run-ins and a short scene
  before or after the match (press **Next**, or **Skip**). When one ends
  there's a break of a month or two, then a new one starts, picked to fit you:
  - **The Betrayal**: your partner (or a friend) teams with you, then turns on
    you, and it ends in a gimmick match against them.
  - **The Boss's Problem** (a popular face): Bigsby's handicap matches, Bigsby
    at ringside, then you against Mr. Bigsby in a cage.
  - **The Boss's Man** (a heel): Bigsby helps you, then his son Chip comes for you.
  - **Invasion**: the other brand comes after yours, ending in a brand vs
    brand tag match.
  - **The Mentor** (on the way up): a veteran teams with you, then faces you.
  - **Road to the Gold** (a top star): contender matches, the champion
    getting involved, then a World title match.
  - **Stable War** (in a stable): your stable against another group.
  - **When you're a champion**, Bigsby gets involved. A heel champion gets him
    as a manager. A face champion is asked to turn heel: say yes and you turn
    and he manages you; say no and he becomes your rival, ending with you
    defending the belt against him in a cage.
  Every storyline match adds a little popularity, win or lose, and winning
  the last one adds more.

Choices (an offer, Bigsby's orders, someone jumping you) come up between
matches and need an answer before the next one. Every match is one fall. In
Over the Top (and the tag match), once you're out the match is over for you.
**Quit** in the pause menu
goes back to the career screen without a result, and **Restart Match**
replays the same card.

The career is saved to `user://career.cfg` (scripts/career.gd), one section
per part (career, record, popularity, titles, rivalry, manager, partner,
mcmann, brand, stable, injury, training, awards, card, events, history), so new parts can get sections of their own.

## Tournament
A one-on-one, single-elimination bracket. On the Tournament screen pick:

- **Entrants:** 4 or 8 wrestlers.
- **Match:** every bout's match type (any one-on-one type: Standard, Steel
  Cage, Cash Grab, Backstage Brawl, Satan's Shed...), or **Mixed** for a
  different one each round.
- **Player 1 to 4:** **Human**, a CPU, or **Off** (Player 1 is always in).
- **Other entrants:** how good the computer's wrestlers that fill up the bracket are.
- **Pads** works like the Vs screen.

Press **START!**, pick your wrestlers, and the bracket comes up. The players
are spread out over it, so two of them can't meet before the final (with
four players and four entrants, they meet in the semi-finals). The bout up
next glows. **FIGHT!** plays it; the winner goes through and the bracket
comes back. A bout between two CPUs can be watched or skipped (a coin toss,
a little in favour of the tougher CPU), and once every human is out,
**Skip to the end** finds the champion straight away. Win the final and
you're the **Tournament Champion**. **Run it back** starts a new tournament
with the same players.

Press **Esc** or **P** (or **Start** / **Back** on a controller) during a match to pause. The pause menu has:
- **Move List**: every move your wrestler has, with your own buttons (the
  controller's if one is plugged in) and a looping preview of the move with its
  hitbox drawn in red (grabs in purple, hurtboxes in green, ranges in yellow),
  plus its startup, active and recovery frames and its damage. In Vs, switch
  to Player 2's list with the button at the top.
- **Instant Replay**: the last 12 seconds of the match, TV style. Scrub
  along the timeline, slow it down to 1/2x or 1/4x, and switch cameras (TV,
  Ringside, Close-Up, Overhead). It keeps the 4 seconds after the match ends,
  so the winning pin is still there when you pause after the bell. Esc / B
  goes back to the pause menu. The replay has no sound yet. **Save Highlight**
  keeps it for the menu's Highlights screen.
- **Hitboxes: On/Off** for the match itself.
- **Game Speed: 60% to 100%** (80% by default, saved). It slows the whole fight
  together: walking, strikes, knockback, falls and the CPUs. Entrances, the
  countdown and menus stay at full speed.
- **Restart Match** and **Quit to Menu**.
- In **Training**: drop a steel chair, table or ladder in front of you, clear
  them away, turn the random drops off, or reset the bag.

### Highlights
**Highlights** on the main menu plays back the instant replays you saved, with
the same buttons (timeline, slow motion, cameras). Big moments save
themselves too: a finisher landing, someone going through a table or the
announce table, or coming down off the Cell. Each one keeps the 6 seconds
before it and 3 after, and up to 3 save themselves each match (turn that off
at the bottom of the Highlights screen). Up to 30 are kept; past that the
oldest one that saved itself goes first. Delete one by pressing Delete twice.
They're saved in `user://highlights/`.

## Story mode
Wrestling is real in here: the story never winks at the camera.

Pick a chapter from **Story** on the title screen. The story is called
**Story**: 22 chapters, one fight against each wrestler on the
roster, and a finale against all of them at once. Over-the-top promos, and the
language isn't family-friendly. Every cut-scene runs under a minute.

Chapters unlock one at a time: you start with chapter 1, and beating a
chapter opens the next. Progress is saved in `user://story.cfg` (delete it to
start over).

**Chapter 1: Ambushed.** Cole Carter, a babyface on the rise, leaves the arena
after a big main-event win, and the Wrecking Crew (Hurricane Hank and five more
heels from the locker room) jump him in a back street. Hank cuts a promo and
throws a cheap shot, and then it's you against all six. Only two of them come at
you at a time; the rest circle and wait for their turn. Knock one down when he's
taken a beating (or put him into a wall) and he stays down. Beat all six and...
Hank gets back up, with a gun.

**Chapter 2: Hardcore Gun Match.** Cole wakes up in hospital a week later just
in time to watch Hank win the title that should have been his, on TV. The boss,
Mr. Bigsby, drops by: he's got no time for losers, and one more loss means
you're fired. Cole cuts a promo challenging Hank to a Hardcore Gun Match:
- One pistol drops into the middle of the ring, empty. **Grab** picks it up.
- **Hold grab**, standing still, to load it (3 seconds, like pulling down the
  Cash Grab briefcase). Get hit and you drop it, and half-loaded doesn't count.
- **Strike** fires it (before it's loaded, strike is a pistol-whip). Lined up
  with Hank, you win; miss and you have to load it again. Hank's trying to do
  the same to you. Chairs and tables drop in too: it's hardcore.
- Shoot him and Cole stuffs him in a coffin at ringside.

**Chapter 3: The Vacant Title.** With Hank in a box, the title's vacant: Cole
vs. Cap Valor, a proper title match (pins and submissions, two falls). The
coffin's still sitting at ringside. Win, hold the belt up... and the lights go
out, fire shoots off the turnbuckles, a gong sounds, and the Night Warden sits up
in the coffin holding a Cash Grab briefcase.

**Chapter 4: Rest in Pieces.** The Night Warden cashes in on a hurt Cole. Pin
him once and he sits straight up: you have to put him down twice. Bigsby opens
a binder labelled THE GAUNTLET.

**Act 2, Bigsby's Gauntlet (chapters 5 to 13).** Every week, someone worse:
- **5, Wee Problem:** Wee Clover hides under the ring and pops out somewhere else.
- **6, The Big Turn:** a tag match with the Colossus as your partner. When you go
  for the winning pin he breaks it up, turns on you, and it's you vs. him.
- **7, Snake Eyes:** Silas Graves, with a snake bag at ringside. Wee Clover
  trips you from under the ring.
- **8, Robes and Regrets:** Dandy Rex Royal cheats (fast pins, eye gouges). Magnus
  and the Colossus run in, and Bram Steele makes the save with a chair.
- **9, The Bodyslam Challenge:** Over the Top tag team, you and Bram vs. Magnus
  and the Colossus.
- **10, Sock It to Me:** Satan's Shed vs. the Mangler, two falls.
- **11, Hey, Yo, Ladder:** Santos and Jukebox Johnny jump you in the locker room,
  then a Cash Grab ladder match. Johnny runs in with a guitar.
- **12, One Hit Wonder:** tag team with Bram vs. Johnny and Santos. Johnny pulls
  an acoustic guitar from under the ring (a weapon that breaks on the first hit).
- **13, Back Alley Beer Bash:** a street fight with Hard Luck Hollis in the chapter 1
  alley. He drives in on a beer truck and hoses Bigsby down.

**Act 3, The Road (chapters 14 to 21).**
- **14, Heartbreak Kid Gloves:** tag team with Bram vs. Golden Gage and Rex.
  When you reach for the tag, Bram walks out, and it's 2 on 1.
- **15, Rulebook:** a submission match vs. Bram. Pins don't count.
- **16, Lightning in a Cage:** a steel cage. The ref locked in with you is El Rayo.
- **17, Lights, Camera, Tavita:** a Backstage Brawl on Sunny Tavita's movie set.
  Dazzlin' Duke elbow drops you off a crate.
- **18, Dazzled:** Duke jumps you in the parking lot, then a Hardcore match.
- **19, Bow to the Chief:** Kahu the Chief and his two cousins, 1 vs. 3. Pin Kahu
  to win. Chip Bigsby hits you with a chair after the bell.
- **20, Hostile Takeover:** a Cash Grab vs. Chip for 51% of the company. The
  cousins come out to hold the ladder.
- **21, You're Fired:** a Backstage Brawl through Mr. Bigsby's office. Security
  piles in.

**Chapter 22: Massive Show Royale.** Over the Top with all 21 entrants: Cole is
#1, the Wrecking Crew come in together, and Hurricane Hank is last, out of the
coffin. Up to six are in the ring at once; when someone's thrown out, the next
one comes out from the floor.

- The cut-scenes are played in the engine with the same sprites, camera and
  letterbox bars as the finishers. **Enter / A / Strike** moves the dialogue on
  (it moves on by itself too), and **Esc / Start** skips the whole scene.
- Lose a fight and you can try it again, without the opening scene. After a
  chapter's end card, Enter goes straight on to the next one.
- Chapter 1 has no referee, so no pins: get knocked down at 150% or more and
  Cole loses a stock. Chapter 2 is decided by the gun.
- The street is its own arena: no ring, a brick wall closing off one end and a
  chain-link fence at the other, a dumpster to dive off and crates to slam
  people through, trash cans and a pipe lying about. The hospital room is built
  off to the side of the arena and the camera cuts to it.
- Each chapter is its own script (`scripts/story_chapter_N.gd`) extending
  `scripts/story.gd`, which has the tools: `_say()` for a line, `_walk()` to
  move a wrestler, `_puppet()` / `_walk_puppet()` for someone who's only in
  the cut-scenes, `_shot()` for the camera, `_wait()` for a pause, `_tv_on()`
  for watching it on TV. Every one of them already handles being skipped. Add
  the new script to `StoryMode.CHAPTERS` and its name to `CHAPTER_NAMES`.
- Chapters 4 on extend `scripts/story_bout.gd` (`StoryBout`), which runs one
  match: `cast_list()` says who's in it, `falls_to_win` / `falls_to_lose` how
  it ends, `_twist(condition, scene, required)` plays a scene mid-match (a
  run-in, a turn), and `_intro()` / `_outro()` are the cut-scenes either side.

## Match types
On the Vs screen, **Match** picks the kind of match. Players 3 and 4 can be
**Human** (on controllers 3 and 4), a CPU, or switched **Off**. In Over the
Top they're **Off** or **Human**: a human Player 3 or 4 comes out as entrant
#3 or #4, and the rest are the "Other entrants" CPUs.

- **Standard:** 2 to 4 wrestlers, every one for themselves. A pin or a
  submission puts you out, and the last one left wins.
- **Tag Team:** 2 on 2 (**Teams** picks P1 & P3 vs P2 & P4, or P1 & P2 vs
  P3 & P4). One wrestler from each team fights in the ring while their partner
  waits on the apron in the team's corner (red on the left, blue on the right),
  healing a little. Walk to your corner and press **grab** next to the ropes
  to **tag** them in: you step out and they come over the top rope. Lose a
  stock and your partner comes in straight away (you come back on the apron).
  You can't hurt your own partner. Pin or submit the wrestler in the ring to
  take one of their team's stocks; the last team with stocks left wins.
- **Over the Top:** a battle royal with timed entrants. Two start in the ring,
  and a new one comes out every 12 seconds until everyone's in (**Entrants**:
  4, 6 or 8; **Other entrants** sets how good the extra CPUs are). There are no
  stocks, pins or submissions: get thrown **over the top rope and onto the
  floor** (or off the screen) and you're eliminated. Rolling out under the
  bottom rope is safe, and so is landing on the apron. Hits send you over the
  ropes more easily than usual. Last one left wins.
- **Cash Grab:** a briefcase hangs over the middle of the ring, and a ladder
  drops in under it (another drops in if it gets knocked over). Climb to the
  top and **hold grab** to pull the briefcase down and win. Getting hit, or
  having the ladder knocked over, drops you and resets the pull. Someone on the
  other side of the ladder can **strike** to punch you off it. KOs just send
  you back in, and there are no pins.
- **Steel Cage:** the ring is caged in, and the only way to win is to
  **escape**. You can't roll under the ropes or get knocked over them: big hits
  smash you into the steel instead (extra damage). **Jump at a wall** to climb
  it, keep pushing into it (or hold **up**) to climb, and at the top keep
  pushing to swing a leg over. Drop to the floor outside and you win. Or walk
  to the **door** in the middle of the right-hand wall and **hold right +
  grab** to crawl out (about 2.5 seconds). Any hit knocks you off the wall or
  away from the door. Standing under someone who's only just started climbing,
  **grab** their leg to drag them down; once they're higher, jump and dropkick
  them off, or climb up beside them and **strike** to punch them off. Jump
  off the top of the cage back into the ring for a huge dive. No pins, and
  no stocks.
- **Backstage Brawl:** no ring. You fight in the corridor behind the arena,
  with weapons lying about and more getting tossed in: a **lead pipe** (hits
  the hardest, never breaks), a **kendo stick**, a **trash can**, a **fire
  extinguisher** (**heavy** sprays a cloud that leaves whoever's in front of
  you dazed, three sprays) and a steel chair. Slam someone onto a **wooden
  crate** (or the catering table) and they go through it. The **road cases**
  are solid: climb the tall stack and dive off it. There are no ropes back
  here, so an **Irish whip** sends them crashing into the wall (or a crate):
  10% and they go down. The same goes for the barricades at ringside. Pins
  and submissions count anywhere.
- **Satan's Shed:** a steel cell with a **roof** goes over the ring and the
  ringside floor, with a walkway round the outside. Inside, its walls are the
  walls. To get out, just **walk into the door** (front wall, on the right);
  walk into it from outside to get back in. Outside, **walk into the wall** (or jump at it) and
  keep pushing into it to climb; at the top keep pushing and you haul
  yourself onto the roof. Grab someone's leg from below to pull them off the
  wall. Up top you can fight, pin and submit like anywhere else, but: knock
  someone **off the roof** and they fall to the floor outside for **22%**
  (walk off on purpose and it's only 6%). **Slam** someone on the roof once
  they're at **105%** or more and they go **through it**, down into the ring,
  leaving a hole anyone can drop through. Stocks, pins and submissions work
  like a standard match, and CPUs will follow you anywhere: out the door, up
  the wall, onto the roof. A chair, a kendo stick and a pipe wait in the
  ring at the bell (plus a chair and tables outside and up top), and more
  weapons get thrown into the ring during the match.
- **Ten Count:** no pins and no submissions. Knock someone down and the
  referee counts; if they're still down at **10** they lose a stock. Getting
  up stops the count. Fresh wrestlers bounce right back, but past about 75%
  they stay down a lot longer, and mashing helps less.
- **Iron Man:** a time limit (3, 5, 10, 15 or 20 minutes on the Vs screen). Nobody
  runs out of stocks: every pin or submission is a **fall**, and the clock
  and score sit under the HUD. Most falls when time runs out wins; if it's
  level, it's sudden death and the next fall wins.
- **Tap Out:** pins don't count. Grab someone who's down, then **Heavy** for
  a submission. Rope breaks still save you.
- **Wood & Steel:** a Cash Grab (pull down the briefcase) with a
  table and two chairs in the ring, a table and a spare ladder at ringside,
  and more tables, chairs and ladders dropping in all match.
- **Gauntlet:** Player 1 against a line of opponents (3, 5 or 7, the rest
  are CPUs), one at a time, with one stock. Your damage carries over, though
  you shake off 30% between fights. Beat them all to win.
- **Triple Threat:** three wrestlers, every one for themselves (Player 3 is
  a Normal CPU if you leave them Off). The **first** pin or submission, on
  anyone, wins the match, so if two of them are pinning each other, run over
  and hit the one on top to **break it up**. CPUs do it too.
- **Four Corners:** the same with four.
- **Tornado Tag:** two teams of two like a Tag Team match (**Teams** picks
  who's with who), but all four are in the ring at once and there are no
  tags. The first pin or submission wins it for that team, and your partner
  can run in and break up a pin on you.
- **No Holds Barred:** no rope breaks, weapons in and around the ring, and
  falls count anywhere. Walk **Up** into the gate in the barricade behind the
  ring and the whole fight goes backstage, to a corridor with crates, road
  cases and more weapons; walk Up into its **ARENA** door to bring it back.
  CPUs take it back there now and then too.
- **Casket Match:** no pins and no stocks. A casket sits on the floor in front
  of the ring, on the right. Slam someone beside it or whip them into it and they're
  laid out inside; stand next to it and the lid closes (2 seconds). Get up
  before it shuts and you climb out. The more beaten up you are, the longer
  you stay down in there.
- **The Chamber:** a steel chamber over ringside with glass pods round the
  floor. Two start, a pod opens every 20 seconds (4, 6 or 8 wrestlers in
  all, the rest CPUs), and one pin or submission eliminates you. Last one
  left wins. You can stand on the pods' roofs.
- **Staple Gun:** no rope breaks, with staple guns (and a chair) by the ring
  and more dropping in. A staple barely moves them, but leaves them frozen in
  pain for a moment, so follow it up.
- **Barbed Wire:** the ropes are barbed wire. Knocked into them, you're
  caught there and cut; whipped (or running) into them, you go down. Walking
  into them is safe. Barbed wire bats and boards are lying about.
- **Falls Count Anywhere:** pins and submissions count anywhere: on the
  floor, by the announce table, backstage. No count-outs and no rope breaks.
  Like No Holds Barred, walk **Up** into the gate behind the ring to take it
  out the back (and the **ARENA** door brings it back), but there are no
  weapons laid out, just the usual chairs and tables dropping in.
- **Hardcore:** the No DQ match. Chairs, a lead pipe, a kendo stick, a trash
  can, a guitar and an extinguisher are in the ring and round ringside at the
  bell, and more get thrown in. No rope breaks, no count-outs, and falls
  count anywhere. The Career's Hardcore title is always defended in one.

### Count-outs, DQs and pins outside
In a **Standard**, **Tag Team**, **Iron Man** or **Gauntlet** match the
referee counts anyone in the match who's out on the ringside floor
(the apron counts as in). Get back in before he reaches **10** or you lose by
**count-out** (in an Iron Man it's a fall for the other side). Everyone back
in the ring stops the count, and it starts again from 1 the next time. If
everyone's still out there at 10 he won't call a double count-out: he orders
them back in and starts again. The count waits while a finisher plays out.
A tag partner on the apron (or down brawling) isn't counted. CPUs get back in
before it's too late (Easy by 8, Normal by 6, Hard by 5), and Normal and Hard
CPUs stay in the ring once the count on you is high (from 7, or 4 on Hard).

Those matches have **DQs** too: hit someone with a weapon (swing it, throw
it, or spray the extinguisher at them) and you lose by **disqualification**
(in an Iron Man it's a fall for them). Tables, ladders and the announce table
are still fair game. The first time you pick up a weapon you're warned, and
CPUs leave weapons alone in these matches. Run-ins don't get anyone DQ'd.
Every other match type is No DQ.

In those matches (and Triple Threat, Four Corners, Tornado Tag and the
Gauntlet) a **pin only counts in the ring**: cover someone on the floor and
nothing happens ("PINS ONLY COUNT IN THE RING!"), so throw them back in
first. Submissions still work anywhere. Pins count anywhere in the hardcore
matches: Backstage Brawl, Satan's Shed, No Holds Barred, The Chamber,
Staple Gun, Barbed Wire, Falls Count Anywhere and Hardcore.

## Character select
After Training or **FIGHT!** comes the character select screen. The faces
are on top and the heels underneath, each card with the wrestler's short name
(their full name is in your panel). Each human
player moves their cursor with **left/right** (**up/down** jumps between the
faces and the heels) and picks with **jump** or
**strike**; **grab** un-picks (or goes back to the menu). You can also click or
tap a wrestler. The last card, **Random** (the question mark, after the heels), gives you
someone at random when the match starts. Once the first human player has
picked, they pick for each CPU in turn: the CPU's cursor starts on Random, so
press jump to leave it random, or move it to choose the CPU's wrestler
(**grab** goes back a step). When everyone's picked, the match starts.
**Heavy** changes your wrestler's outfit (or click their picture in your
panel): everyone has their main gear, the alternate colors and at least two
more outfits (`scripts/outfits.gd`), and your panel names the one you've got
on. If two players pick the same wrestler in the same outfit, the second one
gets the next outfit nobody's wearing. Random puts on any outfit.
With three or four players in the match, everyone gets a smaller panel along
the bottom, and all the human players pick at once.

| Wrestler | Style | Best at |
|---|---|---|
| Hurricane Hank | Big and heavy: slow, hits hard, hard to launch | Big Boot, Leg Drop |
| Dazzlin' Duke | All-rounder | Elbow Drop (much harder), Flying Elbow |
| El Rayo | Light and fast, with a triple jump, but flies further | Dropkick, Rising Knee |
| Sunny Tavita | Strong and solid | Every throw, Spear |
| The Colossus | A giant: slowest, heaviest, biggest hurtbox | Jab, Lariat, Headbutt |
| Magnus the Mountain | Even bigger, one jump only, huge power | Headbutt, every throw |
| Wee Clover | Tiny, light and fast, triple jump, small hurtbox | Leg Sweep, Dropkick, Headbutt |
| Silas Graves | Steady, a bit heavy | DDT, Lariat |
| Hard Luck Hollis | Mean all-rounder | Stomp, Big Boot, Jab |
| The Night Warden | Big and heavy | Uppercut, every throw |
| Dandy Rex Royal | All-rounder | Lariat (the chop), Jab |
| The Mangler | Heavy and tough | DDT, Rising Knee, Elbow Drop |
| Switchblade Santos | Strong | Powerbomb, Jab |
| Golden Gage | Light and quick | Big Boot (the superkick), Flying Elbow |
| Bram Steele | Technician | Leg Sweep, Elbow Drop, every throw |
| Cap Valor | Strong all-rounder | Spear (the shoulder), Elbow Drop |
| Kahu the Chief | Strong and fast | Spear, Jab |
| Mr. Bigsby | The boss: weak, slow, fights in a suit | Jab (the slap), Chair Shot |
| Chip Bigsby | Light, jumps high | Dropkick, Elbow Drop |
| Jukebox Johnny | All-rounder, guitar in hand | Chair Shot, Jab, DDT |
| Lakeshore Lars | Quick striker, straight edge | Rising Knee, Big Boot (the roundhouse), Elbow Drop |
| Bjorn Halvorsen | Big, strong and fast | German Suplex, every throw, Spear |
| The Creeper | Heavy and spooky | Headbutt, Stomp, every throw |
| Major Mayhem | Strong and slow | Running Lariat, Lariat, Jab |
| Vance Vandal | Quick striker | DDT, Big Boot (the punt), Stomp |
| The Wildfire | Strong and very fast | Running Lariat, Gorilla Press, every throw |
| Royce Ransom | Strong all-rounder | Rising Knee, Chair Shot, Jab |
| Shimmer | All-rounder | Uppercut, DDT (the bulldog), Jab |
| Inferno | A masked giant: heavy, slow, sits up like the Night Warden | Uppercut, Lariat, every throw |
| Brakus the Brute | Big and strong | Spinebuster, Powerbomb, Spear |
| Gold Medal Gus | Amateur wrestler, quick | German Suplex, every throw |
| Ziggy Rush | Light high-flyer, triple jump | Dropkick, Leg Drop, Elbow Drop |
| Mo Rush | All-rounder | Leg Drop, DDT, Jab |
| Iron Ike | Big, strong and fast, shrugs things off | Spear, every throw |
| Nightwatch | All-rounder, bat in hand | DDT, Chair Shot, Running Lariat |
| Ryu Ishida | Showman striker | Rising Knee, Big Boot |
| Buddy Boone | Heavy and slow, all heart | Elbow Drop, Jab, Flying Elbow |
| Kenny Kestrel | Quick technician | Lariat (the chop), Hip Toss (the arm drag), Flying Elbow |
| The Big Spender | All-rounder | Jab, Elbow Drop, every throw |
| Gary Gleam | Technician who sells everything | Every throw, Rising Knee, Jab |
| Big Takumi | A sumo giant: slowest, heaviest, one jump | Headbutt, Leg Drop, every throw |
| The Grand Vizier | Strong and slow | Stomp, German Suplex, every throw |
| Trent Lightning | Quick high flyer (the Heartthrobs) | Dropkick, Big Boot (the superkick), Flying Elbow |
| The Forge | Big and strong (the Family Business) | Spear (the shoulder tackle), Lariat, every throw |
| Ozzie Steele | Quick technician (the Family Business) | Dropkick, Leg Sweep, every throw |
| Big Ben Barker | Strong (the Family Business) | Every throw, Running Lariat |
| Kwame Coast | Light and fast, triple jump (Tomorrow) | Dropkick, Elbow Drop, Rising Knee |
| Big Bruno | Big and strong (Tomorrow) | Spear, every throw |
| Felix Ferrell | All-rounder (Tomorrow) | DDT, Rising Knee, Elbow Drop |

All original parody characters, loosely inspired by wrestling legends.
Their "best at" moves do extra damage. The stats live in `scripts/roster.gd`.

Wrestlers you make in **Create a Wrestler** show up after these (a third row,
or longer rows, once there are enough of them).

## Create a Wrestler
**Create a Wrestler** on the main menu makes your own wrestler, or edits
anyone on the roster. Pick who at the top (**New wrestler**, then the ones
you've made, then the 20 built-ins), then go through the tabs:

- **Look:** name, the short name over their head, a catchphrase, skin, hair
  and hair color, beard and/or mustache, the Eyebrow. **Random name** and
  **Random look** if you're stuck.
- **Gear:** a luchador mask or a cowboy hat (with a trim), glasses, trunks,
  long pants or a suit and tie, boots, wrist tape, and a prop that shows up
  in their poses: beer cans, a snake, a sock puppet or a guitar.
- **Body:** size (Tiny to Giant: how big they look, their hurtbox, weight and
  speed), build, and 10 points to spend on Power, Speed and Air (5 in Air
  gives a triple jump).
- **Moves:** their three best moves (extra damage, like the built-ins), the
  signature move and its name, the finisher (any of the 20), and who they
  fight like (anyone's stance, walk and strikes, see Fighting styles).
- **Outfits** (top of the Gear tab): **Add an outfit** copies what they've got
  on, so you can change it; **Outfit** switches between them (up to five).
  Skin, hair and build are the same in all of them. You pick one on character
  select.
- **Entrance:** their music (any wrestler's theme), the entrance style, the
  pyro (none, fire on the posts, sparks from the rafters, fireworks over the
  ring, flames down the runway, or all of it) and its color, the lights
  (up, dimmed, lights out or strobe) and their color, the way into the ring
  (up the steps, slide under the ropes, flip or step over the top rope), and
  the pose they hit in the ring. Each one can be left as the style's own.
  **Watch the entrance** plays it in the arena as it is (saved or not) and
  comes back to the editor.

The wrestler on the left is drawn live from your choices. Every row is a
button: press it, or **left/right** on it. **Shield/Grab** flip tabs (on a
controller: LB / LT back a tab, RB / RT on one), **Esc** or **B** goes back (it asks first if
you haven't saved). With a controller, press **A** on a name box for the
on-screen keyboard (**X** deletes, **Y** is a space, **B** is done). **Save** puts them on the character select screen. Editing a
built-in keeps only what you changed (untouched stats stay exactly the same,
and an untouched look keeps the original art); **Reset to original** throws
the edits away. **Delete** removes one you made (press it twice).

Everything is saved in `user://wrestlers.json` (in Godot's user data folder),
and their drawn sprite sheets are cached in `user://sheets/`. The sprites are
drawn in the game by `scripts/sprite_maker.gd`, the same drawing code as
`tools/gen_sprites.py` (which also writes the poses and the built-in looks to
`art/poses.json` and `art/looks.json` for it). Made-up wrestlers don't have
an announcer voice for their name.

## Venues

Matches are held in one of four venues. They play the same (same ring,
ringside and runway), but the crowd, lights and surroundings change:

| Venue | What it looks like |
|---|---|
| **Small Gym** | A school gym: wooden court and bleachers, a thin crowd, basketball hoops, pennants, strip lights and a curtained doorway for the entrances. A quieter crowd. |
| **TV Arena** | The weekly show: a packed arena, a lighting truss over the ring and the big screen over the tunnel. |
| **Big Night Arena** | Wider stands, an upper deck, side screens either side of the tunnel and colored spotlights sweeping the crowd. |
| **Massive Show Stadium** | Open to the night sky: a huge stage with scaffolding towers, a giant screen, floodlight towers, a deep upper deck and "THE MASSIVE SHOW" on the apron and over the stage. |

Pick one with **Venue** on the Vs and Tournament screens (or Random).
Career picks by the show: weekly TV in the TV arena, big shows in the big
arena, the Massive Show in the stadium, with the show's name on the apron.
Training is in the gym, and the story's Massive Show Royale is in the
stadium. The venues are data in `scripts/venue.gd` (`Venue.VENUES`), so
they're easy to tweak or add to.

## Entrances
Before a match from character select, everyone makes their entrance: the
house lights go down, their music hits, their name comes up, and they walk
out from the back, climb in (or flip over the top rope, or step over it if
they're a giant) and play to the crowd while the pyro goes off. Each built-in
wrestler has their own (the Night Warden's gong and darkness, Hollis's glass
shatter and toast, El Rayo's flip, the Colossus shaking the building, the
boss's cheap power walk...). **Strike/Jump** skips the one coming out,
**Start/Esc** skips the rest. Turn them off with **Entrances** on the Vs
screen. A rematch goes straight to the bell, and the Backstage Brawl (no
ring) and Training have none.

Styles are in `Entrance.STYLES` (`scripts/entrance.gd`), and who does what
in `Entrance.BUILTIN`. The picks from Create a Wrestler (`PYRO_KINDS`,
`LIGHTS`, `LIGHT_COLORS`, `WAYS_IN`) are laid over the style by
`Entrance.style_of()`. `tests/custom_entrance_showcase.gd` records a clip.

### Your own entrance music
On Create a Wrestler's **Entrance** tab, **Import an MP3 for their music**
opens a file picker (the system's own on Windows and Android, the browser's
on the web build). The song is copied into the game (`user://music/`), so
it keeps working if you move or delete the original, and becomes the
wrestler's music; **Save** keeps it. Works for made-up wrestlers and for
editing anyone on the roster. Every song you've imported is also on the
**Music** row, after everyone's themes, so other wrestlers can use it too.
It plays for their entrance, run-ins, the tournament bracket, character
select and when they win. OGG and WAV work as well. If a song file goes
missing, they get a built-in theme back. The code is `scripts/my_music.gd`
(`MyMusic`), tested by `tests/my_music_test.gd`.

## Title belts
Five belts: the **World Heavyweight** title (a big gold plate with a red
stone and a crown, black strap), the **TV** title (a silver TV with a lit
blue screen, blue strap), the **House** title (a bronze house, brown strap),
the **Tag Team** titles (two gold plates on a red strap) and the **Hardcore**
title (a dented, cracked plate held on with duct tape, battered strap).
Champions come out last, wearing the belt
round their waist ("THE WORLD HEAVYWEIGHT CHAMPION!" on their name card),
take it off and hold it up in the ring once they've posed, and in a title
match the referee holds it up in the middle of the ring before the bell.
The belt's over the champion's name on the HUD, and on their card on
character select. Win a title match and you hold it up while the crowd
goes wild: "AND THE NEW..." (or "AND STILL...").

- **Career:** the career's own champions (the belts on the career screen,
  where yours shows in gold and your wrestler wears it).
- **Vs:** pick **Title** on the Vs screen (World, TV, House or Hardcore in
  singles matches, Tag Team in a tag match; not in Over the Top or the Gauntlet).
  The Vs belts start vacant: the winner of a title match is the champion,
  saved in `user://titles.cfg`, and defends it from then on. Tournaments
  show the Vs champions too.

**Ring & Belts** on the title menu designs your own belts: pick a belt, then
its **Plate Shape** (any of the five), and the colors of its **Strap**,
**Plate**, **Stone** and **Stitching**. It's saved in
`user://belt_designs.cfg` and used everywhere the belt shows (held up, round
the waist, on the HUD and the career screen). **Reset This Belt** puts it back.

The belts are drawn in `scripts/titles.gd` (held up), and round the waist by
`SpriteMaker` (a look with `"belt"` set, so every frame of the sheet has it;
`Roster.sheet(id, alt, belt)`).

## Faces, heels and run-ins
Every wrestler is a **face** (good guy) or a **heel** (bad guy). Character
select shows it on each card, and Create a Wrestler has an **Alignment** row
(Look tab). The built-ins are set by `"align"` in `scripts/roster.gd`.

**Interference** on the Vs and Tournament screens is the chance (Off, 10% to
100%, 20% to start with) that somebody from the back runs in during a match.
Their music hits, they come in from the side and brawl for 15 to 22 seconds,
then head back. A face runs in to help a face and a heel to help a heel; if
everyone in the match is on the same side, someone from the other side runs
in and goes after all of them. Run-ins can't pin anyone or be pinned, and
never count for the win. Not in Over the Top, the Gauntlet, the Steel Cage,
Satan's Shed or the Chamber (`scripts/interference.gd`).

## Tag teams and stables
Some wrestlers are real **tag teams**, and some are in bigger **stables**
(`scripts/tag_teams.gd`). Character select shows each wrestler's teams (and
who with) and stables after FACE / HEEL.

| Tag team | Members | Double-team finisher |
|---|---|---|
| The Superstars | Hurricane Hank, Dazzlin' Duke | **The Superstars Drop**: Hank's big boot, Duke's elbow off the top, then Hank's leg drop |
| The Odd Fellows | Sunny Tavita, The Mangler | **The Odd Fellows**: the Mangler holds the claw on while Sunny Tavita runs the ropes for his elbow |
| The Heartthrobs | Golden Gage, Trent Lightning | **Stereo Superkicks**: they tune up the band side by side, then two superkicks at once |
| The Family Business | Bram Steele, The Forge | **The Slingshot Clothesline**: the Forge hoists them up, Bram's clothesline off the ropes |
| The Degenerates | Royce Ransom, Golden Gage | **Superkick... Ransom Drop!**: the sledgehammer, Gage's superkick, Royce's Ransom Drop |
| Tomorrow | Big Bruno, Kwame Coast, Felix Ferrell | **The Daybreak**: Big Bruno holds them up on his shoulders, his partner comes off the top |

| Stable | Members |
|---|---|
| The Darwins | Royce Ransom, Dandy Rex Royal, Vance Vandal, Brakus the Brute |
| The Board of Directors | Mr. Bigsby, Chip Bigsby, Sunny Tavita, Inferno, The Colossus |
| The Takeover | Hurricane Hank, Switchblade Santos, Nightwatch |
| The Family | Dandy Rex Royal, Magnus the Mountain, Gary Gleam |
| The Family Business | Bram Steele, The Forge, Ozzie Steele, Big Ben Barker |
| Tomorrow | Big Bruno, Kwame Coast, Felix Ferrell |

In a **Tag Team** or **Tornado Tag** match:
- A real team is billed by its name ("THE SUPERSTARS WIN"), and two
  stablemates who aren't one of the teams go by the stable's name.
- They come out together for the entrances, to the team's (or stable's) own
  music, under its name; the legal man heads into the ring and his partner
  round to the corner.
- Either partner's finisher becomes the **double-team finisher**: their
  partner comes in off the apron (a hop over the top rope) or over from
  across the ring in Tornado Tag, they do it together, and the partner goes
  back to the apron after. Each partner always plays their own part (Duke
  always does the elbow), whichever of them landed it. It needs both of them
  and the foe in the ring; otherwise it's their own finisher as usual. Two of
  Tomorrow without Big Bruno have no Daybreak.

Anywhere: a run-in is usually a stablemate or tag partner of someone in the
match, there to help them (when there's one not in the match), and in matches
with more than two sides (Triple Threat, Four Corners, Over the Top) CPUs go
after their stablemates only once nobody else is left.

A team finisher in `scripts/finishers.gd` has a third track, `"partner"`;
`Finishers.team_show()` swaps the attacker and partner tracks when the
team's second member lands it. `tests/tag_teams_test.gd` tests it all, and
`tests/tag_team_showcase.gd` records every team finisher and an entrance.

## How you win
- Hits raise your **damage %**. The higher it is, the further you fly, the
  longer you stay down and the harder it is to kick out. Wrestlers are tough:
  150% hits like 100% does in Smash (`Wrestler.TOUGHNESS`), and hits, slams,
  whips and finishers only do 70% of their listed damage
  (`Wrestler.DAMAGE_SCALE`). Kick-outs get harder slowly
  (`PIN_ESCAPE_PER_PERCENT`), so matches go long: two Hard CPUs take about
  2.5 minutes, two Normal CPUs about 75 seconds.
- Nobody gets thrown out of the arena: there are **barricades** all the way
  round the ringside floor, and the roof stops you going up. A big launch
  slams you into the barricade (or the wall backstage) and hurts, then you
  bounce off. Nothing knocks you out.
- The only way to lose a **stock** is a **pinfall** (a 3-count) or a
  **submission** (they tap). Every match is one fall, like a real match (the
  Iron Man is the one with more).
- Last wrestler left wins. Press **R** (or Enter / Start) to play again.

## Settings
**Settings** on the title menu has every game-wide option in one place, all
saved straight away:
- **Gameplay**: Game Speed, Reversal Prompts, Hitboxes, Controller Rumble, Blood, Ring Announcer.
- **Audio**: Master, Music, Sound Effects, Crowd and Announcer Voice volume.
- **Display**: Window / Full Screen (PC), Graphics (High / Medium / Low, phones
  start on Medium), V-Sync, Frame Rate Cap.
- **Controls**: rebind buttons and keys, Button Prompts (Auto / Xbox / PlayStation /
  Switch), Stick Dead Zone, Right Stick Strikes, Touch Controls Auto / On / Off, Touch Layout.
- **Match Defaults**: what the Vs and Tournament pages start on (Items,
  Entrances, Venue, Interference, Iron Man time). Changing them on the Vs
  page only lasts until you quit.
- **Names**: your own names for everyone. **Export Names** saves a
  spreadsheet file (`wrestler_names.csv`) with a row for every wrestler (name,
  short name, signature, finisher), tag team, stable and manager. Change any
  of them in Excel, Google Sheets, Numbers or a text editor (leave the ID
  column alone, a blank cell keeps the game's own name), then **Import Names**
  and the game uses yours: on the select screen, the health bars, entrances,
  finisher call-outs, the move list and Career. They're kept on your device
  only (`user://names.json`), and **Your Names** resets them. On the web build
  (iPhone) Export downloads the file and Import uses the browser's file picker.
  The announcer's recorded name calls and the story mode's lines still say
  the game's own names. A name you change in Create a Wrestler beats the
  file's. The code is `scripts/custom_names.gd`.

## Controls
| Action | Player 1 | Player 2 | Controller (Xbox / PlayStation) |
|---|---|---|---|
| Move left / right (double-tap to run) | A / D | ← / → | Left stick or d-pad |
| Run (hold it and push left or right) | Q | Numpad 4 | LT / L2 |
| Move back / forward around the ring (also aims moves) | W / S | ↑ / ↓ | Left stick or d-pad |
| Jump (press again in the air to double jump) | Space | Numpad 0 or M | X / Square |
| Strike | F | Numpad 1 or , | A / Cross |
| Heavy | G | Numpad 2 or . | B / Circle |
| Grab | H | Numpad 3 or / | RB / R1 |
| Shield (hold to block, tap to parry) | Shift | Numpad - | LB / L1 |
| Finisher (when it's ready; see below) | R | Numpad 5 or L | Y / Triangle |
| Taunt (your own poses; see below) | T | Numpad 7 | RT / R2 (or click the right stick) |
| Directional strike (up = headbutt, down = leg sweep, side = big boot) | - | - | Flick the right stick |
| Play again (or reset the bag in Training) | R / Enter | R / Enter | Pause, then Restart Match (or Reset Bag) |
| Pause (move list, hitboxes, quit) | Esc or P | Esc or P | Start / Options or Back / Share |

Switch Pro and other controllers work too, using the same button positions
(the bottom face button is strike, like Smash). Button names on screen match
the pad: Cross / Circle / Square / Triangle on a PlayStation pad, the Switch
letters on a Switch one (Settings > Controls > Button Prompts picks them by
the controller's name on Auto, or you can set one).

The stick has a round dead zone (Settings > Controls > Stick Dead Zone, 20% to
start): a light push walks slowly, all the way walks at full speed. It goes 8
ways, each one a 45-degree slice, so a stick that's a bit crooked still picks
straight up (or a clean diagonal) for moves, aimed throws and whips.

The Controls screen has a **Pad Layout** button for each player that swaps
their whole controller layout: **Standard** (above), **Wrestling** (like the
2K games: strike X, heavy A, grab B, block Y, finisher RT, run LT, jump RB,
taunt LB) or **Smash Classic** (the
old one: shield on LB and both triggers, run on L3). Any button or trigger
can be rebound there too.

Up and down walk you around the ring, toward and away from the camera, so
pushing up no longer jumps. The direction you're holding when you press strike
or heavy still picks the move (up + strike is the headbutt). A button pressed a
moment early (while landing, or at the end of another move) still comes out.

With one person playing (Training, or Vs against a CPU), any controller
works. With more people, the controllers go to the human players in order:
the first controller plugged in is the first human player's (usually Player
1), the second the next human's, and so on. So with Players 1 and 3 playing,
Player 3 is on the second controller. Players 3 and 4 have no keyboard keys
(set some on the Controls screen if you like). If the controllers are the
wrong way round, press **Pads** on the Vs or Tournament screen: it passes
them along one player. The
menu also lists which controllers it can see. Controllers rumble when your
wrestler gets hit (harder for slams), with a long pulse when your finisher is
ready, a light buzz when you've been grabbed or a throw starts on you (your
chance to reverse), a thump on each count of a pin (yours, or a lighter one
when you're the one pinning) and a growing shake while you're in a submission.
Change any key or button on the **Controls** screen (title menu > **Settings** > Controls). Changes are
saved (to `user://controls.cfg`); **Reset to defaults** puts them back. The
defaults live in **Project > Project Settings > Input Map**. Training mode
shows your buttons at the bottom of the screen.

Also: press **shield** in the air to fast fall, and press **F1** to swap to a
flat 2D debug view that shows the real hitboxes (it can't show depth).

## Moving around the ring
You can walk anywhere in the ring and around the ringside floor, not just left
and right.
- **Up / down** walk away from / toward the camera. When you're not walking
  sideways you turn to face your opponent on your own.
- **Hits only land when you're lined up** with someone. A move slides you over
  a little as it winds up, so you don't miss by a hair. Grabs pull them onto
  your line.
- **Launch them any side.** Hits launch away from you, leaning the way
  they were standing off your line. **Hold up or down as a big hit lands** to
  send them that way, over the back or front ropes.
- The **ring apron** is a wall from the floor: jump up onto it. The
  **barricades** round the ringside floor stop everyone, even when they're
  launched (see How you win).
- Tag partners wait in their corner by the **back** post, so walk into that
  corner to tag.
- **Calling for the tag:** on the apron, press **Grab** (or **Taunt**) to reach
  out and shout "TAG ME IN!". A CPU partner comes over and tags you in as soon
  as nobody's on them. A CPU on the apron calls for it too when you're hurting.
- **Held in the corner:** bring a foe (or whip them) into your own corner and
  your partner on the apron holds them there while you hit them (a player on the
  apron presses Grab). The ref comes over and counts five, then they have to let
  go. Big moves knock them loose, and mashing gets them out sooner. Works both ways.
- **Brawl outside:** when the fight spills out of the ring, both partners hop
  off the apron and brawl too. They can't pin or be pinned. Once the legal men are
  back in the ring, they walk back to their corners.
- **Climbing in when you're not legal:** on the apron, press **Jump** to hop
  over the ropes into the ring anyway. You can fight (and break up a pin), but you
  can't pin anyone, and the ref goes straight over to scold you (finger wagging,
  "GET OUT OF THE RING!") and then sends you back to your corner. Sometimes the
  other team's partner climbs in after you. A CPU on the apron does it too,
  mostly to save their partner from a pin.

## The ref gets distracted
Anyone who isn't in the match takes the ref's eye off it: a tag partner who's
climbed in, a run-in or stablemate in the ring, a manager yelling from the apron.
He walks over and argues with them (finger wagging, yelling over his head, up on
his toes), and while he's busy **nothing counts**: no pin count, no tap out, no
count-out (the count pauses), no DQ ("THE REF DIDN'T SEE IT!"), no corner count.
Once he turns back round, it all picks up again. Someone cutting across the ring
in a brawl outside gets a second before he notices; climbing in off the apron he
sees right away.

## The ring and the ropes
- The ring sits on a **ringside floor**, so you can fight outside the ring too.
- The **announce table** sits at ringside in front of the ring, with the two
  commentators behind it. Jump up and stand on it. Slam someone onto one (or knock
  them flat on it), or slam them on the floor right beside one, and they go
  **through the announce table**. **Irish whip** someone into an announce table
  (or a table standing on the floor) and they're laid out on top of it: hit
  them with a **leg drop** or an **elbow drop** (Down + Heavy or Down + Attack
  in the air), or dive on them, and they go through it. Big damage and
  a long time in the wreckage, and the table's gone for the rest of the match:
  it caves in to the floor, the monitors fly off and the chairs go over, and
  the bits stay where they land.
  Jump back up onto the apron to get back in.
- **Double-tap left or right to run.** Run into the ropes and you bounce off at
  full speed. While running you can do a **Running Lariat** (heavy), a **Spear**
  (strike), a running grab, or a flying leap (jump). Tap back to stop. Hit the
  other ropes and you keep going. Walking into the ropes just stops you.
- There are ropes on **all four sides**, and they all work the same way.
- **Get knocked into the ropes** by a light hit and you spring back into the ring.
  A big enough hit sends you sailing over the top rope instead.
- **Springboard**: stand next to the ropes, push into them and press jump. You
  bounce off them and fly back into the ring; strike or heavy in the air for a
  flying dropkick or elbow (it counts as a high dive).
- **Turnbuckles**: all four corners have one. Walk into a corner and keep
  walking (or press jump) to climb straight up onto it. Jump off the top for a dive into the ring
  (strike or heavy on the way down), or hold down to climb back down.
- **Leave the ring** by jumping over the ropes from a step back (jumping while
  pushing into them springboards instead), or **keep walking into the ropes**
  for a moment to roll out under them.

## Move list
Like Smash, the direction you hold when you press a button picks the move.
"Side" means left or right (you turn to face that way).

| Input (on the ground) | Move | What it does |
|---|---|---|
| Strike | Jab | Fast, weak poke. |
| Strike again during a jab | Hook | The second hit of the jab combo. Lunges in after them. |
| Strike a third time | Combo finisher | Ends the string and sends them off, but it's slow to recover. A kick for most, an uppercut for boxers, a clubbing hammer for the big men (set by fighting style). |
| Side + Strike | Big Boot | A kick to the face with more reach than the jab. |
| Up + Strike | Headbutt | Pops them up a little. Good for starting combos and hitting jumpers. |
| Down + Strike | Leg Sweep | Kicks their legs out, so they land flat on their back. |
| Heavy | Lariat | Charges forward with a clothesline. Your best finisher. |
| Side + Heavy | Spear | A long charging tackle across the ring. |
| Up + Heavy | Uppercut | Launches straight up. |
| Down + Heavy | Stomp | Stomps whoever is at your feet. Hits downed wrestlers. |
| Grab | Grab | Goes straight through a shield, and stays out long enough to walk into them. |

| Input (in the air) | Move | What it does |
|---|---|---|
| Strike | Flying Elbow | Quick air hit. |
| Down + Strike | Elbow Drop | Dives down and spikes anyone underneath. |
| Heavy | Dropkick | Strong flying kick. |
| Up + Heavy | Rising Knee | Big upward boost, once per jump. Use it to get back to the ring. |
| Down + Heavy | Leg Drop | A slower, harder elbow drop. |

| Input (while running off the ropes) | Move | What it does |
|---|---|---|
| Heavy | Running Lariat | The hardest hit in the game. |
| Strike | Running Spear | Fast low tackle. |

Once you're holding someone, pick a throw with a **button** (directions do
nothing, so walking in doesn't throw by accident):

| Button while holding | Throw |
|---|---|
| Strike | German Suplex: over your head, they land on their back behind you. |
| Heavy | DDT: spikes them head first. Biggest damage and the longest time down. |
| Grab (again) | Irish Whip: sends them running into the ropes, and they rebound back at you, helpless. Meet them with a lariat or grab them again. |
| Finisher | Gorilla Press: lift them overhead, then drop them face first. |
| Shield | Hip Toss: the one throw that launches, so it can win a ring-out at high %. |

**Jump while holding someone** to leap into the air with them,
then pick an air throw on the way up:

| Button in the air | Throw |
|---|---|
| Heavy, or just land | Falling Powerbomb: drive them into the canvas when you land. The biggest slam in the game. |
| Finisher | Sky Toss: throw them straight up. Chase them with a rising knee. |
| Grab | Air Toss: hurl them across the ring. Great for ring-outs. |
| Strike | Air Suplex: flip them over your head and spike them into the mat behind you. |

The wrestler being held can **mash any button** to break free before the
throw starts. The higher their %, the longer it takes.

### How throws are animated
A throw is two wrestlers moving together. The thrower plays a few poses in
order (for the suplex: clinch, lift, bridge), picked by how far through the
throw they are (`THROW_POSES` in `wrestler_view.gd`). The opponent is carried
along a path and spun (`_carry_offset()` in `wrestler.gd`), and the view lines
their body up with the thrower's hands: `THROW_GRIPS` in `wrestler_view.gd`
says, through each throw, which point on the held body (the waist, the head)
sits on which point of the thrower's pose (the hands overhead, the mat behind
a bridge), in sprite pixels from the poses in `tools/gen_sprites.py`. The move
list in the pause menu uses the same grips. `tests/grapple_frames.gd` saves
key frames of every throw and the pin to check them. To change a throw's
timing, edit its `duration` and `recovery` in the `THROWS` table.

On a pin the pinner dives on, then kneels by their head facing their legs,
chest across their chest, hooking the near leg up (poses `pin_cover` and
`pinned`). Coming in from their feet it's sometimes a cradle instead: rolled
up, legs folded over their head, the pinner kneeling on them (`pin_cradle`,
`cradled`; `Wrestler.CRADLE_CHANCE`). `Wrestler.cover_spot()` places them,
the pinner is drawn in front, and the ref counts past their head.

### Fighting styles
Every wrestler moves their own way. The moves hit exactly the same for
everyone; only the animation changes (`STYLES` in `wrestler_view.gd`):

- **Stance:** brawlers hunch with their fists up (Hank, Tavita, Hollis,
  Mangler, Kahu), giants stand tall with their arms hanging wide (Colossus,
  Magnus), boxers keep their hands at the chin (Gage, Bram, Valor, Chip),
  showmen stand with their hands on their hips (Duke, Rex, Santos, Bigsby,
  Johnny), high-flyers and Silas crouch low (Rayo, Clover, Silas), and the
  Night Warden stands dead still with his head bowed.
- **Walk and run:** Rex, Duke, Tavita, Bigsby and Johnny strut; the giants,
  the Night Warden and Mangler lumber with slow heavy steps; Tavita, Valor and
  Kahu run head down, shoulder first.
- **Strikes:** the jab becomes a knife-edge chop for Rex and Gage (and
  Bigsby's open-hand slap), a double axe handle for Duke, the giants and
  Mangler, a haymaker for Hank, Tavita, Hollis, the Night Warden, Santos and
  Kahu, and a boxer's jab for Valor and Chip. Gage's big boot is a
  superkick. Rex's chop, Bigsby's slap, Gage's superkick, Chip's shuffle,
  Kahu's leaping punch and Colossus's knockout punch use the same frames.
- **Getting up:** Gage, Rayo, Clover and Chip kip up off their backs.
- **Selling:** Gage and Rex fly back from every hit, Hank sells a bit;
  the giants and the Night Warden barely move.

Create a Wrestler's **Moves** tab has a **Fights like** row to borrow any
wrestler's style (or Standard).

### Taunts
The **taunt** button plays to the crowd with your own poses (the ones you
hit at the end of your entrance, sped up): Hank powers up and points, Rex struts,
Valor waves a hand in front of his face, Johnny plays his guitar, the
Night Warden sits up and draws a thumb across his throat. It takes 1.4
seconds and you're wide open the whole time (they can hit or grab you). Finish
it and the crowd gives you a little meter, but only once every 6 seconds.
CPUs taunt now and then while you're down. A made-up wrestler taunts with
the ring pose picked on the Entrance tab.

## Meter, signatures and finishers
Each player has a **meter** under their stocks. It fills as you deal damage
(and a bit when you take it).

1. **Meter full:** **heavy** on the ground does your **signature**, the real
   move of the legend each wrestler is based on (Hurricane Boot, Tightrope Strike,
   the Comeback, Flying Forearm, Rope-Hung DDT...). That spends the meter.
2. **Land the signature** (not blocked) and it plays out as its own short
   show, like a smaller finisher: thinner letterbox bars, the move's name,
   camera angles, slow motion on the big moment and a crowd pop. Hank whips
   them off the ropes and boots them on the way back, Sunny Tavita hits a
   spinebuster and then the elbow off both ropes, Gage's flying forearm
   ends in a kip-up, Vance hangs them in the ropes for a DDT and pounds the
   mat, and so on, one for
   every signature (`scripts/signatures.gd`). It always ends with them back
   on their feet, **dazed, right in front of you**: set up for the finisher.
   Landing it **earns a finisher**. It stays until you use it (or lose a
   stock). The HUD says "FINISHER!" with your button.
3. **Finisher button** (Y on a pad, R / Numpad 5 for the keyboards) throws a
   quick, telegraphed **finisher strike**. It's not an auto hit: they have to
   be in reach (about a lariat's range) and it has to connect. A shield or a
   parry won't stop it, but they can get out of the way: whiff it and the
   finisher is gone ("MISSED!"). You can also press it
   while holding someone. Once it connects there's no escape, and it plays
   as its own
   show: a freeze-frame and flash as it starts, the house lights go down
   with one spotlight on the ring, cameras flash in the crowd, the camera
   swings round to a low angle, slow motion at the top of every leap, and a
   white flash, shockwave and freeze when it lands.

| Wrestler | Finisher |
|---|---|
| Hurricane Hank | **Hurricane Leg Drop**: shrugs off three punches while powering up, wags a finger, three big right hands, Irish whip, big boot on the rebound, cups an ear to both sides of the crowd, runs the ropes and drops the leg (26%) |
| Dazzlin' Duke | **Diamond Elbow from the Sky**: uppercut lays them out, struts to the corner, climbs to the top rope, points to the sky, and comes down elbow first from way up high (25%) |
| El Rayo | **Relampago Swing**: whips them into the ropes, kicks them in the gut so they double over by the ropes, throws up the hand signs ("UNO... DOS..."), slides out to the apron, swings all the way round the top rope to kick them in the face, then springboards back in with a flipping splash (22%) |
| Sunny Tavita | **Sunny Tavita Slam**: ducks their lariat, raises the eyebrow, two jabs, scoops them up across his chest, hoists them high and drives them down, then flexes for the people (24%) |
| The Colossus | **Colossal Chokeslam**: their punches bounce off him, "shhh", a chest chop, then by the throat, up to his full height and down (26%) |
| Magnus the Mountain | **The Giant Sit-Down**: headbutt, two-handed choke, body slam, then sits right down on them (28%) |
| Wee Clover | **Shamrock Splash**: kicks their shin, dances a jig while they hop, chop-blocks them, climbs the corner and frog-splashes them (21%) |
| Silas Graves | **The Serpent DDT**: short-arm clothesline, front facelock, DDT, then fetches the bag from the corner and lays the snake on them (24%) |
| Hard Luck Hollis | **Hard Luck Drop**: kick to the gut, the Hard Luck Drop, then two cans smashed together and a long drink (25%) |
| The Night Warden | **The Nightfall**: gets knocked flat, sits straight up, throat slash, Nightfall piledriver, arms crossed on their chest (27%) |
| Dandy Rex Royal | **Royal Figure Four**: two chops, a strut, begs off, flops on his face, chop block, figure four (24%) |
| The Mangler | **The Mangler Claw**: double-arm DDT, out comes the sock, claw until they pass out (25%) |
| Switchblade Santos | **The Switchblade Edge**: jab, backhand, flicks the toothpick, crucifix lift, parades them round, powerbomb (25%) |
| Golden Gage | **Golden Boot**: forearm, top-rope elbow, kip-up, tunes up the band, superkick (25%) |
| Bram Steele | **The Sharpshooter**: backbreaker, second-rope elbow, then the Sharpshooter (25%) |
| Cap Valor | **The Valor Drop**: two shoulder blocks, "now you see him...", the five-finger shuffle, then up on the shoulders and down (26%) |
| Kahu the Chief | **The Chief's Spear**: leaping punch, pounds the mat, roars, spear (26%) |
| Mr. Bigsby | **The Pink Slip**: the power walk, a slap that spins them round, "YOU'RE DONE HERE!", and a cheap elbow (22%) |
| Chip Bigsby | **Corner to Corner**: shuffle punches, whips them into the corner, climbs the far corner and dropkicks them from across the ring (24%) |
| Jukebox Johnny | **Jukebox Smash**: shakes his hips, serenades the crowd on his guitar, smashes it over their head, then a swinging neckbreaker (23%) |
| Lakeshore Lars | **Lights Out Knee**: two kicks to the chest, "It's clobberin' time!", up on the shoulders, dropped face first onto his knee (25%). His own hold is the Arm-Trap Choke |
| Bjorn Halvorsen | **The Tornado Toss**: a trip to German suplexes (three German suplexes, back and forth), then up on his shoulders, legs swung out, face first (28%). CPU Bjorn picks the German suplex most of the time |
| The Creeper | **Pumphandle Fallaway Slam**: eats a handful of worms, feeds them the rest, then up in the pumphandle and falls back with them (25%) |
| Major Mayhem | **The Drill Clutch**: a salute, two right hands, the Cannonball Clothesline, then the Drill Clutch until they fade out (25%). His own hold is the Drill Clutch |
| Vance Vandal | **Snap**: a kick puts them down, he coils on the mat, and when they get up, the Snap out of nowhere (25%) |
| The Wildfire | **Press and Splash**: shakes the ropes, clothesline, Gorilla Press, drop, splash (26%). Enters with the new Sprint entrance |
| Royce Ransom | **The Ransom Drop**: spits water into the lights, a sledgehammer to the gut, then the Ransom Drop (26%) |
| Shimmer | **The Final Bow**: presents himself to the crowd, an uppercut, then across his back and down on top of them (24%) |
| Inferno | **Inferno Chokeslam**: an uppercut, both arms up and down to set the ring posts on fire, then by the throat and the chokeslam (26%). Signature: the flying clothesline off the top. Sits up like the Night Warden |
| Brakus the Brute | **The Brute Bomb**: a clothesline, thumbs up, thumbs down, then up high and a sit-out powerbomb (26%). Signature: the spinebuster |
| Gold Medal Gus | **The Gold Medal Slam**: "It's true! It's damn true!", up on the shoulders, spun out into the slam, then the Ankle Lock (25%). Signature: rolling German suplexes. His own hold is the Ankle Lock |
| Ziggy Rush | **The Sky Bomb**: kick to the gut, Twister, up the corner, the guns, Sky Bomb (25%). Signature: corner somersault |
| Mo Rush | **Twister**: kick to the gut, "GONE!", Twister, more "GONE!" (24%). Signature: the Side Slam |
| Iron Ike | **The Jackhammer**: a clothesline, a snort, held upside down up there, and dropped forward. Who's next? (27%). Signature: the spear |
| Nightwatch | **Night Drop**: a right hand, "It's showtime!", the inverted DDT, then the Nightlock (25%). Signature: the Night Splash in the corner. His own hold is the Nightlock |
| Ryu Ishida | **Ishida Knee**: a kick, the wobbly "come on!", on his knees across the ring, then a running knee to the head (25%). Signature: corner shake in the corner |
| Buddy Boone | **The Cosmic Elbow**: shakes it, three bionic elbows, then up the corner and an elbow off the top (24%). Signature: the roundhouse elbow |
| Kenny Kestrel | **Kestrel Crossbody**: two chops, up the corner, flying crossbody off the top (24%). Signature: three chops and an arm drag |
| The Big Spender | **Big Spender Sleeper**: "Everybody's got a price!", the laugh, two right hands, then the sleeper from behind until they fade (25%). Signature: the fist drop. His own hold is the Big Spender Sleeper |
| Gary Gleam | **The fisherman suplex**: "Absolutely flawless!", a slap, then the fisherman suplex, bridged (25%). Signature: the neck snap |
| Big Takumi | **The Banzai Drop**: a clothesline, a slow climb to the second rope, and he sits on them (27%). Signature: the Samoan drop |
| The Grand Vizier | **The Camel Clutch**: "Make him humble!", a boot to the gut, stomps, then the Camel Clutch (25%). Signature: the gutwrench suplex |
| Trent Lightning | **The Lightning Drop**: kick to the gut, then a leg over their head and he sits out (24%). Signature: the flying forearm |
| The Forge | **The Forge Crush**: clubbing blows, a long bearhug, then across his knee (25%). Signature: the short-arm clothesline |
| Ozzie Steele | **The Spinning Heel Kick**: a missile dropkick off the top, kip up, spinning heel kick (24%). Signature: the enzuigiri. His own hold is the Sharpshooter |
| Big Ben Barker | **The Running Powerslam**: a long delayed suplex, then scooped up and run into the powerslam (25%). Signature: the spinebuster |
| Kwame Coast | **Island Kick**: a dance, then a jumping spinning kick to the head (24%). Signature: the SOS |
| Big Bruno | **The Big Finish**: straps down, up on his shoulders, sit-out side slam (26%). Signature: the belly-to-belly |
| Felix Ferrell | **Felix Twist**: a facelock, up and round, tornado DDT (24%). Signature: the Honor Roll |

Each finisher is a timeline of poses and positions in `scripts/finishers.gd`,
with "beats" (smaller hits, rope rattles, bumps on the canvas), on-screen
"calls", slow-motion windows and a "rope" setting for ones that use the
ropes. They're easy to tweak or add to. Signals for sound and the crowd (on
each Wrestler): `meter_changed`, `signature_landed`, `finisher_ready_changed`,
`signature_started`, `finisher_started`, `finisher_beat`, `finisher_call` and
`finisher_impact`.

## Hit effects
Every strike flashes where it connects (`scripts/impact_fx.gd`): a pixel
starburst and shockwave ring, sparks, and a pop of light, all bigger for
heavier hits, with a blue spark on a block. Slams send a shockwave across
the canvas. Hitstop grows with damage (a lariat freezes about 0.15s), the
camera kicks in on big hits, the one getting hit snaps back, big launches
spin, and spears, dives and launches leave afterimages. The `struck` signal
on Wrestler says where a hit landed.

## Blood
With **Blood** on (Settings > Gameplay), a chair shot, a table, barbed wire,
a staple gun or a hard crash into the barricade can bust someone open, and
so can a finisher or a really big hit (more often in the hardcore matches).
**Hardcore Only** leaves out the finishers and big hits; **Off** turns it off.
Once someone's cut, every hit opens it up more: a few streaks down the face
first, then a crimson mask running down the chest. It drips onto the mat and
sprays off them when they're hit. It's only looks (`scripts/blood.gd`).

## After the bell
The winners celebrate (`scripts/celebration.gd`): everyone stops fighting,
and once the winners are on their feet they play to the crowd with their own
entrance poses, then raise their arms, with the camera in close and the crowd
cheering. A title win, a tournament final or a big show's match in Career
brings confetti and fireworks in the winner's pyro color (a new champion
holds the belt up instead of posing).

## The ring
**Ring & Belts** on the title menu designs your own ring: turn on **Use My
Ring**, then pick a color for the mat, apron, apron trim, apron writing, each
of the three ropes, the ring posts and the turnbuckle pads, and type your own
writing for the front of the apron (Vs and Tournament; Career and Story keep
their show's name). A drawing of the ring shows it as you go. It's saved in
`user://ring_design.cfg` (`scripts/ring_design.gd`), and used in every venue
while it's on (a Barbed Wire match still has wire for ropes).

## Items: chairs, tables and ladders
Every 7 to 12 seconds an item drops into the ring (or out on the floor).
Turn them off with **Items** on the Vs screen.

- **Steel chair:** lies folded flat on the mat. Walk up to it and press
  **grab** to pick it up. **Strike** winds up and swings it over and down (a
  big hit, wherever the chair actually lands), **heavy** throws it across the
  ring, **grab** drops it. It bends after a few shots and then breaks. You
  drop it if you get hit.
- **Table:** drops in **folded up**. **Grab** next to it to pick it up and
  **grab** again to set it up in front of you. Carrying it, **strike** is a
  table shot and **heavy** throws it. Set it up in a **corner** and it stands
  against the turnbuckle: **Irish whip** someone into that corner and they go
  through it. Slam someone onto a standing table (suplex, press, DDT,
  powerbomb, leg sweep, or any hit that knocks them flat) and they go
  **through the table**: extra damage, extra time on the mat, a beat of slow
  motion and a big pop. Knock someone **flying** into it (a big strike, or
  off a ladder or the top rope onto it) and they go through it too. Grab
  someone who's down next to a table and press **Up + Grab** to lay them on
  it, then leg drop them through it. Dive off the top onto it and **miss**,
  and you go through it yourself. It snaps in two and the splinters stay on the floor.
- **Ladder:** drops in **folded up** too. **Grab** to carry it (strike swings
  it, heavy throws it), **grab** again to open it up into an A-frame. Set it
  up by the **ropes** and it leans on them, or in a **corner**: **Irish whip**
  someone into it and they smack into the steel. Open, walk up to either side
  and press **jump** to climb that leg, **up/down** to go up and down, **jump**
  to dive off the top. **Hit the ladder** (three jabs, or one dropkick) and it
  topples over: whoever's on it gets thrown off and hurt (worse the higher they
  were), and anyone it lands on gets flattened.

**The higher you dive from, the harder you hit.** An air attack that lands
after a long fall does up to 2.5 times the damage, and a big one flattens the
other wrestler. A normal double jump isn't high enough; you need a ladder.
Tune it with the `HIGH_DROP_...` and `LADDER_DIVE_BONUS` constants in
`wrestler.gd`, and the item numbers at the top of `item.gd`.

## Pins and submissions
Both work on an opponent who is down on the mat after a knockdown.
- **Down + grab** goes for the **pin**. The ref counts 1, 2, 3. The wrestler
  being pinned mashes any button to kick out; the more damage they've taken,
  the more presses it needs. Kick out and the pinner gets shoved back. At 3,
  the pinned wrestler loses a **stock** (in Training the bag just resets).
- **Grab** puts them in a **ground hold**, by the **head** or the **legs**
  depending on which end of them you're standing at. Walk to **drag** them
  across the mat. They mash to wriggle free (it lasts longer at high %), and
  a bar over their head shows how close they are.
  From the hold:
  - **Grab** again **pulls them up** into a normal standing hold, ready for
    any throw (suplex, DDT, Irish whip...).
  - **Strike** punches them while they're down. Each punch sets back their
    escape a little.
  - **Heavy** cranks a **submission**: your own hold with no direction (each
    wrestler has one, and it hurts more and makes them tap sooner),
    **side + heavy** for the figure four, **up + heavy** for the crossface.
    It keeps adding damage while they mash to escape. Escape and it's a
    **reversal**: the attacker gets knocked down. Hold on long enough and
    they **tap out** and lose a stock.
  - **Down + grab** goes for the pin.
  Wait too long and they get free and stand up.
- **Rope breaks** (standard and tag matches): a pin or submission on someone
  with a foot on the ropes is broken by the ref. Stuck in a submission, push
  toward the ropes to crawl there, dragging the attacker along.
- A bar under the wrestlers shows how close the escape is.
- The CPU walks over to pin or submit anyone who's down, and mashes out of them.
- Tune it with the `PIN_...`, `SUB_...` and `GROUND_...` constants in `wrestler.gd`.

## Dragging
Walk while you're holding someone to **drag** them around the ring (slowly,
and slower still if they're heavy). They can't be dragged through the ropes.
How long you can hang on depends on them: about 1.3 s fresh, longer the more
damage they've taken, and longer again if you grabbed them while they were
dizzy (or slumped in a corner) or pulled them up off the mat. Mashing still
gets them out sooner. Tune it with `HOLD_TIME...`, `HOLD_..._BONUS` and
`DRAG_SPEED` in `wrestler.gd`.

## Irish whips and the corners
- Grab, then **grab** whips them into the ropes, in any of **8 directions**
  (the stick picks it): straight ahead with no direction, left or right,
  up or down the ring into the back or front ropes (they bounce back to
  you), or a **diagonal** into that corner's **turnbuckle**, where they slump
  for a moment.
- Coming back off the ropes, **grab** them for a **back body drop**, or
  **down + grab** for a **spinebuster** (or meet them with a lariat).
- Slumped in the corner: run at them with a running lariat or spear for a
  **corner splash** (more damage, they crumple out), or grab them and press
  strike for a **superplex** off the top.

## Wear and comebacks
- The more damage you've taken, the slower you walk (down to 80% at 150%).
- Kick out of a pin or reverse a submission above 120% and you're **fired
  up**: the crowd pops, you get meter, and for 6 seconds you're faster and
  hit harder.
- **No-sells** (rare): fired up, a strike has about a one-in-three chance
  of bouncing off you (once per comeback). You stand tall, take almost no
  damage, and the striker reels long enough for a free hit. The Colossus and
  Magnus do it now and then too, but only while they're still fresh (under
  90%). The Night Warden sometimes sits straight up after a knockdown instead.
  15 seconds between no-sells. CPUs do all of it as well. Tune it with the
  `NO_SELL_...` and `SIT_UP_...` constants, and `"no_sell"` / `"sits_up"` in
  `roster.gd`.
- Tune it with the `CORNER_...`, `WEAR_...` and `COMEBACK_...` constants,
  and the `SUBMISSIONS` table, in `wrestler.gd`.

## Knockdowns
Slams (suplex, press, DDT) bounce the other wrestler off the canvas, and they
stay down **face up or face down**. So does anyone launched hard enough who
lands without jumping or attacking first.

- **The higher your %, the longer you stay down** (about 0.5s at 0%, up to 2.5s).
- **Mash any button** to get up sooner.
- While someone is down, only **low attacks** reach them: the **stomp**,
  **elbow drop**, **leg drop**, dropkick or spear. Jabs and lariats go right over them.
- Getting up gives a moment of safety, but at **150% or more** you get up
  **groggy** (dizzy) for almost a second.

All the numbers are the `DOWN_TIME...`, `SLAM_BOUNCE...` and `DIZZY...`
constants near the top of `wrestler.gd`.

**Shields** block strikes but slowly shrink while held and when hit. If one
breaks, that wrestler is dizzy for 2 seconds. So the rock-paper-scissors is:
strikes beat grabs (they're faster), shields beat strikes, grabs beat shields.

**Parries**: *tap* shield just as a strike lands (within `PARRY_WINDOW`, 0.1 s
of the press) and it's parried: no damage, the striker reels for
`PARRY_STAGGER` (0.75 s, a free hit) and you get a little meter. Tap it and
let go with nothing coming and you're off balance (`State.PARRY_WHIFF`) for
`PARRY_RECOVERY` (0.35 s). Holding shield past `PARRY_TAP` (0.2 s) is the old
block, with no whiff. Finishers can't be parried or blocked (the finisher
strike goes straight through a shield; you have to dodge it), and grabs and throws go through as
before. CPUs parry now and then: the `"parry"` chance in `CpuBrain.SETTINGS`
(3% of strikes on Easy, 10% Normal, 25% Hard). Tested by `tests/parry_test.gd`.

**Air dodge**: knocked up into the air (being juggled), press **Shield** to twist
out of it: `AIR_DODGE_INVINCIBLE` (0.4 s) where nothing touches
you, and you land on your feet. Hold a direction to drift that way. Once per
trip into the air, and not before `AIR_DODGE_AFTER` (0.12 s) into the hit.
Tested by `tests/air_dodge_test.gd`.

**Ground dodges**: holding shield, push a side to **roll** that way
(`ROLL_TIME` 0.45 s, `ROLL_SPEED` 480) or down to **spot dodge** on the spot
(`SPOT_DODGE_TIME` 0.32 s). Both are `State.DODGE`: untouchable for
`DODGE_INVINCIBLE` (0.26 s), then open until they end, so a read punishes
them. Already holding the direction when you put shield up is just a block,
like Smash. CPUs don't dodge yet. Tested by `tests/dodge_test.gd`.

**Right stick pin**: flick the right stick down next to someone lying on the
mat and it's the pin (like the 2K games); anywhere else it's still the leg
sweep. Down + Grab still pins too.

Buttons pressed up to `INPUT_BUFFER` (0.15 s) early, say while landing or
coming out of a move, still count.

**Sprinting**: running on your own (hold Run, or double-tap) is a sprint, not
an Irish whip: it builds up speed, steers toward or away from the camera, and
stops when you let go. Only bouncing off the ropes (or getting whipped) locks
you into a run.

**Reversals**: press grab within `GRAB_REVERSAL_WINDOW` (0.2 s) of being
grabbed and the hold is turned around. Once you're held, press the *same
button* that picked their throw within `REVERSAL_WINDOW` (0.25 s, or 80% of a
quick throw like the whip) and you counter: you throw them instead
(`Wrestler.REVERSALS`: Strike = German suplex / superplex, Heavy = DDT, Grab =
Irish whip or the back body drop / spinebuster off the ropes, Shield = hip toss,
Finisher = gorilla press). One guess per window: a wrong button, or a press
within `REVERSAL_MASH_GAP` (0.25 s) of the one before (mashing), doesn't count.
Finishers, air throws and counters can't be reversed. A reversal gives
`REVERSAL_METER`, pops the crowd (the `reversal` signal) and can fire up a
comeback. CPUs: the `"reversal"` chance in `CpuBrain.SETTINGS` (4% Easy, 12%
Normal, 30% Hard, divided by story `calm`). **Reversal Prompts** (pause menu,
saved in `user://options.cfg`) shows the button over your head during the
window. Tested by `tests/reversal_test.gd`.

## Match rating
Every match (not Training) gets a star rating, 0 to 5 in quarter stars, shown
in the top-right corner as it goes. It only ever goes up. Points come from:

- **Variety:** each new move is worth a lot; landing the same one again is
  worth less every time. Big slams and throws count extra.
- **Near falls:** a kick-out is worth more the later the count, and kicking
  out of a finisher is the biggest pop there is.
- **Reversals, comebacks, rope breaks, signatures and finishers.**
- **Spots:** high flying, tables, announce tables, the cage and the Cell.

Stars come slower near the top, so five stars takes a real match. When it
ends, a card shows the final rating and the best moments. The final rating
also looks at how even it was: an even fight gets a quarter star more, a
squash loses half a star. During a match there are no control reminders on
screen (the pause menu's move list has them); Steel Cage, Satan's Shed,
Backstage and story fights show one line on how to win for a few seconds.

## Sound
The bumps and the ring bell are real recordings made in a wrestling ring
(credited in `audio/CREDITS.txt`). Everything else was made for this game by
the scripts in `tools/audio/`.

- **Hits and moves:** every strike whooshes when you swing and lands with a
  light, medium or heavy smack (picked by its damage). Slams boom off the
  canvas and rattle the ring's springs, ropes twang, shields thud and shatter,
  and steel chairs CLANG. Effects pan left/right with where they happen.
- **The crowd** murmurs between moves, cheers big hits, "ooohs" at nasty
  slams and erupts on KOs. It gets louder the fuller either wrestler's meter
  is (and the more action there's been), and when someone's close to a full
  meter the whole arena claps and stomps in time.
- **The ring announcer** counts the match in ("Three! Two! One! Go!"), reacts
  to slams, chair shots, tables, KOs, signatures and finishers, calls the
  pin count along with the referee's hand on the mat, kick outs, submissions,
  tap outs and reversals, warns of the last stock, and calls the winner: "That's the match! And your winner... Hurricane Hank!"
- **Music:** a menu theme, and an entrance theme for each wrestler that plays
  on character select while your cursor's on them. The winner's theme plays
  them out after the match.

Volumes are on four buses (Music, SFX, Crowd, Voice): `Audio.set_volume("Music", 0.5)`
turns the music down, and it's saved. The defaults are in `BUSES` at the top of
`scripts/audio.gd`.

To change a sound, edit its function in `tools/audio/` and run the script
(needs Python with numpy, scipy and soundfile, plus ffmpeg):

```
python3 tools/audio/sfx.py     # effects   -> audio/sfx/*.wav
python3 tools/audio/ring_recordings.py  # then the real bumps and bell over them (see the top of the file)
python3 tools/audio/crowd.py   # the crowd -> audio/crowd/*.ogg
python3 tools/audio/music.py   # themes    -> audio/music/*.ogg
python3 tools/audio/voice.py   # announcer -> audio/voice/*.ogg (see the top of the file)
```

Or just drop your own file in with the same name. Sounds with `_1`, `_2`...
on the end are variants; the game picks one at random each time.

## How it's put together

**The big idea:** the game runs in 2D and is shown in 3D.

- The `Gameplay` node in `main.tscn` is a normal flat 2D game: the wrestlers,
  ring and floor, with all the physics, moves and hitboxes. It's hidden while
  you play (F1 shows it).
- The `Arena` node (`scenes/arena.tscn`) is what you see. It builds a 3D ring
  that matches the 2D one, shows each wrestler as a pixel-art sprite that copies
  its 2D twin every frame, and runs the camera. 100 pixels in 2D = 1 meter in 3D.

So **to change how the game plays, edit the 2D side**, and **to change how it
looks, edit the 3D side**. Fighting games are often built like this because
2D physics is simpler and more predictable. Moving toward and away from the
camera is a `depth` number on top of the 2D physics (see "Depth" below).

| File | What it does |
|---|---|
| `scenes/menu.tscn` + `scripts/menu.gd` | The main menu and the Vs setup screen. |
| `scripts/game_settings.gd` | Remembers the menu choices (mode, Human/CPU slots, stocks, which controller is which) between scenes. It's an autoload called `GameSettings`. It also makes Players 3 and 4's `p3_`/`p4_` controls (Player 2's controller buttons, on their own pads). |
| `scripts/tournament.gd` | Tournament mode's bracket: the entrants, who plays who, who won, and each bout's lineup for `main.gd`. |
| `scenes/bracket.tscn` + `scripts/bracket.gd` | The bracket screen between bouts, and the champion screen. |
| `scenes/main.tscn` + `scripts/main.gd` | The match: ring and floor layout, HUD, countdown, KOs, the winner screen, and the Training mode bag and combo counter. |
| `scripts/replay.gd` | Instant replay: records what the 3D views look like every frame (plus hit flashes and afterimages) and plays it back while the game is paused. |
| `scripts/highlight_store.gd` | Saved highlights on disk: writing, listing, deleting and loading them (`user://highlights/`). |
| `scripts/highlights_screen.gd` | The menu's Highlights screen: the list, playing one back, deleting. |
| `scripts/pause_menu.gd` | The pause menu: move list with animated hitbox previews (drawn straight from the move data in `wrestler.gd`), the hitbox toggle, and Training's weapon drops. |
| `scripts/item.gd` + `scripts/item_view.gd` | Chairs, tables, ladders and the backstage weapons (`WEAPONS` holds each one's damage and how many shots it lasts): how they fall, get carried and thrown, set up (folded, open, in a corner, on the ropes) and break, plus the weapons' 3D sprites. `main.gd` drops them in. |
| `scripts/table_view.gd` / `scripts/ladder_view.gd` / `scripts/splinters.gd` | The table and the ladder as 3D models (folding legs, leaning, snapping in two), and the wreckage that flies and stays on the floor. `tests/tables_test.gd` tests setting them up and the spots, `tests/tables_showcase.gd` records a clip. |
| `scripts/cpu_brain.gd` | The computer player. It "presses buttons" for a wrestler, so CPUs use exactly the same moves as people. The `SETTINGS` table at the top holds each difficulty's reaction time, shield and mash chance and mistake rate. It also knows the match types: tagging out when tired, throwing people toward the nearest ropes in Over the Top, and going for the ladder in the Cash Grab. |
| `scenes/wrestler.tscn` + `scripts/wrestler.gd` | One wrestler: movement, every move, grabs, throws, rope bounces, knockback, stocks and respawning. Both players use this scene. |
| `scripts/stage_block.gd` | The 2D ring (with ropes) and ringside floor, plus the solid props you can stand on (announce tables; backstage, crates and road cases). `main.gd` places the props (`_build_venue()`), and breakable ones give way when someone's slammed on them. Each prop gets its own physics layer, so standing on one doesn't bump you into another behind it. |
| `scenes/arena.tscn` + `scripts/arena.gd` | The 3D arena: builds the ring, ropes, floor and crowd. Lights, fog and blur are nodes in the scene you can tweak. |
| `scripts/venue.gd` | The venues (gym, TV arena, big show arena, stadium): crowd size, lights, sky, and what's built round the stands. |
| `scenes/wrestler_view.tscn` + `scripts/wrestler_view.gd` | One wrestler's pixel sprite, shadow, shield bubble and name tag. Picks the sprite frame from what the wrestler is doing. |
| `scripts/story.gd` | Story mode's shared tools: dialogue box, camera shots, skipping, puppets, the TV overlay, the belt, the gunshot, end cards. |
| `scripts/story_chapter_1.gd` / `_2.gd` / `_3.gd` | The chapters: the street ambush and the gang's "two at a time" fighting; the hospital, the Hardcore Gun Match (and Hank's CPU going for the gun) and the coffin; the vacant title and the Night Warden. |
| `scripts/story_bout.gd` | `StoryBout`, the base for chapters 4 to 22: the cast, falls, mid-match twists and run-ins, ringside entrances. |
| `scripts/story_chapter_4.gd` to `_22.gd` | The rest of Story (see Story mode above). Chapter 22 re-dresses seven bodies as 21 Royale entrants. |
| `scripts/story_puppet.gd` / `scripts/story_sets.gd` | Cut-scene-only characters (a sprite that poses and walks), and the sets: hospital room, office, locker room, parking lot, coffin, turnbuckle flames, beer truck, stretcher, confetti, movie set. |
| `scripts/street_set.gd` | The story's night street: shop fronts, a parked car, streetlamps, the wall and the fence. |
| `tools/gen_story.py` + `tools/audio/story_sfx.py` | Draw the story's sprites (Cole, the Wrecking Crew, the boss, the ref, Cap Valor, the Night Warden, the belt, the mic, the pistol), and make the gunshot and the gong. |
| `tests/story_test.gd` / `tests/story_chapters_test.gd` / `tests/story_showcase.gd` | Test chapter 1, and chapters 2 and 3 (the scenes, loading and firing the gun, the CPU going for it, the title match, losing and trying again), and record a clip of any chapter. |
| `tests/story_road_test.gd` / `tests/story_timing.gd` | Play chapters 4 to 22 through (opening, the match, every twist, the ending, losing and trying again), and time every cut-scene in chapters 1 to 3 (none over a minute). Pass chapter numbers to `story_road_test.gd` to run only those. |
| `scripts/ring_camera.gd` | Follows both wrestlers, zooms out when they're apart, shakes on big hits. |
| `scenes/creator.tscn` + `scripts/creator.gd` | Create a Wrestler: the editor screen, its options (colors, sizes, stat points) and saving. |
| `scripts/roster.gd` | The built-in wrestlers, plus loading and saving made-up and edited ones (`Roster.info()`, `Roster.ids()`, `Roster.sheet()`). |
| `scripts/sprite_maker.gd` | Draws a full sprite sheet from a look, in the game (the same drawing as `tools/gen_sprites.py`). |
| `scripts/entrance.gd` | Ring entrances: the walk-out, music, lights, pyro and the name card. |
| `scripts/titles.gd` / `scripts/belt_prop.gd` | The title belts: what they look like, who holds them (Career, or the saved Vs champions), and a belt held up over someone's head. `tests/titles_test.gd` tests them, `tests/titles_showcase.gd` records a clip. |
| `tests/outfits_test.gd` | Test the outfits: everyone has some, picking them on character select, the match wearing them (and mirror matches), and saving them in Create a Wrestler. |
| `tests/creator_test.gd` / `tests/creator_pad_test.gd` / `tests/entrance_test.gd` / `tests/creator_showcase.gd` | Test Create a Wrestler (drawing, saving, character select, editing and resetting a built-in, using it with a controller) and the entrances (skipping, tag team, rematches), and record a clip of both. |
| `art/` | Placeholder sprite sheets and crowd. See `art/README.txt` to swap in your own pixel art. |
| `tools/gen_sprites.py` | The Python script that drew the placeholder art (optional). |
| `tools/gen_weapons.py` | Draws the backstage weapon sprites (pipe, kendo stick, trash can, extinguisher, staple gun, barbed wire bat and board). |
| `scripts/audio.gd` | All the sound: effects, crowd, announcer, music and volume buses. It's an autoload called `Audio`. Menu buttons click on their own. |
| `scripts/match_rating.gd` | The star rating: listens to the wrestlers' signals, draws the stars in the corner and the final card. `main.gd` adds one. |
| `scripts/match_rules.gd` | The rules for Ten Count (the referee's count), Iron Man (the clock and the falls), Tap Out, Tables Ladders & Chairs (setting up the ring), the Gauntlet (bringing out the next opponent), the Triple Threat / Four Corners / Tornado Tag (first fall wins, break-ups), No Holds Barred (the trip backstage), the Casket Match (the lid), the Chamber (the pods), the Staple Gun and Barbed Wire matches, Falls Count Anywhere (the trip backstage) and Hardcore (the weapons). `main.gd` adds one for those match types. |
| `scripts/count_out.gd` | The referee's count-out and weapon DQs in standard-rules matches (`CountOut.TYPES`), and which match types let you pin outside the ring (`CountOut.PINS_ANYWHERE`). `tests/count_out_test.gd` tests both, plus Falls Count Anywhere and Hardcore. |
| `scripts/match_audio.gd` | Listens to a match (wrestler signals, plus watching their states) and decides what to play and how excited the crowd is. `main.gd` adds one. |
| `audio/` + `tools/audio/` | The sound files, and the Python scripts that generated them. |
| `tests/sim_test.gd` | An automated test that plays a few moves and checks the results (see below). |
| `tests/mode_test.gd` | Tests the menu, CPU vs CPU matches, CPUs getting back to the ring, controller mapping and Training mode. |
| `tests/pad_controls_test.gd` | Tests the controller: the default pad layout, Xbox / PlayStation / Switch button names, the round dead zone and 8-way stick, Run, right-stick strikes, rebinding triggers and the Pad Layouts. |
| `tests/throw_showcase.gd` | Every throw once, in slow motion. Record it the same way as the demo match. |
| `tests/grapple_frames.gd` | Key frames of every throw and the pin, cropped close, as contact sheets: `xvfb-run -a godot -s tests/grapple_frames.gd -- /abs/out/dir [throw ...]`. |
| `tests/items_test.gd` | Tests chairs (pick up, swing, throw, drop when hit), tables (slammed through) and ladders (climb, dive, height bonus). |
| `tests/items_showcase.gd` | Records a clip of the items. |
| `tests/moves_showcase.gd` | Every directional move and air throw, with its input on screen. |
| `tests/pause_test.gd` | Tests the pause menu: pausing, every move list preview, the hitbox toggle and dropping weapons in Training. |
| `tests/replay_test.gd` | Tests the instant replay: recording, playback, scrubbing, speeds, cameras, and putting everything back after. |
| `tests/replay_showcase.gd` | A clip of the instant replay after a CPU match. |
| `tests/highlights_test.gd` | Tests saved highlights: Save Highlight, big moments saving themselves, the cap, and the Highlights screen. |
| `tests/highlights_showcase.gd` | A clip of saving a highlight and watching it from the menu. |
| `tests/pause_showcase.gd` | Screenshots (or a clip) of the pause menu and move list. |
| `tests/depth_test.gd` | Tests moving around the ring: walking in depth, the front and back ropes, rolling out the back, the apron and barricades, lining up hits, knocking someone over the front ropes, and the four turnbuckles. |
| `tests/depth_showcase.gd` | Records a clip of moving around the ring, then a CPU match. |
| `tests/arena_test.gd` | Tests the barricades and wall crashes, the announce tables, the Steel Cage (climbing, being knocked off and dragged down, climbing over, the door) and the Backstage Brawl (weapons, the extinguisher, crates, road cases), and has CPUs finish a cage match and a backstage brawl. Run it with `--fixed-fps 60`. |
| `tests/arena_showcase.gd` | Records a clip of the arena, the Steel Cage and the Backstage Brawl. |
| `tests/shed_test.gd` | Tests Satan's Shed: the walls, the walk-through door, climbing onto the roof, getting thrown off it and slammed through it (and the roof holding at low %), jumping off on purpose, a pin on the roof, and a CPU match to a finish. Run it with `--fixed-fps 60`. |
| `tests/shed_showcase.gd` | Records a clip of Satan's Shed. |
| `scripts/tag_teams.gd` | The real tag teams (names, members, double-team finisher, entrance) and the stables. `tests/tag_teams_test.gd` tests them, `tests/tag_team_showcase.gd` records the finishers. |
| `tests/match_types_test.gd` | Tests Tag Team, Over the Top, Cash Grab and 4-way matches, and has CPUs play each to a finish. Run it with `--fixed-fps 60` so the CPU matches go fast. |
| `tests/interference_test.gd` / `tests/interference_showcase.gd` | Tests faces and heels and run-ins (the menu setting, who runs in and who they help, no pinning them, leaving, a CPU match with one), and records a clip of one. Run it with `--fixed-fps 60`. |
| `tests/multi_man_test.gd` | Tests the Triple Threat, Four Corners and Tornado Tag: the menu filling their slots, first pin wins, breaking up a pin (by hand and by a CPU), and CPU matches of both to a finish. Run it with `--fixed-fps 60`. |
| `tests/new_match_types_test.gd` | Tests Ten Count, Iron Man, Tap Out, Wood & Steel and the Gauntlet, plus a CPU match of each to a finish. Run it with `--fixed-fps 60`. |
| `tests/hardcore_types_test.gd` | Tests No Holds Barred, the Casket Match, the Chamber, the Staple Gun and the Barbed Wire rules. `tests/hardcore_cpu_test.gd` has CPUs play each to a finish (`ONLY=casket` runs just one). Both with `--fixed-fps 60`. |
| `tests/match_types_showcase.gd` | Records a clip of the three match types. |
| `tests/demo_match.gd` | A scripted demo match. Record a video of it with `godot --write-movie demo.avi --fixed-fps 60 -s tests/demo_match.gd`. |

### The ideas worth knowing
- **States.** A wrestler is always in exactly one state (normal, attacking,
  shielding, holding, being grabbed, and so on). Each has its own
  `_state_...()` function in `wrestler.gd`, so you can read one at a time.
- **Moves are data.** Every attack and throw is an entry in the `MOVES` and
  `THROWS` tables at the top of `wrestler.gd`. Change startup, damage,
  knockback or launch angle there to rebalance, or copy an entry to make a new move.
- **Hitboxes and hurtboxes.** Each wrestler has a `Hurtbox` (where they can be
  hit, green outline) and a `Hitbox` (where their attack lands, red outline, or
  purple for grabs). The hitbox moves to the current move's spot, and a hit
  happens when it overlaps the other wrestler's hurtbox. Turn the outlines off
  with **Show Hitboxes** on each wrestler in `main.tscn`.
- **Knockback.** `launch speed = (base_knockback + percent × knockback_growth) ÷ weight`.
  That one line is what makes the game Smash-like.
- **Ropes** aren't physics objects. `_check_ropes()` in `wrestler.gd` checks
  whether you just crossed a rope line while your feet were below the top rope,
  and if so pushes you back and decides what happens (bounce, run, or stop).
  Tune them with the `ROPE_...` constants. `_check_depth_ropes()` does the
  same for the front and back ropes.
- **Depth.** The physics is still 2D (left/right and up/down), so Godot's
  collision handles floors and walls. On top of that every wrestler and item
  has a `depth` (pixels toward the camera, 0 = the middle of the ring), moved
  by hand in `_move_in_depth()`. The ring's collision (layer 2) only applies
  to a wrestler while they're within the ring's depth (`_update_stage_collision()`),
  which is how you can walk off the front or back of it. Hits check depth too
  (`HIT_DEPTH`). Each `StageBlock` has a `depth` you can change in the Inspector;
  the 3D arena is built from it.
- **Teams.** Every wrestler has a `team` number (everyone's on their own in
  Standard). Hits and grabs only land on someone from another team, and each
  wrestler's `opponent` is simply the nearest foe, which is what the CPU and the
  finisher go after.
- **Match events.** `main.gd` emits `tag_made`, `entrant_entered`,
  `wrestler_eliminated`, `briefcase_reach_started`, `briefcase_won` and
  `match_ended`, so sound and announcer calls can hook in without touching the rules.
- **Physics layers:** 1 floor, 2 ring, 3 fighters, 4 hitboxes, 5 hurtboxes.

## Menu look
Every menu shares one theme, `ui/theme.tres`, set as the project's theme
(Project Settings > GUI > Theme > Custom), so new screens get it for free:

- **Fonts:** Barlow Condensed for text and buttons, Anton for big titles (both
  free, SIL Open Font License, in `ui/fonts/`). Give a Label the title font with
  `label.theme_type_variation = &"Title"`.
- **Buttons:** slanted plum plates; the one the controller is on turns gold.
- **Background:** `scripts/ui_backdrop.gd` draws the arena behind the menus
  (spotlights, the crowd, the ring ropes). Use it as a screen's `Background` node.

The theme is built in code in `scripts/ui_style.gd` (colors, fonts, boxes).
After changing it, rebuild the file with `godot --headless -s tools/make_theme.gd`.
Screenshots of every menu: `xvfb-run godot --rendering-driver opengl3 -s tests/menus_showcase.gd -- /abs/out/dir`.

## Running the tests
From this folder, with Godot on your PATH:

```
godot --headless -s tests/sim_test.gd
godot --headless -s tests/mode_test.gd
godot --headless -s tests/items_test.gd
godot --headless -s tests/audio_test.gd
godot --headless -s tests/tune_up_test.gd
godot --headless -s tests/depth_test.gd
godot --headless -s tests/finisher_test.gd
godot --headless --fixed-fps 60 -s tests/match_types_test.gd
godot --headless --fixed-fps 60 -s tests/new_match_types_test.gd
godot --headless --fixed-fps 60 -s tests/multi_man_test.gd
godot --headless --fixed-fps 60 -s tests/arena_test.gd
godot --headless --fixed-fps 60 -s tests/story_test.gd
godot --headless --fixed-fps 60 -s tests/rating_test.gd
godot --headless --fixed-fps 60 -s tests/story_chapters_test.gd
godot --headless --fixed-fps 60 -s tests/story_timing.gd
godot --headless --fixed-fps 60 -s tests/story_unlock_test.gd
godot --headless --fixed-fps 60 -s tests/career_test.gd
godot --headless -s tests/career_balance.gd
godot --headless --fixed-fps 60 -s tests/story_tag_partner_test.gd
godot --headless --fixed-fps 60 -s tests/story_road_test.gd
godot --headless -s tests/creator_test.gd
godot --headless -s tests/creator_pad_test.gd
godot --headless --fixed-fps 60 -s tests/entrance_test.gd
godot --headless --fixed-fps 60 -s tests/titles_test.gd
godot --headless -s tests/entrance_custom_test.gd
godot --headless -s tests/my_music_test.gd
godot --headless --fixed-fps 60 -s tests/taunt_test.gd
```

It plays through walking, double jumps, a jab, a blocked lariat, a grab
through a shield, a suplex, a gorilla press, mashing out, a barricade crash, a pinfall taking a stock,
rope bounces, an Irish whip into a lariat, knockdowns (face up and face down,
time down at low and high %, mashing, elbow drops on a downed wrestler), rolling out to ringside and back,
getting knocked over the top rope, and the winner screen, and prints PASS or FAIL for each.

## Good next steps
1. **Real pixel art:** draw your wrestlers over the placeholder sheets (same frame order), then add more frames for walk cycles and each throw.
2. **More wrestlers:** give each one different `weight`, speed and a different `MOVES` table.
3. **Top-rope moves:** let wrestlers climb the turnbuckles and dive off with a splash or a flying elbow.
4. **Camera moves on finishers:** have `ring_camera.gd` swing in close during a suplex or powerbomb.
5. **Signature moves** like a powerbomb, a Hard Luck Drop or a spinebuster to catch someone coming off the ropes.
6. **Hit sparks:** spawn a particle burst in `receive_hit()` (the sounds are in, see Sound above).
7. **Volume sliders:** a Settings screen calling `Audio.set_volume()` for each bus.
