"""Renames the parody wrestlers, managers, teams, finishers and catchphrases
so none of them is a near-copy of a real wrestler's name or trademark (see
/mnt/project-files/legal/roster_legal_risk.md in the project folder).

Only text the player sees changes (and the comments, tests and tools that
mention it). Roster ids like "hustle" or "viper_rko" stay the same, so saves,
sprite sheets and music still line up.

It's safe to run again after merging a branch that still has old names:
    python3 tools/rename_roster.py
Then re-record the announcer's name calls (tools/audio/voice.py).
"""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ["scripts", "tests", "tools", "docs"]
FILES = ["README.md"]
EXTS = (".gd", ".py", ".md", ".txt")
SKIP = {os.path.abspath(__file__)}

# Exact lines and phrases, applied first (longest first).
PHRASES = [
	# --- Bios.
	("Raises one eyebrow, then slams you. Best throws in the game.",
		"Fires up the crowd, then slams you. Best throws in the game."),
	("A tiny leprechaun", "A tiny leprechaun"),
	("Bald, mean and thirsty. Kicks you in the gut, then drops you with the Stunner.",
		"Bald, mean and thirsty. Kicks you in the gut, then drops you with the Hard Luck Drop."),
	("Sixteen-time champ (he says). Chops, struts, and the figure four. WOOO!",
		"A champion (he says). Chops, struts, and the figure four."),
	("Never gives up. Shoulder blocks, the shuffle, and you can't see him coming.",
		"Never gives up. Shoulder blocks, the shuffle, and you'll never keep him down."),
	("Head of the table. Superman punch, then a spear that folds you in half.",
		"Runs the locker room. Leaping punch, then a spear that folds you in half."),
	("The showstopper. Kips up, flies off the top, and tunes up the band.",
		"Kips up, flies off the top, and stomps the mat."),
	("The boss. Wrestles in a suit, power-walks everywhere, and fires people.",
		"The boss. Wrestles in a suit, struts everywhere, and fires people."),
	("The boss's kid. Can't punch, will jump off anything. Coast to coast!",
		"The boss's kid. Can't punch, will jump off anything. Corner to corner!"),
	("The excellence of execution. Pink shades, crisp technique, the Sharpshooter.",
		"Textbook technique, mirrored shades, and the Sharpshooter."),
	("Straight edge, covered in ink, and the best in the world. Kicks, knees and the Go to Sleep.",
		"Covered in ink and never backs down. Kicks, knees and the Lights Out Knee."),
	("A cage fighter built like a tank. German suplex after German suplex, then the F-5.",
		"A cage fighter built like a tank. German suplex after German suplex, then the Tornado Toss."),
	("Red and gold face paint, a fistful of worms, and he's coming to get ya.",
		"Red and gold face paint, a fistful of worms, and a crawl to the ring."),
	("A drill sergeant in a campaign hat. Barks orders, lays in the Sarge Cannon, then the Cobra Clutch.",
		"A drill sergeant in a campaign hat. Barks orders, lays in the Cannonball Clothesline, then the Drill Clutch."),
	("The apex predator. Stalks you, coils, and strikes out of nowhere.",
		"Stalks you, waits, and strikes out of the blue."),
	("The king of kings. Spits water into the lights, carries a sledgehammer, and ends it with the Pedigree.",
		"Spits water into the lights, carries a sledgehammer, and ends it with the Ransom Drop."),
	("Gold from head to toe. Bizarre, theatrical, and the Curtain Call.",
		"Gold from head to toe. Strange, theatrical, and the Final Bow."),
	("The Gravedigger's masked brother. Seven feet of fire: raises his arms and the ring posts burn.",
		"Masked, and seven feet of fire: raises his arms and the ring posts burn."),
	("Built like a gorilla. Crouches in the fireworks, then spinebuster, thumbs down, and the Animal Bomb.",
		"Built like a gorilla. Crouches in the fireworks, then spinebuster and the Brute Bomb."),
	("An Olympic gold medalist with a broken neck. Suplexes forever, the Olympic Slam, and the Ankle Lock. It's true!",
		"A gold medal amateur. Suplexes forever, the Gold Medal Slam, and the Ankle Lock."),
	("Face paint, a mess of colored hair and no fear at all. Jumps off anything for the Swanton Bomb.",
		"Face paint, a mess of colored hair and no fear at all. Jumps off anything for the Sky Bomb."),
	("Jace's big brother. Sick of being second. The Side Effect, the Twist of Fate, and DELETE!",
		"Ziggy's big brother. Sick of being second. The Side Slam and the Twister."),
	("Bald, goateed and undefeated. Walks out through the sparks, then spear, Jackhammer. Who's next?",
		"Bald, goateed and unbeaten. Walks out through the sparks, then spear, Jackhammer."),
	("White face paint, black trenchcoat, drops in from the rafters. The Stinger Splash and the Scorpion Death Drop.",
		"White face paint, black trenchcoat, drops in from the rafters. The Night Splash and the Night Drop."),
	("The king of strong style. Wobbles, shakes, says come on, then a knee to the head: Boma Ye.",
		"Hard strikes and a lot of swagger. Wobbles, shakes, says come on, then a knee to the head."),
	("The American Dreamer. A little round in the middle, all heart, and the bionic elbow.",
		"A working man's hero. A little round in the middle, all heart, and the roundhouse elbow."),
	("The Dragon. Crisp chops, arm drags, and a crossbody off the top rope.",
		"Crisp chops, arm drags, and a crossbody off the top rope."),
	("Everybody's got a price. Laughs at you, then puts you to sleep with the Billion Dollar Dream.",
		"Money talks. Laughs at you, then puts you to sleep with the Big Spender Sleeper."),
	("Absolutely flawless at everything. Slaps the gum away, then the Perfect-plex.",
		"Never a hair out of place. Slaps the gum away, then the fisherman suplex."),
	("Curled boots, a big mustache and the Camel Clutch. He will make you humble.",
		"Curled boots, a big mustache and the Camel Clutch."),
	("One half of the Rockers with Heartthrob Hayden. A mullet, a superkick and the Rocker Dropper.",
		"One half of the Heartthrobs with Golden Gage. A mullet, a superkick and the Lightning Drop."),
	("The New Day's high flyer.", "Tomorrow's high flyer."),
	("The New Day's powerhouse.", "Tomorrow's powerhouse."),
	("The New Day's brains. A trombone, a gamer's grin, and the tornado DDT: Lost in the Woods.",
		"Tomorrow's brains. A trombone, a gamer's grin, and the tornado DDT: the Felix Twist."),
	("the Hart Foundation's man from Manchester", "the Family Business's man from Manchester"),
	("The Hart Foundation's man from Manchester", "The Family Business's man from Manchester"),
	("The advocate. Talks for his client", "The talker. Talks for his client"),
	("The first lady of wrestling.", "Everybody's favorite."),
	("The mouth of the south.", "Never stops talking."),
	("The Brain. Runs the biggest family in wrestling", "The Schemer. Runs the biggest stable in wrestling"),

	# --- Managers (the escaped quotes are how the name sits in the .gd file).
	('Bobby \\"The Brain\\" Keenan', 'Barney \\"The Schemer\\" Beckett'),
	('Bobby "The Brain" Keenan', 'Barney "The Schemer" Beckett'),

	# --- Crowd signs.
	('"hank": ["WHATCHA GONNA DO?", "BROTHER!"]', '"hank": ["HURRICANE HANK!", "HURRICANE!"]'),
	('"duke": ["OHHH YEAHHH!"]', '"duke": ["DAZZLIN\'!"]'),
	('"boulder": ["IT DOESN\'T MATTER!"]', '"boulder": ["SUNNY TAVITA!"]'),
	('"clint": ["\'CAUSE ICE COLD SAID SO!"]', '"clint": ["HARD LUCK!"]'),
	('"digger": ["REST IN PIECES", "LIGHTS OUT"]', '"digger": ["THE NIGHT WARDEN", "LIGHTS OUT"]'),
	('"rex": ["WOOOO!", "TO BE THE MAN..."]', '"rex": ["STRUT!", "DANDY!"]'),
	('"mangler": ["HAVE A NICE DAY!"]', '"mangler": ["MANGLER!"]'),
	('"santos": ["HEY, YO!"]', '"santos": ["SWITCHBLADE!"]'),
	('"hustle": ["YOU CAN\'T SEE ME", "NEVER GIVE UP"]', '"hustle": ["CAP VALOR!", "NEVER GIVE UP"]'),
	('"ronan": ["ACKNOWLEDGE ME"]', '"ronan": ["BOW TO THE CHIEF"]'),
	('"hayden": ["SHOWSTOPPER"]', '"hayden": ["GOLDEN GAGE"]'),
	('"brent": ["EXCELLENCE OF EXECUTION"]', '"brent": ["TEXTBOOK"]'),
	('"spike": ["BEST IN THE WORLD", "GO TO SLEEP"]', '"spike": ["LAKESHORE LARS!", "LIGHTS OUT KNEE"]'),
	('"bjorn": ["SUPLEX CITY", "HERE COMES THE PAIN"]', '"bjorn": ["BJORN!", "GERMAN SUPLEX"]'),
	('"creeper": ["COMING TO GET YA!"]', '"creeper": ["CREEPER!"]'),
	('"vance": ["RKO!", "OUTTA NOWHERE!"]', '"vance": ["THE SNAP!", "OUT OF THE BLUE!"]'),
	('"hunter": ["TIME TO PLAY THE GAME", "KING OF KINGS"]', '"hunter": ["ROYCE RANSOM", "RANSOM DROP"]'),
	('"glitter": ["THE BIZARRE ONE"]', '"glitter": ["SHIMMER!"]'),
	('"inferno": ["THE BIG RED MONSTER"]', '"inferno": ["INFERNO!"]'),
	('"bastion": ["THUMBS DOWN!", "THE ANIMAL"]', '"bastion": ["BRAKUS!", "THE BRUTE"]'),
	('"kirk": ["IT\'S TRUE!", "YOU SUCK!"]', '"kirk": ["GOLD MEDAL!", "YOU SUCK!"]'),
	('"jace": ["SWANTON!", "HARDING BOYZ"]', '"jace": ["SKY BOMB!", "RUSH BROTHERS"]'),
	('"mack": ["DELETE!", "HARDING BOYZ"]', '"mack": ["MO RUSH!", "RUSH BROTHERS"]'),
	('"goldbrick": ["WHO\'S NEXT?", "GOLDBRICK!"]', '"goldbrick": ["UNBEATEN", "IRON IKE!"]'),
	('"stingray": ["IT\'S SHOWTIME!", "STINGRAY!"]', '"stingray": ["HE\'S HERE!", "NIGHTWATCH!"]'),
	('"shin": ["COME ON!", "STRONG STYLE"]', '"shin": ["COME ON!", "RYU!"]'),
	('"rusty": ["THE AMERICAN DREAM"]', '"rusty": ["BUDDY BOONE!"]'),
	('"ricky": ["THE DRAGON"]', '"ricky": ["KENNY KESTREL!"]'),
	('"billion": ["EVERYBODY\'S GOT A PRICE"]', '"billion": ["MONEY TALKS"]'),
	('"flawless": ["ABSOLUTELY FLAWLESS"]', '"flawless": ["NOT A HAIR OUT OF PLACE"]'),
	('"owen": ["KING OF HARTS"]', '"owen": ["OZZIE STEELE!"]'),
	('"bigeli": ["NEW DAY ROCKS!", "FEEL THE POWER"]', '"bigeli": ["TOMORROW IS NOW!", "BIG BRUNO!"]'),
	('"xander": ["NEW DAY ROCKS!", "UP UP DOWN DOWN"]', '"xander": ["TOMORROW IS NOW!", "LEVEL UP"]'),
	('"sheik": ["HUMBLE!"]', '"sheik": ["VIZIER!"]'),

	# --- Announcer lines (tools/audio/voice.py).
	('"Dandy... Rex... Royal! Woooo!"', '"Dandy... Rex... Royal!"'),
	('"Byorn... the Beast!"', '"Byorn... Halvorsen!"'),
	('"Sergeant... Smash!"', '"Major... Mayhem!"'),
	('"The... Boulder!"', '"Sunny... Tavita!"'),
	('"The... Gravedigger!"', '"The Night... Warden!"'),
	('"Silas... the Serpent!"', '"Silas... Graves!"'),
	('"Heartthrob... Hayden!"', '"Golden... Gage!"'), ('"Heartthrob... Gage!"', '"Golden... Gage!"'),
	('"Second City... Spike!"', '"Lakeshore... Lars!"'),
	('"Vance... the Viper!"', '"Vance... Vandal!"'),
	('"The Wildfire... Warrior!"', '"The... Wildfire!"'),
	('"Gold... brick!"', '"Iron... Ike!"'),
	('"Sting... ray!"', '"Night... watch!"'),
	('"Glitter... dust!"', '"Shim... mer!"'),
	('"Yoko... hama!"', '"Big... Takumi!"'),
	('"The Billion... Dollar Man!"', '"The Big... Spender!"'),

	# --- Random names in Create a Wrestler.
	('"The Mighty", "Hacksaw", "Rocket", "Bulldog", "Ravishing", "Million Dollar", "Nature Boy", "Hot Rod", "Kid", "Dr."',
		'"The Mighty", "Buzzsaw", "Rocket", "Bulldog", "Radiant", "Big Money", "Golden Boy", "Hot Shot", "Kid", "Dr."'),
	('["Big", "Mad Dog", "Iron", "Rowdy", "Macho",', '["Big", "Mad Dog", "Iron", "Rowdy", "Turbo",'),
	('"Kowalski", "Brutus", "McGraw", "Savage",', '"Kowalski", "Brutus", "McGraw", "Sterling",'),

	# --- Outfits.
	('"Wolfpac red"', '"Pack red"'),
	('"name": "Broken"', '"name": "Shattered"'),
	('"Rockers pink"', '"Heartthrobs pink"'),

	# --- Story.
	('"Acknowledge Me"', '"Bow to the Chief"'),
	('"You\'re Fired"', '"Pink Slip"'),
	("Acknowledge me, Carter.", "Bow to me, Carter."),
	('"ACKNOWLEDGE ME"', '"BOW TO THE CHIEF"'),

	# --- Story and Career lines that leaned on real catchphrases.
	('"Shame there\'s no cameras back here, brother."', '"Shame there\'s no cameras back here."'),
	('"That title shot belongs to the Hurricane, brother."', '"That title shot belongs to the Hurricane."'),
	('"You still don\'t get it, brother. This ain\'t the ring."', '"You still don\'t get it. This ain\'t the ring."'),
	('"Title shot\'s mine now, brother. Whatcha gonna do?"', '"Title shot\'s mine now."'),
	('"Whatcha gonna do, Cole Carter, brother, when the new champ runs wild on YOU?!"',
		'"The new champ is coming for YOU, Cole Carter!"'),
	('"You\'re on, brother! Whatcha gonna do when the Hurricane LOADS UP ON YOU?!"',
		'"You\'re on! The Hurricane is LOADING UP ON YOU!"'),
	("REST IN PIECES, BROTHER!", "REST IN PIECES!"),
	('"Whatcha gonna do, brother, when Hurricane Hank runs wild on YOU?!"', '"Hurricane Hank is coming for YOU!"'),
	('"It all ends here, brother!"', '"It all ends here!"'),
	('_say("REX", "WOOO!")', '_say("REX", "Ha HA!")'),
	('"WOOO! To be the man, you gotta BEAT the man!"', '"You want the title? You gotta BEAT me for it!"'),
	('_say("DUKE", "OHHH YEAHHH!")', '_say("DUKE", "DAZZLIN\'!")'),
	("You're gonna pay for him, Carter! OHHH YEAH!", "You're gonna pay for him, Carter!"),
	('"YOU CAN\'T SEE ME, COLE!"', '"NEVER GIVE UP, COLE!"'),
	('_title_card("CHAPTER 21", "YOU\'RE FIRED")', '_title_card("CHAPTER 21", "PINK SLIP")'),
	(" is coming for you. Ohhh yesss.", " is coming for you."),
	("Bring the casket. Ohhh yesss.", "Bring the casket."),
	('"The Mouth of the South"', '"The Loudmouth"'),
	('"The Brain says you\'re one of us now."', '"The Schemer says you\'re one of us now."'),
	('"wave": "You can\'t see me"', '"wave": "Wave"'),
	("Acknowledge Me", "Bow to the Chief"),
	("two chops (WOOO!)", "two chops"), ("# CHOP! WOOO!", "# CHOP!"), ("back row. WOOO!", "back row."),
	('"do it, brother."', '"do it."'),
	# --- Venue.
	('"name": "Big Show Arena", "short": "Big Show"', '"name": "Big Night Arena", "short": "Big Night"'),
	("Big Show Arena", "Big Night Arena"),
	("like the WWE games", "like the console wrestling games"),

	# --- Finishers, signatures and holds: names and calls.
	("THE BOULDER SLAM", "THE TIDAL SLAM"),
	("BOULDER'S ELBOW", "THE SUNSET ELBOW"),
	("THE EYEBROW IS UP!", "HE'S FIRED UP!"),
	("ICE COLD STUNNER", "THE HARD LUCK DROP"),
	("'CAUSE ICE COLD SAID SO!", "THAT'S HARD LUCK!"),
	('"STUNNER!"', '"HARD LUCK DROP!"'),
	("THE SERPENT DDT", "THE GRAVES DDT"),
	("NOT THE SNAKE!", "NOT THE BAG!"),
	('"OLD SCHOOL"', '"TIGHTROPE STRIKE"'),
	('"THE TOMBSTONE"', '"THE NIGHTFALL"'),
	("REST... IN... PEACE.", "GOOD... NIGHT."),
	("THE GIANT SIT-DOWN", "THE MOUNTAIN SIT-DOWN"),
	("WOOOO!", "STRUTTIN'!"),
	("SAY HELLO TO THE SOCK!", "HERE COMES THE CLAW!"),
	("SAY HELLO TO THE SWITCHBLADE!", "HERE COMES THE SWITCHBLADE!"),
	("BAD GUY FALLAWAY", "SWITCHBLADE FALLAWAY"),
	("FIVE MOVES OF HUSTLE", "THE COMEBACK"),
	("THE HUSTLE ADJUSTMENT", "THE VALOR DROP"),
	("NOW YOU SEE HIM...", "HE'S FIRED UP..."),
	("THE FIVE-FINGER SHUFFLE!", "THE FIST DROP!"),
	("ADJUSTMENT TIME!", "VALOR DROP!"),
	("THE RULER'S SPEAR", "THE CHIEF'S SPEAR"),
	("BOW TO THE RULER!", "BOW TO THE CHIEF!"),
	("SUPERMAN PUNCH", "LEAPING PUNCH"),
	("SWEET CHIN SERENADE", "THE GOLDEN BOOT"),
	("HE'S TUNING UP THE BAND!", "HE'S STOMPING THE MAT!"),
	("THEY'RE TUNING UP THE BAND!", "THEY'RE STOMPING THE MAT!"),
	("YOU'RE FIRED!", "YOU'RE DONE HERE!"),
	("AND STAY FIRED!", "AND STAY OUT!"),
	("THE POWER WALK!", "THE BOSS WALK!"),
	("HE'S GOING COAST TO COAST!", "HE'S GOING CORNER TO CORNER!"),
	("COAST TO COAST", "CORNER TO CORNER"),
	("THE BEST THERE IS!", "TEXTBOOK!"),
	("SHIMMY, RATTLE AND ROLL", "THE JUKEBOX SMASH"),
	("THANK YOU VERY MUCH!", "WHAT A SHOW!"),
	("GO TO SLEEP", "LIGHTS OUT KNEE"),
	("IT'S CLOBBERIN' TIME!", "UP ON THE SHOULDERS!"),
	("BEST IN THE WORLD!", "GOODNIGHT!"),
	("THE F-5", "THE TORNADO TOSS"),
	('"F-5!"', '"TORNADO TOSS!"'),
	("WELCOME TO SUPLEX CITY!", "GERMAN SUPLEX!"),
	("SUPLEX CITY, BITCH!", "AND ANOTHER ONE!"),
	("HERE COMES THE PAIN!", "HE'S GOT HIM ON HIS SHOULDERS!"),
	("I'M THE CREEPER... AND I'M COMING TO GET YA!", "HERE COMES THE CREEPER!"),
	("THE COBRA CLUTCH", "THE DRILL CLUTCH"),
	("SARGE CANNON", "CANNONBALL CLOTHESLINE"),
	('"name": "RKO"', '"name": "THE SNAP"'),
	("HE'S COILED...", "HE'S WAITING..."),
	("RKO! OUTTA NOWHERE!", "THE SNAP! OUT OF THE BLUE!"),
	("SUPERKICK... PEDIGREE!", "SUPERKICK... RANSOM DROP!"),
	("THE PEDIGREE", "THE RANSOM DROP"),
	('"PEDIGREE!"', '"RANSOM DROP!"'),
	("IT'S TIME TO PLAY THE GAME!", "HE'S HOOKED THE ARMS!"),
	("THE KING OF KINGS!", "IT'S OVER!"),
	("SUCK IT!", "PARTY'S OVER!"),
	("ARE YOU READY?", "HERE THEY COME!"),
	("THE CURTAIN CALL", "THE FINAL BOW"),
	('"CURTAIN CALL!"', '"THE FINAL BOW!"'),
	("THE BIZARRE ONE!", "WHAT A SHOW!"),
	("THE ANIMAL BOMB", "THE BRUTE BOMB"),
	('"ANIMAL BOMB!"', '"BRUTE BOMB!"'),
	("THUMBS UP...", "HE'S SIZING HIM UP..."),
	("THUMBS DOWN!", "LIGHTS OUT!"),
	("THE OLYMPIC SLAM", "THE GOLD MEDAL SLAM"),
	('"OLYMPIC SLAM!"', '"GOLD MEDAL SLAM!"'),
	("IT'S DAMN TRUE!", "PURE GOLD!"),
	("IT'S TRUE!", "GOLD MEDAL!"),
	('"it\'s true!"', '"gold medal!"'),
	("THE SWANTON BOMB", "THE SKY BOMB"),
	('"SWANTON BOMB!"', '"SKY BOMB!"'),
	("WHISPER IN THE WIND", "CORNER SOMERSAULT"),
	('"TWIST OF FATE"', '"THE TWISTER"'),
	('"TWIST OF FATE!"', '"THE TWISTER!"'),
	("SIDE EFFECT", "SIDE SLAM"),
	("DELETE! DELETE! DELETE!", "GONE! GONE! GONE!"),
	('"DELETE!"', '"GONE!"'),
	("WHO'S NEXT?", "ANOTHER ONE DOWN!"),
	("IT'S SHOWTIME!", "HE'S HERE!"),
	('"it\'s showtime!"', '"he\'s here!"'),
	("SCORPION DEATH DROP", "THE NIGHT DROP"),
	("THE SCORPION DEATHLOCK!", "THE NIGHTLOCK!"),
	("STINGER SPLASH", "NIGHT SPLASH"),
	('"BOMA YE"', '"THE ISHIDA KNEE"'),
	('"BOMA YE!"', '"ISHIDA KNEE!"'),
	("GOOD VIBRATIONS", "CORNER SHAKE"),
	("BIONIC ELBOW", "ROUNDHOUSE ELBOW"),
	("DRAGON CHOPS", "KESTREL CHOPS"),
	("DRAGON CROSSBODY", "KESTREL CROSSBODY"),
	("THE DRAGON'S UP TOP!", "THE KESTREL'S UP TOP!"),
	("THE BILLION DOLLAR DREAM!", "THE BIG SPENDER SLEEPER!"),
	("BILLION DOLLAR DREAM", "THE BIG SPENDER SLEEPER"),
	("EVERYBODY'S GOT A PRICE!", "MONEY TALKS!"),
	("THE PERFECT-PLEX!", "FISHERMAN SUPLEX!"),
	("THE PERFECT-PLEX", "THE FISHERMAN SUPLEX"),
	("ABSOLUTELY FLAWLESS!", "NOT A HAIR OUT OF PLACE!"),
	("MAKE HIM HUMBLE!", "HE'S TRAPPED!"),
	("THE MEGA POWERS DROP", "THE SUPERSTARS DROP"),
	('"OH YEAH!"', '"DAZZLIN\'!"'),
	("THE ROCK 'N' SOCK", "THE ODD FELLOWS"),
	("ROCK 'N' SOCK!", "THE ODD FELLOWS!"),
	("THE HART ATTACK", "THE SLINGSHOT CLOTHESLINE"),
	("HART ATTACK!", "SLINGSHOT CLOTHESLINE!"),
	("THE MIDNIGHT HOUR!", "THE DAYBREAK!"),
	("THE MIDNIGHT HOUR", "THE DAYBREAK"),
	("NEW DAY ROCKS!", "TOMORROW IS NOW!"),
	("THE ROCKER DROPPER", "THE LIGHTNING DROP"),
	("ROCKER DROPPER!", "LIGHTNING DROP!"),
	("TROUBLE IN PARADISE", "THE ISLAND KICK"),
	('"SOS"', '"SPINNING SLAM"'),
	("THE BIG ENDING", "THE BIG FINISH"),
	("LOST IN THE WOODS", "THE FELIX TWIST"),
	("UP UP DOWN DOWN!", "LEVEL UP!"),
	('"name": "Anaconda Vise"', '"name": "Arm-Trap Choke"'),
	('"name": "Cobra Clutch"', '"name": "Drill Clutch"'),
	('"name": "Scorpion Deathlock"', '"name": "Nightlock"'),
	('"name": "Billion Dollar Dream"', '"name": "Big Spender Sleeper"'),
]

# Shows, brands, modes and match types.
SHOWS = [
	("Tables, Ladders & Chairs", "Wood & Steel"), ("TLC", "Wood & Steel"),
	("Fatal 4-Way", "Four Corners"), ("FATAL 4-WAY", "FOUR CORNERS"),
	("Hell in a Cell", "Satan's Shed"), ("HELL IN A CELL", "SATAN'S SHED"),
	('_title_card("ROAD TO RASSLEMADNESS", "Starring Cole Carter.")', '_title_card("THE END", "Starring Cole Carter.")'),
	("Road to Rasslemadness: complete.", "Story: complete."),
	("the Road to Rasslemadness", "Story mode"), ("The Road to Rasslemadness", "Story mode"),
	("Road to Rasslemadness", "Story"),
	("Fine. FINE! Rasslemadness.", "Fine. FINE! The Massive Show."),
	("Welcome to RASSLEMADNESS!", "Welcome to the MASSIVE SHOW!"),
	("Rasslemadness Stadium", "Massive Show Stadium"), ("Rasslemadness Royale", "Massive Show Royale"),
	("RASSLEMADNESS ROYALE", "MASSIVE SHOW ROYALE"), ("RASSLEMADNESS", "THE MASSIVE SHOW"),
	('"Rasslemadness"', '"The Massive Show"'), ("Rasslemadness", "the Massive Show"),
	("SummerSmash", "Heatwave"), ("Survivor Showdown", "Last Team Standing"),
	("New Year's Riot", "First Bell"), ("Blowback", "Aftershock"), ("No Forgiveness", "Grudge Night"),
	("King of the Canvas", "The Gauntlet"), ("Elimination Cage", "Steel Survival"),
	('"RARE"', '"Monday Mayhem"'), ("RARE", "Monday Mayhem"), ("Smackking", "Friday Fury"),
]

# Move names as they're written in comments, menus and the README.
MOVES = [
	("Ice Cold Stunner", "Hard Luck Drop"), ("Stunner", "Hard Luck Drop"),
	("Tombstone", "Nightfall"), ("Old School", "Tightrope Strike"),
	("Hustle Adjustment", "Valor Drop"), ("Five Moves of Hustle", "the Comeback"),
	("Ruler's Spear", "Chief's Spear"), ("Superman punch", "leaping punch"), ("Superman Punch", "Leaping Punch"),
	("Sweet Chin Serenade", "Golden Boot"), ("Coast to Coast", "Corner to Corner"), ("Coast to coast", "Corner to corner"),
	("coast to coast", "corner to corner"),
	("Shimmy, Rattle and Roll", "Jukebox Smash"), ("Go to Sleep", "Lights Out Knee"),
	("Anaconda Vise", "Arm-Trap Choke"), ("F-5", "Tornado Toss"), ("Suplex City", "German suplexes"),
	("Cobra Clutch", "Drill Clutch"), ("Sarge Cannon", "Cannonball Clothesline"),
	("RKO", "Snap"), ("Pedigree", "Ransom Drop"), ("Curtain Call", "Final Bow"),
	("Animal Bomb", "Brute Bomb"), ("Olympic Slam", "Gold Medal Slam"),
	("Swanton Bomb", "Sky Bomb"), ("Swanton", "Sky Bomb"), ("Dragon Crossbody", "Kestrel Crossbody"), ("Twist of Fate", "Twister"), ("Side Effect", "Side Slam"),
	("Whisper in the Wind", "corner somersault"),
	("Scorpion Death Drop", "Night Drop"), ("Scorpion Deathlock", "Nightlock"), ("Stinger Splash", "Night Splash"),
	("Boma Ye", "Ishida Knee"), ("Good Vibrations", "corner shake"), ("Bionic Elbow", "roundhouse elbow"),
	("bionic elbow", "roundhouse elbow"),
	("Billion Dollar Dream", "Big Spender Sleeper"), ("Perfect-plex", "fisherman suplex"),
	("Rocker Dropper", "Lightning Drop"), ("Trouble in Paradise", "Island Kick"),
	("Big Ending", "Big Finish"), ("Lost in the Woods", "Felix Twist"),
	("Mega Powers Drop", "Superstars Drop"), ("Hart Attack", "Slingshot Clothesline"),
	("Midnight Hour", "Daybreak"), ("Bad Guy Fallaway", "Switchblade Fallaway"),
]

# People and teams (longest first). Each also gets an ALL CAPS version.
NAMES = [
	("Hurricane Hank", "Hurricane Hank"),
	("The Boulder", "Sunny Tavita"), ("the Boulder", "Sunny Tavita"), ("Boulder", "Tavita"),
	("Silas the Serpent", "Silas Graves"),
	("Ice Cold Clint", "Hard Luck Hollis"), ("Ice Cold", "Hard Luck"), ("Clint", "Hollis"),
	("Gravedigger", "Night Warden"), ("Digger", "Warden"),
	("Jacques the Giant", "Magnus the Mountain"), ("Jacques", "Magnus"),
	("Big Jon Hustle", "Cap Valor"), ("Big Jon", "Cap"), ("Hustle", "Valor"),
	("Ronan the Ruler", "Kahu the Chief"), ("Ronan", "Kahu"), ("the Ruler", "the Chief"),
	("Heartthrob Hayden", "Golden Gage"), ("Hayden", "Gage"),
	("Mr. McMann", "Mr. Bigsby"), ("Shay McMann", "Chip Bigsby"), ("Steph McMann", "Bunny Bigsby"),
	("McMann", "Bigsby"), ("McMANN", "BIGSBY"), ("Shay", "Chip"), ("Steph", "Bunny"),
	("Brent Hartley", "Bram Steele"), ("Owen Hartley", "Ozzie Steele"), ("Hartley", "Steele"),
	("Brent", "Bram"), ("Owen", "Ozzie"),
	("Second City Spike", "Lakeshore Lars"),
	("Bjorn the Beast", "Bjorn Halvorsen"),
	("Sgt. Smash", "Major Mayhem"),
	("Vance the Viper", "Vance Vandal"),
	("The Wildfire Warrior", "The Wildfire"), ("the Wildfire Warrior", "the Wildfire"),
	("Hunter Kingsley", "Royce Ransom"), ("Kingsley", "Ransom"), ("Hunter", "Royce"),
	("Glitterdust", "Shimmer"),
	("Bastion the Animal", "Brakus the Brute"), ("Bastion", "Brakus"),
	("Kirk Angler", "Gold Medal Gus"), ("Kirk", "Gus"),
	("Jace Harding", "Ziggy Rush"), ("Mack Harding", "Mo Rush"), ("Harding", "Rush"),
	("Jace", "Ziggy"), ("Mack", "Mo"),
	("Goldbrick", "Iron Ike"),
	("Stingray", "Nightwatch"),
	("Shin Nakamachi", "Ryu Ishida"), ("Nakamachi", "Ishida"),
	("Rusty Rhoades", "Buddy Boone"), ("Rhoades", "Boone"), ("Rusty", "Buddy"),
	("Ricky Riverboat", "Kenny Kestrel"), ("Riverboat", "Kestrel"), ("Ricky", "Kenny"),
	("The Billion Dollar Man", "The Big Spender"), ("the Billion Dollar Man", "the Big Spender"),
	("Mr. Flawless", "Gary Gleam"), ("Flawless", "Gary"),
	("Yokohama", "Big Takumi"),
	("The Steel Sheik", "The Grand Vizier"), ("the Steel Sheik", "the Grand Vizier"), ("Sheik", "Vizier"),
	("Marty Jett", "Trent Lightning"), ("Marty", "Trent"),
	("The Anvil", "The Forge"), ("the Anvil", "the Forge"), ("Anvil", "Forge"),
	("Bulldog Davies", "Big Ben Barker"), ("Davies", "Barker"),
	("Kojo Kingstown", "Kwame Coast"), ("Kojo", "Kwame"),
	("Big Eli", "Big Bruno"), ("Big E", "Big Bruno"), ("Eli", "Bruno"),
	("Xander Woodley", "Felix Ferrell"), ("Xander", "Felix"),
	# Managers.
	("Percy Pallbearer", "Mortimer Gloom"), ("Pallbearer", "Gloom"), ("Percy", "Mortimer"),
	("Saul Hayman", "Nate Sterling"), ("Hayman", "Sterling"), ("Saul", "Nate"),
	("Lady Lizbeth", "Lady Grace"), ("Lizbeth", "Grace"),
	("Mr. Fujiyama", "Mr. Asama"), ("Fujiyama", "Asama"),
	("Jimmy Heart", "Lenny Loud"), ("Jimmy", "Lenny"),
	("Keenan", "Beckett"),
	# Teams and stables.
	("The Mega Powers", "The Superstars"), ("the Mega Powers", "the Superstars"), ("Mega Powers", "Superstars"),
	("The Rock 'n' Sock Connection", "The Odd Fellows"), ("Rock 'n' Sock", "Odd Fellows"),
	("The Rockers", "The Heartthrobs"), ("the Rockers", "the Heartthrobs"), ("Rockers", "Heartthrobs"),
	("Hart Foundation", "Family Business"),
	("D-Generation", "The Degenerates"),
	("The New Day", "Tomorrow"), ("the New Day", "Tomorrow"), ("New Day", "Tomorrow"),
	("Evolution", "The Darwins"),
	("The Corporation", "The Board of Directors"), ("the Corporation", "the Board of Directors"),
	("The Heenan Family", "The Family"), ("Heenan Family", "The Family"), ("Heenan", "Beckett"),
	("nWo", "The Takeover"),
]

# The short names on the cards ("tag") and team "short" names.
TAGS = {
	"BOULDER": "SUNNY", "CLINT": "HOLLIS", "DIGGER": "WARDEN", "JACQUES": "MAGNUS", "HUSTLE": "VALOR",
	"RONAN": "KAHU", "HAYDEN": "GAGE", "McMANN": "BIGSBY", "SHAY": "CHIP", "BRENT": "BRAM",
	"SPIKE": "LARS", "SARGE": "MAJOR", "HUNTER": "ROYCE", "GLITTER": "SHIMMER", "BASTION": "BRAKUS",
	"KIRK": "GUS", "JACE": "ZIGGY", "MACK": "MO", "BRICK": "IKE", "STINGRAY": "NIGHTWATCH", "SHIN": "RYU",
	"RUSTY": "BUDDY", "RICKY": "KENNY", "BILLION": "SPENDER", "FLAWLESS": "GARY", "YOKOHAMA": "TAKUMI",
	"SHEIK": "VIZIER", "MARTY": "TRENT", "ANVIL": "FORGE", "OWEN": "OZZIE", "BULLDOG": "BARKER",
	"KOJO": "KWAME", "BIG ELI": "BRUNO", "XANDER": "FELIX",
	"PALLBEARER": "GLOOM", "HAYMAN": "STERLING", "STEPH": "BUNNY", "LIZBETH": "GRACE",
	"FUJIYAMA": "ASAMA", "JIMMY": "LENNY", "KEENAN": "BECKETT",
	"MEGA POWERS": "SUPERSTARS", "ROCK 'N' SOCK": "ODD FELLOWS", "ROCKERS": "HEARTTHROBS",
	"HART FOUNDATION": "FAMILY BUSINESS", "D-GENERATION": "DEGENERATES", "NEW DAY": "TOMORROW",
	"EVOLUTION": "DARWINS", "CORPORATION": "BOARD OF DIRECTORS", "nWo": "TAKEOVER", "HEENAN FAMILY": "THE FAMILY",
}


def word_sub(text, old, new):
	# Whole words only, so "Eli" leaves "Elimination" alone.
	pattern = r"(?<![A-Za-z0-9_])" + re.escape(old) + r"(?![A-Za-z0-9_])"
	ident = re.sub(r"[^A-Za-z0-9_]", "_", new)

	def swap(m):
		# An all-caps name outside any string is a code constant (GOLDBRICK =
		# {...} in gen_sprites.py): it can't take a space, so use underscores.
		if new != ident and old.isupper():
			line_start = text.rfind("\n", 0, m.start()) + 1
			before = text[line_start:m.start()]
			if "#" not in before and before.count('"') % 2 == 0 and before.count("'") % 2 == 0:
				return ident
		return new
	return re.sub(pattern, swap, text)


def rename(text):
	for old, new in sorted(PHRASES, key=lambda p: -len(p[0])):
		text = text.replace(old, new)
	for old, new in TAGS.items():
		text = re.sub(r'"(tag|short)": "' + re.escape(old) + '"', lambda m: '"%s": "%s"' % (m.group(1), new), text)
	pairs = SHOWS + MOVES + NAMES
	pairs = pairs + [(o.upper(), n.upper()) for o, n in pairs if o.upper() != o]
	# "THE TAKEOVER" for nWo stays as typed.
	for old, new in sorted(pairs, key=lambda p: -len(p[0])):
		if old != new:
			text = word_sub(text, old, new)
	return text


def files():
	for name in FILES:
		yield os.path.join(ROOT, name)
	for folder in FOLDERS:
		for base, _dirs, names in os.walk(os.path.join(ROOT, folder)):
			if "models" in base or "__pycache__" in base:
				continue
			for name in names:
				if name.endswith(EXTS):
					yield os.path.join(base, name)


def main():
	changed = 0
	for path in files():
		if os.path.abspath(path) in SKIP or not os.path.isfile(path):
			continue
		with open(path, encoding="utf-8") as f:
			text = f.read()
		new = rename(text)
		if new != text:
			with open(path, "w", encoding="utf-8") as f:
				f.write(new)
			changed += 1
			print("renamed in", os.path.relpath(path, ROOT))
	print(changed, "files changed")


if __name__ == "__main__":
	sys.exit(main())
