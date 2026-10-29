class_name Roster
extends RefCounted
## The wrestlers you can pick on the character select screen. Each one is
## plain data: the sprite sheets, a few stats, and the moves they're best at.
## To add a wrestler, draw a sheet (same layout as art/wrestler_p1.png)
## and add an entry here.
##
##  sheets      - main look, then an alternate color used in mirror matches
##  weight      - heavier = flies less far when hit
##  speed       - walk/run speed multiplier
##  jump        - jump height multiplier
##  jumps       - jumps before landing (2 = ground + double jump)
##  power       - damage multiplier for everything they do
##  favorites   - their signature-style moves: extra damage multiplier per move
##                ("throws" covers every throw; a throw's own name beats it)
##  scale       - how big they look
##  body        - optional: how tall their hurtbox is (1 = normal), for giants
##                and tiny wrestlers
##  signature   - full meter + heavy (a move in Wrestler.SIGNATURES)
##  finisher    - ready after landing the signature (Finishers.TIMELINES)
##  hold        - optional: their own submission (Wrestler.SUBMISSIONS), camel clutch if left out
##  style       - optional: whose fighting style (stance, walk, strikes) they use,
##                from WrestlerView.STYLES; a built-in wrestler's own by default
##  align       - "face" (a good guy) or "heel" (a bad guy). Run-ins side with
##                their own kind (scripts/interference.gd)
##  archetype   - cruiser, flyer, technician, bruiser, powerhouse or giant
##                (Archetypes.ARCHETYPES): their own versions of some moves, and
##                how they move. Guessed from the stats if left out.

const WRESTLERS := {
	"hank": {
		"name": "Hurricane Hank", "tag": "HANK",
		"align": "face", "archetype": "powerhouse",
		"bio": "Big, blond and unstoppable. Slow, but he hits like a truck.",
		"sheets": ["res://art/hank_a.png", "res://art/hank_b.png"],
		"weight": 1.25, "speed": 0.88, "jump": 0.94, "jumps": 2, "power": 1.12,
		"favorites": {"big_boot": 1.3, "leg_drop": 1.3},
		"best": "Big Boot, Leg Drop", "scale": 1.08,
		"signature": "signature_boot", "signature_name": "HURRICANE BOOT", "finisher": "hurricane_leg_drop",
	},
	"duke": {
		"name": "Dazzlin' Duke", "tag": "DUKE",
		"align": "face", "archetype": "flyer",
		"bio": "Shades, hat, attitude. Flies off anything for his elbow drop.",
		"sheets": ["res://art/duke_a.png", "res://art/duke_b.png"],
		"weight": 1.0, "speed": 1.05, "jump": 1.03, "jumps": 2, "power": 1.0,
		"favorites": {"elbow_drop": 1.5, "flying_elbow": 1.2},
		"best": "Elbow Drop, Flying Elbow", "scale": 1.0,
		"signature": "signature_axe_handle", "signature_name": "DAZZLE AXE HANDLE", "finisher": "diamond_elbow",
	},
	"rayo": {
		"name": "El Rayo", "tag": "RAYO",
		"align": "face", "archetype": "cruiser",
		"bio": "Masked high-flyer. Light and fast, with a triple jump.",
		"sheets": ["res://art/rayo_a.png", "res://art/rayo_b.png"],
		"weight": 0.8, "speed": 1.15, "jump": 1.08, "jumps": 3, "power": 0.9,
		"favorites": {"dropkick": 1.3, "rising_knee": 1.25},
		"best": "Dropkick, Rising Knee", "scale": 0.9,
		"signature": "signature_headscissors", "signature_name": "RAYO HEADSCISSORS", "finisher": "relampago_swing",
	},
	"boulder": {
		"name": "The Boulder", "tag": "BOULDER",
		"align": "face", "archetype": "bruiser",
		"bio": "Raises one eyebrow, then slams you. Best throws in the game.",
		"sheets": ["res://art/boulder_a.png", "res://art/boulder_b.png"],
		"weight": 1.1, "speed": 1.0, "jump": 1.0, "jumps": 2, "power": 1.05,
		"favorites": {"throws": 1.25, "spear": 1.2},
		"best": "Every throw, Spear", "scale": 1.03,
		"signature": "signature_peoples_elbow", "signature_name": "BOULDER'S ELBOW", "finisher": "boulder_slam",
	},
	# The legends update. Loose parodies, original names.
	"colossus": {
		"name": "The Colossus", "tag": "COLOSSUS",
		"align": "heel", "archetype": "giant",
		"bio": "Seven feet of giant. Barely jumps, barely flies, hits like a wrecking ball.",
		"sheets": ["res://art/colossus_a.png", "res://art/colossus_b.png"],
		"weight": 1.5, "speed": 0.78, "jump": 0.86, "jumps": 2, "power": 1.2,
		"favorites": {"jab": 1.3, "lariat": 1.25, "headbutt": 1.2},
		"best": "Jab, Lariat, Headbutt", "scale": 1.3, "body": 1.2,
		"signature": "signature_knockout", "signature_name": "KNOCKOUT PUNCH", "finisher": "colossus_chokeslam",
		"no_sell": 0.1,
	},
	"clover": {
		"name": "Wee Clover", "tag": "CLOVER",
		"align": "face", "archetype": "cruiser",
		"bio": "A tiny leprechaun with a mean shin kick. Hard to hit, easy to launch.",
		"sheets": ["res://art/clover_a.png", "res://art/clover_b.png"],
		"weight": 0.62, "speed": 1.2, "jump": 1.08, "jumps": 3, "power": 0.82,
		"favorites": {"leg_sweep": 1.4, "dropkick": 1.3, "headbutt": 1.3},
		"best": "Leg Sweep, Dropkick, Headbutt", "scale": 0.66, "body": 0.72,
		"signature": "signature_shin", "signature_name": "SHAMROCK SHIN KICK", "finisher": "clover_splash",
	},
	"silas": {
		"name": "Silas the Serpent", "tag": "SILAS",
		"align": "heel", "archetype": "technician",
		"bio": "Quiet, cold, and always carrying a bag. You don't want to know what's in it.",
		"sheets": ["res://art/silas_a.png", "res://art/silas_b.png"],
		"weight": 1.05, "speed": 0.98, "jump": 0.98, "jumps": 2, "power": 1.05,
		"favorites": {"ddt": 1.5, "lariat": 1.2},
		"best": "DDT, Lariat", "scale": 1.04,
		"signature": "signature_clothesline", "signature_name": "SHORT-ARM CLOTHESLINE", "finisher": "serpent_ddt",
	},
	"clint": {
		"name": "Ice Cold Clint", "tag": "CLINT",
		"align": "face", "archetype": "bruiser",
		"bio": "Bald, mean and thirsty. Kicks you in the gut, then drops you with the Stunner.",
		"sheets": ["res://art/clint_a.png", "res://art/clint_b.png"],
		"weight": 1.08, "speed": 1.05, "jump": 1.0, "jumps": 2, "power": 1.08,
		"favorites": {"stomp": 1.4, "big_boot": 1.2, "jab": 1.2},
		"best": "Stomp, Big Boot, Jab", "scale": 1.03,
		"signature": "signature_press", "signature_name": "THESZ PRESS", "finisher": "ice_cold_stunner",
	},
	"digger": {
		"name": "The Gravedigger", "tag": "DIGGER",
		"align": "face", "archetype": "giant",
		"bio": "Sits straight up when you think he's done. Then it's lights out.",
		"sheets": ["res://art/digger_a.png", "res://art/digger_b.png"],
		"weight": 1.28, "speed": 0.92, "jump": 0.96, "jumps": 2, "power": 1.12,
		"favorites": {"uppercut": 1.3, "throws": 1.15},
		"best": "Uppercut, every throw", "scale": 1.14, "body": 1.08,
		"signature": "signature_old_school", "signature_name": "OLD SCHOOL", "finisher": "tombstone_drop",
		"sits_up": true,
	},
	"rex": {
		"name": "Dandy Rex Royal", "tag": "REX",
		"align": "heel", "archetype": "technician",
		"bio": "Sixteen-time champ (he says). Chops, struts, and the figure four. WOOO!",
		"sheets": ["res://art/rex_a.png", "res://art/rex_b.png"],
		"weight": 0.98, "speed": 1.02, "jump": 1.0, "jumps": 2, "power": 1.02,
		"favorites": {"lariat": 1.3, "jab": 1.2},
		"best": "Lariat (the chop), Jab", "scale": 1.0,
		"signature": "signature_chop", "signature_name": "KNIFE-EDGE CHOP", "finisher": "royal_figure_four", "hold": "figure_four",
	},
	"jacques": {
		"name": "Jacques the Giant", "tag": "JACQUES",
		"align": "heel", "archetype": "giant",
		"bio": "The biggest man in the game. One jump, all power. Just try to slam him.",
		"sheets": ["res://art/jacques_a.png", "res://art/jacques_b.png"],
		"weight": 1.6, "speed": 0.7, "jump": 0.82, "jumps": 1, "power": 1.25,
		"favorites": {"headbutt": 1.4, "throws": 1.2},
		"best": "Headbutt, every throw", "scale": 1.42, "body": 1.25,
		"signature": "signature_giant_headbutt", "signature_name": "GIANT HEADBUTT", "finisher": "giant_sitdown",
		"no_sell": 0.12,
	},
	"mangler": {
		"name": "The Mangler", "tag": "MANGLER",
		"align": "face", "archetype": "bruiser",
		"bio": "Masked, unhinged and impossible to keep down. Brings a sock to every fight.",
		"sheets": ["res://art/mangler_a.png", "res://art/mangler_b.png"],
		"weight": 1.15, "speed": 0.94, "jump": 0.98, "jumps": 2, "power": 1.08,
		"favorites": {"ddt": 1.35, "rising_knee": 1.25, "elbow_drop": 1.2},
		"best": "DDT, Rising Knee, Elbow Drop", "scale": 1.06, "body": 1.04,
		"signature": "signature_double_arm_ddt", "signature_name": "DOUBLE-ARM DDT", "finisher": "mangler_claw",
	},
	"santos": {
		"name": "Switchblade Santos", "tag": "SANTOS",
		"align": "heel", "archetype": "powerhouse",
		"bio": "Slick hair, gold chains, a toothpick, and the best crucifix powerbomb around.",
		"sheets": ["res://art/santos_a.png", "res://art/santos_b.png"],
		"weight": 1.1, "speed": 1.0, "jump": 0.98, "jumps": 2, "power": 1.06,
		"favorites": {"falling_powerbomb": 1.4, "jab": 1.2},
		"best": "Powerbomb, Jab", "scale": 1.06,
		"signature": "signature_fallaway", "signature_name": "BAD GUY FALLAWAY", "finisher": "switchblade_edge", "hold": "crossface",
	},
	"hustle": {
		"name": "Big Jon Hustle", "tag": "HUSTLE",
		"align": "face", "archetype": "powerhouse",
		"bio": "Never gives up. Shoulder blocks, the shuffle, and you can't see him coming.",
		"sheets": ["res://art/hustle_a.png", "res://art/hustle_b.png"],
		"weight": 1.12, "speed": 1.02, "jump": 1.0, "jumps": 2, "power": 1.06,
		"favorites": {"spear": 1.25, "elbow_drop": 1.25, "throws": 1.1},
		"best": "Spear (the shoulder), Elbow Drop", "scale": 1.05,
		"signature": "signature_five_moves", "signature_name": "FIVE MOVES OF HUSTLE", "finisher": "hustle_adjustment", "hold": "crossface",
	},
	"ronan": {
		"name": "Ronan the Ruler", "tag": "RONAN",
		"align": "heel", "archetype": "powerhouse",
		"bio": "Head of the table. Superman punch, then a spear that folds you in half.",
		"sheets": ["res://art/ronan_a.png", "res://art/ronan_b.png"],
		"weight": 1.15, "speed": 1.06, "jump": 1.02, "jumps": 2, "power": 1.1,
		"favorites": {"spear": 1.35, "running_spear": 1.35, "jab": 1.15},
		"best": "Spear, Jab", "scale": 1.08,
		"signature": "signature_superman", "signature_name": "SUPERMAN PUNCH", "finisher": "rulers_spear",
	},
	"hayden": {
		"name": "Heartthrob Hayden", "tag": "HAYDEN",
		"align": "face", "archetype": "flyer",
		"bio": "The showstopper. Kips up, flies off the top, and tunes up the band.",
		"sheets": ["res://art/hayden_a.png", "res://art/hayden_b.png"],
		"weight": 0.92, "speed": 1.1, "jump": 1.06, "jumps": 2, "power": 1.0,
		"favorites": {"big_boot": 1.35, "flying_elbow": 1.25, "elbow_drop": 1.2},
		"best": "Big Boot (the superkick), Flying Elbow", "scale": 0.98,
		"signature": "signature_flying_forearm", "signature_name": "FLYING FOREARM", "finisher": "sweet_chin_serenade",
	},
	"mcmann": {
		"name": "Mr. McMann", "tag": "McMANN",
		"align": "heel", "archetype": "bruiser",
		"bio": "The boss. Wrestles in a suit, power-walks everywhere, and fires people.",
		"sheets": ["res://art/mcmann_a.png", "res://art/mcmann_b.png"],
		"weight": 1.0, "speed": 0.9, "jump": 0.92, "jumps": 2, "power": 0.95,
		"favorites": {"jab": 1.3, "chair_shot": 1.4},
		"best": "Jab (the slap), Chair Shot", "scale": 1.02,
		"signature": "signature_slap", "signature_name": "THE BOSS'S SLAP", "finisher": "pink_slip",
	},
	"shay": {
		"name": "Shay McMann", "tag": "SHAY",
		"align": "face", "archetype": "flyer",
		"bio": "The boss's kid. Can't punch, will jump off anything. Coast to coast!",
		"sheets": ["res://art/shay_a.png", "res://art/shay_b.png"],
		"weight": 0.95, "speed": 1.08, "jump": 1.1, "jumps": 2, "power": 0.95,
		"favorites": {"dropkick": 1.35, "elbow_drop": 1.3, "flying_elbow": 1.2},
		"best": "Dropkick, Elbow Drop", "scale": 1.0,
		"signature": "signature_shuffle", "signature_name": "SHUFFLE PUNCHES", "finisher": "coast_to_coast",
	},
	"brent": {
		"name": "Brent Hartley", "tag": "BRENT",
		"align": "face", "archetype": "technician",
		"bio": "The excellence of execution. Pink shades, crisp technique, the Sharpshooter.",
		"sheets": ["res://art/brent_a.png", "res://art/brent_b.png"],
		"weight": 1.0, "speed": 1.0, "jump": 1.0, "jumps": 2, "power": 1.05,
		"favorites": {"leg_sweep": 1.3, "elbow_drop": 1.25, "throws": 1.15},
		"best": "Leg Sweep, Elbow Drop, every throw", "scale": 1.0,
		"signature": "signature_legsweep", "signature_name": "RUSSIAN LEGSWEEP", "finisher": "brent_sharpshooter", "hold": "sharpshooter",
	},
	"johnny": {
		"name": "Jukebox Johnny", "tag": "JOHNNY",
		"align": "heel", "archetype": "bruiser",
		"bio": "Sideburns, a white jumpsuit, a guitar, and a hip shake. Says he's the greatest ever.",
		"sheets": ["res://art/johnny_a.png", "res://art/johnny_b.png"],
		"weight": 1.02, "speed": 1.0, "jump": 0.98, "jumps": 2, "power": 0.98,
		"favorites": {"chair_shot": 1.4, "jab": 1.2, "ddt": 1.2},
		"best": "Chair Shot, Jab, DDT", "scale": 1.0,
		"signature": "signature_hip_attack", "signature_name": "HIP SHAKE ATTACK", "finisher": "shimmy_rattle_roll",
	},
	"spike": {
		"name": "Second City Spike", "tag": "SPIKE",
		"align": "face", "archetype": "technician",
		"bio": "Straight edge, covered in ink, and the best in the world. Kicks, knees and the Go to Sleep.",
		"sheets": ["res://art/spike_a.png", "res://art/spike_b.png"],
		"weight": 0.98, "speed": 1.06, "jump": 1.02, "jumps": 2, "power": 1.03,
		"favorites": {"rising_knee": 1.4, "big_boot": 1.25, "elbow_drop": 1.2},
		"best": "Rising Knee, Big Boot (the roundhouse), Elbow Drop", "scale": 1.0,
		"signature": "signature_roundhouse", "signature_name": "ROUNDHOUSE KICK", "finisher": "go_to_sleep",
		"hold": "anaconda_vise",
	},
	"bjorn": {
		"name": "Bjorn the Beast", "tag": "BJORN",
		"align": "heel", "archetype": "powerhouse",
		"bio": "A cage fighter built like a tank. German suplex after German suplex, then the F-5.",
		"sheets": ["res://art/bjorn_a.png", "res://art/bjorn_b.png"],
		"weight": 1.3, "speed": 1.04, "jump": 0.96, "jumps": 2, "power": 1.15,
		"favorites": {"german_suplex": 1.45, "throws": 1.25, "spear": 1.2},
		"best": "German Suplex, every throw, Spear", "scale": 1.12, "body": 1.06,
		"signature": "signature_belly_to_belly", "signature_name": "OVERHEAD BELLY-TO-BELLY", "finisher": "beast_f5",
	},
	"creeper": {
		"name": "The Creeper", "tag": "CREEPER",
		"align": "face", "archetype": "bruiser",
		"bio": "Red and gold face paint, a fistful of worms, and he's coming to get ya.",
		"sheets": ["res://art/creeper_a.png", "res://art/creeper_b.png"],
		"weight": 1.12, "speed": 0.94, "jump": 0.96, "jumps": 2, "power": 1.08,
		"favorites": {"headbutt": 1.3, "stomp": 1.2, "throws": 1.15},
		"best": "Headbutt, Stomp, every throw", "scale": 1.06,
		"signature": "signature_club", "signature_name": "CLUBBING BLOW", "finisher": "pumphandle_fallaway",
	},
	"sarge": {
		"name": "Sgt. Smash", "tag": "SARGE",
		"align": "heel", "archetype": "bruiser",
		"bio": "A drill sergeant in a campaign hat. Barks orders, lays in the Sarge Cannon, then the Cobra Clutch.",
		"sheets": ["res://art/sarge_a.png", "res://art/sarge_b.png"],
		"weight": 1.15, "speed": 0.9, "jump": 0.92, "jumps": 2, "power": 1.08,
		"favorites": {"running_lariat": 1.35, "lariat": 1.25, "jab": 1.2},
		"best": "Running Lariat, Lariat, Jab", "scale": 1.06,
		"signature": "signature_sarge_cannon", "signature_name": "SARGE CANNON", "finisher": "cobra_clutch_finish",
		"hold": "cobra_clutch",
	},
	"vance": {
		"name": "Vance the Viper", "tag": "VANCE",
		"align": "heel", "archetype": "technician",
		"bio": "The apex predator. Stalks you, coils, and strikes out of nowhere.",
		"sheets": ["res://art/vance_a.png", "res://art/vance_b.png"],
		"weight": 1.02, "speed": 1.04, "jump": 1.02, "jumps": 2, "power": 1.04,
		"favorites": {"ddt": 1.4, "big_boot": 1.25, "stomp": 1.25},
		"best": "DDT, Big Boot (the punt), Stomp", "scale": 1.02,
		"signature": "signature_rope_ddt", "signature_name": "ROPE-HUNG DDT", "finisher": "viper_rko",
	},
	"wildfire": {
		"name": "The Wildfire Warrior", "tag": "WILDFIRE",
		"align": "face", "archetype": "powerhouse",
		"bio": "Face paint, tassels and pure intensity. Sprints to the ring and shakes the ropes.",
		"sheets": ["res://art/wildfire_a.png", "res://art/wildfire_b.png"],
		"weight": 1.12, "speed": 1.12, "jump": 1.0, "jumps": 2, "power": 1.1,
		"favorites": {"running_lariat": 1.3, "gorilla_press": 1.4, "throws": 1.15},
		"best": "Running Lariat, Gorilla Press, every throw", "scale": 1.08,
		"signature": "signature_wild_clothesline", "signature_name": "RUNNING CLOTHESLINE", "finisher": "press_and_splash",
	},
	"hunter": {
		"name": "Hunter Kingsley", "tag": "HUNTER",
		"align": "heel", "archetype": "bruiser",
		"bio": "The king of kings. Spits water into the lights, carries a sledgehammer, and ends it with the Pedigree.",
		"sheets": ["res://art/hunter_a.png", "res://art/hunter_b.png"],
		"weight": 1.1, "speed": 1.0, "jump": 0.98, "jumps": 2, "power": 1.1,
		"favorites": {"rising_knee": 1.3, "chair_shot": 1.35, "jab": 1.2},
		"best": "Rising Knee, Chair Shot, Jab", "scale": 1.06,
		"signature": "signature_spinebuster", "signature_name": "SPINEBUSTER", "finisher": "pedigree",
	},
	"glitter": {
		"name": "Glitterdust", "tag": "GLITTER",
		"align": "heel", "archetype": "technician",
		"bio": "Gold from head to toe. Bizarre, theatrical, and the Curtain Call.",
		"sheets": ["res://art/glitter_a.png", "res://art/glitter_b.png"],
		"weight": 0.98, "speed": 1.0, "jump": 1.0, "jumps": 2, "power": 1.0,
		"favorites": {"uppercut": 1.3, "ddt": 1.25, "jab": 1.15},
		"best": "Uppercut, DDT (the bulldog), Jab", "scale": 1.0,
		"signature": "signature_bulldog", "signature_name": "RUNNING BULLDOG", "finisher": "curtain_call",
	},
	# By request: eight more.
	"inferno": {
		"name": "Inferno", "tag": "INFERNO",
		"align": "heel", "archetype": "giant",
		"bio": "The Gravedigger's masked brother. Seven feet of fire: raises his arms and the ring posts burn.",
		"sheets": ["res://art/inferno_a.png", "res://art/inferno_b.png"],
		"weight": 1.38, "speed": 0.86, "jump": 0.92, "jumps": 2, "power": 1.16,
		"favorites": {"uppercut": 1.4, "lariat": 1.2, "throws": 1.15},
		"best": "Uppercut, Lariat, every throw", "scale": 1.2, "body": 1.12,
		"signature": "signature_flying_clothesline", "signature_name": "FLYING CLOTHESLINE", "finisher": "inferno_chokeslam",
		"sits_up": true,
	},
	"bastion": {
		"name": "Bastion the Animal", "tag": "BASTION",
		"align": "face", "archetype": "powerhouse",
		"bio": "Built like a gorilla. Crouches in the fireworks, then spinebuster, thumbs down, and the Animal Bomb.",
		"sheets": ["res://art/bastion_a.png", "res://art/bastion_b.png"],
		"weight": 1.3, "speed": 0.98, "jump": 0.95, "jumps": 2, "power": 1.14,
		"favorites": {"spinebuster": 1.4, "falling_powerbomb": 1.35, "spear": 1.2},
		"best": "Spinebuster, Powerbomb, Spear", "scale": 1.12, "body": 1.06,
		"signature": "signature_spinebuster", "signature_name": "SPINEBUSTER", "finisher": "animal_bomb",
	},
	"kirk": {
		"name": "Kirk Angler", "tag": "KIRK",
		"align": "heel", "archetype": "technician",
		"bio": "An Olympic gold medalist with a broken neck. Suplexes forever, the Olympic Slam, and the Ankle Lock. It's true!",
		"sheets": ["res://art/kirk_a.png", "res://art/kirk_b.png"],
		"weight": 1.05, "speed": 1.04, "jump": 1.0, "jumps": 2, "power": 1.06,
		"favorites": {"german_suplex": 1.5, "throws": 1.3},
		"best": "German Suplex, every throw", "scale": 1.0,
		"signature": "signature_rolling_germans", "signature_name": "ROLLING GERMANS", "finisher": "olympic_slam",
		"hold": "ankle_lock",
	},
	"jace": {
		"name": "Jace Harding", "tag": "JACE",
		"align": "face", "archetype": "flyer",
		"bio": "Face paint, a mess of colored hair and no fear at all. Jumps off anything for the Swanton Bomb.",
		"sheets": ["res://art/jace_a.png", "res://art/jace_b.png"],
		"weight": 0.88, "speed": 1.1, "jump": 1.12, "jumps": 3, "power": 0.94,
		"favorites": {"dropkick": 1.35, "leg_drop": 1.3, "elbow_drop": 1.2},
		"best": "Dropkick, Leg Drop, Elbow Drop", "scale": 0.98,
		"signature": "signature_whisper", "signature_name": "WHISPER IN THE WIND", "finisher": "swanton_bomb",
	},
	"mack": {
		"name": "Mack Harding", "tag": "MACK",
		"align": "face", "archetype": "technician",
		"bio": "Jace's big brother. Sick of being second. The Side Effect, the Twist of Fate, and DELETE!",
		"sheets": ["res://art/mack_a.png", "res://art/mack_b.png"],
		"weight": 1.02, "speed": 1.02, "jump": 1.04, "jumps": 2, "power": 1.02,
		"favorites": {"leg_drop": 1.3, "ddt": 1.3, "jab": 1.15},
		"best": "Leg Drop, DDT, Jab", "scale": 1.0,
		"signature": "signature_side_effect", "signature_name": "SIDE EFFECT", "finisher": "twist_of_fate",
	},
	"goldbrick": {
		"name": "Goldbrick", "tag": "BRICK",
		"align": "face", "archetype": "powerhouse",
		"bio": "Bald, goateed and undefeated. Walks out through the sparks, then spear, Jackhammer. Who's next?",
		"sheets": ["res://art/goldbrick_a.png", "res://art/goldbrick_b.png"],
		"weight": 1.3, "speed": 1.06, "jump": 0.94, "jumps": 2, "power": 1.16,
		"favorites": {"spear": 1.45, "running_spear": 1.45, "throws": 1.2},
		"best": "Spear, every throw", "scale": 1.1, "body": 1.04,
		"signature": "signature_brick_spear", "signature_name": "THE SPEAR", "finisher": "brick_jackhammer",
		"no_sell": 0.08,
	},
	"stingray": {
		"name": "Stingray", "tag": "STINGRAY",
		"align": "face", "archetype": "bruiser",
		"bio": "White face paint, black trenchcoat, drops in from the rafters. The Stinger Splash and the Scorpion Death Drop.",
		"sheets": ["res://art/stingray_a.png", "res://art/stingray_b.png"],
		"weight": 1.06, "speed": 1.04, "jump": 1.02, "jumps": 2, "power": 1.06,
		"favorites": {"ddt": 1.35, "chair_shot": 1.3, "running_lariat": 1.2},
		"best": "DDT, Chair Shot (the bat), Running Lariat", "scale": 1.04,
		"signature": "signature_stinger_splash", "signature_name": "STINGER SPLASH", "finisher": "scorpion_death_drop",
		"hold": "scorpion_deathlock",
	},
	"shin": {
		"name": "Shin Nakamachi", "tag": "SHIN",
		"align": "heel", "archetype": "bruiser",
		"bio": "The king of strong style. Wobbles, shakes, says come on, then a knee to the head: Boma Ye.",
		"sheets": ["res://art/shin_a.png", "res://art/shin_b.png"],
		"weight": 1.0, "speed": 1.04, "jump": 1.02, "jumps": 2, "power": 1.05,
		"favorites": {"rising_knee": 1.5, "big_boot": 1.25, "combo_kick": 1.2},
		"best": "Rising Knee, Big Boot", "scale": 1.02,
		"signature": "signature_good_vibrations", "signature_name": "GOOD VIBRATIONS", "finisher": "boma_ye",
	},
	# ...and six from the old days.
	"rusty": {
		"name": "Rusty Rhoades", "tag": "RUSTY",
		"align": "face", "archetype": "bruiser",
		"bio": "The American Dreamer. A little round in the middle, all heart, and the bionic elbow.",
		"sheets": ["res://art/rusty_a.png", "res://art/rusty_b.png"],
		"weight": 1.18, "speed": 0.92, "jump": 0.94, "jumps": 2, "power": 1.08,
		"favorites": {"elbow_drop": 1.4, "jab": 1.3, "flying_elbow": 1.25},
		"best": "Elbow Drop, Jab, Flying Elbow", "scale": 1.06,
		"signature": "signature_bionic_elbow", "signature_name": "BIONIC ELBOW", "finisher": "cosmic_elbow",
	},
	"ricky": {
		"name": "Ricky Riverboat", "tag": "RICKY",
		"align": "face", "archetype": "technician",
		"bio": "The Dragon. Crisp chops, arm drags, and a crossbody off the top rope.",
		"sheets": ["res://art/ricky_a.png", "res://art/ricky_b.png"],
		"weight": 0.96, "speed": 1.08, "jump": 1.06, "jumps": 2, "power": 1.0,
		"favorites": {"lariat": 1.3, "hip_toss": 1.35, "flying_elbow": 1.2},
		"best": "Lariat (the chop), Hip Toss (the arm drag), Flying Elbow", "scale": 1.0,
		"signature": "signature_dragon_chops", "signature_name": "DRAGON CHOPS", "finisher": "dragon_crossbody",
	},
	"billion": {
		"name": "The Billion Dollar Man", "tag": "BILLION",
		"align": "heel", "archetype": "technician",
		"bio": "Everybody's got a price. Laughs at you, then puts you to sleep with the Billion Dollar Dream.",
		"sheets": ["res://art/billion_a.png", "res://art/billion_b.png"],
		"weight": 1.05, "speed": 0.98, "jump": 0.98, "jumps": 2, "power": 1.04,
		"favorites": {"jab": 1.3, "elbow_drop": 1.3, "throws": 1.15},
		"best": "Jab, Elbow Drop, every throw", "scale": 1.02,
		"signature": "signature_fist_drop", "signature_name": "FIST DROP", "finisher": "billion_dollar_dream",
		"hold": "billion_dream",
	},
	"flawless": {
		"name": "Mr. Flawless", "tag": "FLAWLESS",
		"align": "heel", "archetype": "technician",
		"bio": "Absolutely flawless at everything. Slaps the gum away, then the Perfect-plex.",
		"sheets": ["res://art/flawless_a.png", "res://art/flawless_b.png"],
		"weight": 1.0, "speed": 1.04, "jump": 1.02, "jumps": 2, "power": 1.04,
		"favorites": {"throws": 1.3, "rising_knee": 1.2, "jab": 1.15},
		"best": "Every throw, Rising Knee, Jab", "scale": 1.0,
		"signature": "signature_neck_snap", "signature_name": "NECK SNAP", "finisher": "flawless_plex",
	},
	"yokohama": {
		"name": "Yokohama", "tag": "YOKOHAMA",
		"align": "heel", "archetype": "giant",
		"bio": "A sumo giant the size of a car. Barely jumps, barely moves, and sits on you from the second rope.",
		"sheets": ["res://art/yokohama_a.png", "res://art/yokohama_b.png"],
		"weight": 1.55, "speed": 0.74, "jump": 0.84, "jumps": 1, "power": 1.22,
		"favorites": {"headbutt": 1.3, "leg_drop": 1.35, "throws": 1.2},
		"best": "Headbutt, Leg Drop, every throw", "scale": 1.3, "body": 1.18,
		"signature": "signature_samoan_drop", "signature_name": "SAMOAN DROP", "finisher": "banzai_drop",
		"no_sell": 0.1,
	},
	"sheik": {
		"name": "The Steel Sheik", "tag": "SHEIK",
		"align": "heel", "archetype": "powerhouse",
		"bio": "Curled boots, a big mustache and the Camel Clutch. He will make you humble.",
		"sheets": ["res://art/sheik_a.png", "res://art/sheik_b.png"],
		"weight": 1.12, "speed": 0.92, "jump": 0.94, "jumps": 2, "power": 1.06,
		"favorites": {"stomp": 1.3, "german_suplex": 1.25, "throws": 1.2},
		"best": "Stomp, German Suplex, every throw", "scale": 1.04,
		"signature": "signature_gutwrench", "signature_name": "GUTWRENCH SUPLEX", "finisher": "steel_camel_clutch",
	},
	# Tag partners and stablemates (scripts/tag_teams.gd), by request.
	"marty": {
		"name": "Marty Jett", "tag": "MARTY",
		"align": "face", "archetype": "flyer",
		"bio": "One half of the Rockers with Heartthrob Hayden. A mullet, a superkick and the Rocker Dropper.",
		"sheets": ["res://art/marty_a.png", "res://art/marty_b.png"],
		"weight": 0.9, "speed": 1.1, "jump": 1.08, "jumps": 2, "power": 0.96,
		"favorites": {"dropkick": 1.35, "big_boot": 1.3, "flying_elbow": 1.2},
		"best": "Dropkick, Big Boot (the superkick), Flying Elbow", "scale": 0.98,
		"signature": "signature_flying_forearm", "signature_name": "FLYING FOREARM", "finisher": "rocker_dropper",
	},
	"anvil": {
		"name": "The Anvil", "tag": "ANVIL",
		"align": "face", "archetype": "powerhouse",
		"bio": "Brent Hartley's brother-in-law and tag partner in the Hart Foundation. A big black goatee and a bearhug.",
		"sheets": ["res://art/anvil_a.png", "res://art/anvil_b.png"],
		"weight": 1.28, "speed": 0.94, "jump": 0.92, "jumps": 2, "power": 1.12,
		"favorites": {"spear": 1.3, "lariat": 1.3, "throws": 1.2},
		"best": "Spear (the shoulder tackle), Lariat, every throw", "scale": 1.1, "body": 1.04,
		"signature": "signature_clothesline", "signature_name": "SHORT-ARM CLOTHESLINE", "finisher": "anvil_crush",
	},
	"owen": {
		"name": "Owen Hartley", "tag": "OWEN",
		"align": "heel", "archetype": "technician",
		"bio": "Brent Hartley's little brother, sick of his shadow. Missile dropkicks, the enzuigiri and the Sharpshooter.",
		"sheets": ["res://art/owen_a.png", "res://art/owen_b.png"],
		"weight": 0.96, "speed": 1.06, "jump": 1.06, "jumps": 2, "power": 1.0,
		"favorites": {"dropkick": 1.35, "leg_sweep": 1.25, "throws": 1.15},
		"best": "Dropkick, Leg Sweep, every throw", "scale": 0.98,
		"signature": "signature_roundhouse", "signature_name": "ENZUIGIRI", "finisher": "owen_heel_kick", "hold": "sharpshooter",
	},
	"bulldog": {
		"name": "Bulldog Davies", "tag": "BULLDOG",
		"align": "face", "archetype": "powerhouse",
		"bio": "The Hart Foundation's man from Manchester. Holds a suplex up for days, then the running powerslam.",
		"sheets": ["res://art/bulldog_a.png", "res://art/bulldog_b.png"],
		"weight": 1.2, "speed": 1.0, "jump": 0.96, "jumps": 2, "power": 1.1,
		"favorites": {"throws": 1.3, "running_lariat": 1.25, "spinebuster": 1.2},
		"best": "Every throw, Running Lariat", "scale": 1.06, "body": 1.02,
		"signature": "signature_spinebuster", "signature_name": "SPINEBUSTER", "finisher": "bulldog_powerslam",
	},
	"kojo": {
		"name": "Kojo Kingstown", "tag": "KOJO",
		"align": "face", "archetype": "flyer",
		"bio": "The New Day's high flyer. Dances to the ring, boom drop, and Trouble in Paradise.",
		"sheets": ["res://art/kojo_a.png", "res://art/kojo_b.png"],
		"weight": 0.88, "speed": 1.14, "jump": 1.12, "jumps": 3, "power": 0.94,
		"favorites": {"dropkick": 1.35, "elbow_drop": 1.3, "rising_knee": 1.2},
		"best": "Dropkick, Elbow Drop (the boom drop), Rising Knee", "scale": 0.98,
		"signature": "signature_headscissors", "signature_name": "SOS", "finisher": "trouble_in_paradise",
	},
	"bigeli": {
		"name": "Big Eli", "tag": "BIG ELI",
		"align": "face", "archetype": "powerhouse",
		"bio": "The New Day's powerhouse. Straps down, belly-to-belly suplexes and the Big Ending.",
		"sheets": ["res://art/bigeli_a.png", "res://art/bigeli_b.png"],
		"weight": 1.32, "speed": 0.98, "jump": 0.94, "jumps": 2, "power": 1.14,
		"favorites": {"spear": 1.35, "throws": 1.3},
		"best": "Spear, every throw", "scale": 1.1, "body": 1.05,
		"signature": "signature_belly_to_belly", "signature_name": "BELLY-TO-BELLY", "finisher": "big_ending",
	},
	"xander": {
		"name": "Xander Woodley", "tag": "XANDER",
		"align": "face", "archetype": "technician",
		"bio": "The New Day's brains. A trombone, a gamer's grin, and the tornado DDT: Lost in the Woods.",
		"sheets": ["res://art/xander_a.png", "res://art/xander_b.png"],
		"weight": 0.98, "speed": 1.06, "jump": 1.04, "jumps": 2, "power": 1.0,
		"favorites": {"ddt": 1.35, "rising_knee": 1.3, "elbow_drop": 1.2},
		"best": "DDT, Rising Knee, Elbow Drop", "scale": 1.0,
		"signature": "signature_whisper", "signature_name": "HONOR ROLL", "finisher": "lost_in_the_woods",
	},
}
const ORDER := ["hank", "duke", "rayo", "boulder", "colossus", "jacques", "clover", "silas", "clint", "digger",
		"rex", "mangler", "santos", "hayden", "brent", "hustle", "ronan", "mcmann", "shay", "johnny",
		"spike", "bjorn", "creeper", "sarge", "vance", "wildfire", "hunter", "glitter",
		"inferno", "bastion", "kirk", "jace", "mack", "goldbrick", "stingray", "shin",
		"rusty", "ricky", "billion", "flawless", "yokohama", "sheik",
		"marty", "anvil", "owen", "bulldog", "kojo", "bigeli", "xander"]


## Make `w` into wrestler `id`. `alt` picks the alternate colors.
## Call it once, before the wrestler is added to the arena.
static func apply(w: Wrestler, id: String, alt: bool) -> void:
	var d := info(id)
	w.character = id
	w.sprite_sheet = sheet(id, alt)
	w.weight = d["weight"]
	w.run_speed *= d["speed"]
	w.jump_velocity *= d["jump"]
	w.double_jump_velocity *= d["jump"]
	w.max_jumps = d["jumps"]
	w.power = d["power"]
	w.favorites = d["favorites"]
	w.sprite_scale = d["scale"]
	w.body_scale = d.get("body", 1.0)
	w.signature = d["signature"]
	w.signature_name = d["signature_name"]
	w.finisher = d["finisher"]
	w.signature_hold = d.get("hold", "camel_clutch")
	w.no_sell_chance = d.get("no_sell", 0.0)
	w.sits_up = d.get("sits_up", false)
	w.move_style = d.get("style", id)
	w.archetype = Archetypes.of(d)
	var arch := Archetypes.info(w.archetype)
	var feel: Dictionary = arch.get("feel", {})
	w.ground_accel *= float(feel.get("ground_accel", 1.0))
	w.air_accel *= float(feel.get("air_accel", 1.0))
	w.gravity *= float(feel.get("gravity", 1.0))
	w.max_fall_speed *= float(feel.get("max_fall_speed", 1.0))
	w.max_jumps = maxi(w.max_jumps, int(arch.get("jumps", 0)))


## Career mode can turn your wrestler: id -> "face" / "heel" for this match.
static var align_override: Dictionary = {}


## "face" or "heel" (made-up wrestlers saved before there was a choice are faces).
static func alignment(id: String) -> String:
	if align_override.has(id):
		return align_override[id]
	return "heel" if str(info(id).get("align", "face")) == "heel" else "face"


## 0..1 bars for the select screen.
static func stat_bars(id: String) -> Dictionary:
	var d := info(id)
	return {
		"Power": clampf((d["power"] - 0.8) / 0.4, 0.05, 1.0),
		"Speed": clampf((d["speed"] - 0.8) / 0.4, 0.05, 1.0),
		"Weight": clampf((d["weight"] - 0.7) / 0.6, 0.05, 1.0),
		"Air": clampf((d["jump"] - 0.9) / 0.2 * 0.6 + (d["jumps"] - 2) * 0.4, 0.05, 1.0),
	}


# ------------------------------------------------------------ made in the game
#
# Create a Wrestler (scripts/creator.gd) saves new wrestlers, and edits to the
# ones above, to SAVE_FILE. A saved wrestler is the same kind of entry as the
# ones above, plus:
#  look, alt_look - what they look like (see SpriteMaker): the sheets are
#                   drawn from these instead of loaded from "sheets"
#  outfits        - optional: their extra outfits, whole looks with a "name"
#                   (see Outfits); built-ins get theirs from Outfits.EXTRA
#  theme          - entrance music (a Roster id: "theme_<id>.ogg"), or an
#                   imported song's user://music/ path (see MyMusic)
#  entrance       - entrance style (see Entrance.STYLES) and "pyro" color
#  build          - the editor's own settings (size, stat points), so it can
#                   open them again the way they were made
# Made-up wrestlers get ids starting with "cw_". An edited built-in keeps its
# id, and "Reset" deletes the edit.

const SAVE_FILE := "user://wrestlers.json"
const SHEET_CACHE := "user://sheets/"
const CUSTOM_PREFIX := "cw_"

static var _created: Dictionary = {}     ## id -> entry, in the order they were made.
static var _edited: Dictionary = {}      ## Built-in id -> the edited entry.
static var _loaded := false
static var _sheets: Dictionary = {}      ## Look hash -> ImageTexture, drawn this session.
static var save_path := SAVE_FILE        ## Tests point this somewhere else (use_save_file()).
## Create a Wrestler's "Watch entrance": the wrestler as they are in the
## editor (not saved), under PREVIEW_ID. Not on the select screen.
const PREVIEW_ID := "cw_preview"
static var _preview: Dictionary = {}


## Everyone on the select screen: the built-ins, then the ones you made.
static func ids() -> Array:
	_load()
	return ORDER + _created.keys()


static func has(id: String) -> bool:
	_load()
	return WRESTLERS.has(id) or _created.has(id) or (id == PREVIEW_ID and not _preview.is_empty())


static func is_custom(id: String) -> bool:
	_load()
	return _created.has(id)


static func is_edited(id: String) -> bool:
	_load()
	return _edited.has(id)


## Everything about wrestler `id` (with any edits).
static func info(id: String) -> Dictionary:
	_load()
	if id == PREVIEW_ID and not _preview.is_empty():
		return _preview
	if _created.has(id):
		return _created[id]
	if _edited.has(id):
		var d: Dictionary = WRESTLERS[id].duplicate(true)
		d.merge(_edited[id], true)
		return d
	return WRESTLERS[id]


## The built-in wrestler as they shipped (no edits).
static func original(id: String) -> Dictionary:
	return WRESTLERS[id]


## Their sprite sheet: loaded from art/, or drawn from their look. With a
## `belt` (a Titles belt), it's drawn with the belt round their waist.
static func sheet(id: String, alt: bool = false, belt: String = "") -> Texture2D:
	var d := info(id)
	var key := "alt_look" if alt else "look"
	if belt != "":
		var look := look_of(id, alt)
		if look.get("look") == null:
			look["look"] = {}
		look["look"]["belt"] = belt
		return look_texture(look)
	if d.has(key):
		return look_texture(d[key])
	return load(d["sheets"][1 if alt else 0])


## Their look as the editor sees it: built-ins come from art/looks.json.
static func look_of(id: String, alt: bool = false) -> Dictionary:
	var d := info(id)
	var key := "alt_look" if alt else "look"
	if d.has(key):
		return (d[key] as Dictionary).duplicate(true)
	return SpriteMaker.builtin_look((d["sheets"][1 if alt else 0] as String).get_file().get_basename())


## How many outfits they have: main gear, alternate, then Outfits.extras.
static func outfit_count(id: String) -> int:
	return 2 + _extras(id).size()


static func outfit_name(id: String, n: int) -> String:
	n = posmod(n, outfit_count(id))
	return Outfits.BASE_NAMES[n] if n < 2 else _extras(id)[n - 2][0]


## Outfit `n`'s look (0 and 1 are look_of's main and alternate).
static func outfit_look(id: String, n: int) -> Dictionary:
	n = posmod(n, outfit_count(id))
	if n < 2:
		return look_of(id, n == 1)
	return (_extras(id)[n - 2][1] as Dictionary).duplicate(true)


## Outfit `n`'s sprite sheet. The extras are drawn the first time (then kept).
static func outfit_sheet(id: String, n: int) -> Texture2D:
	n = posmod(n, outfit_count(id))
	if n < 2:
		return sheet(id, n == 1)
	return look_texture(_extras(id)[n - 2][1])


## Outfit `n` with `belt` worn round the waist (champions on the way to the ring).
static func outfit_belt_sheet(id: String, n: int, belt: String) -> Texture2D:
	if posmod(n, outfit_count(id)) < 2:
		return sheet(id, posmod(n, outfit_count(id)) == 1, belt)
	var look := outfit_look(id, n)
	if look.get("look") == null:
		look["look"] = {}
	look["look"]["belt"] = belt
	return look_texture(look)


## Just outfit `n`'s standing frame (quick, for the select screen).
static func outfit_portrait(id: String, n: int) -> Texture2D:
	n = posmod(n, outfit_count(id))
	if n < 2:
		return sheet(id, n == 1)
	var hash := JSON.stringify(_extras(id)[n - 2][1], "", true).md5_text()
	if _sheets.has(hash):
		return _sheets[hash]
	if not _portraits.has(hash):
		_portraits[hash] = ImageTexture.create_from_image(SpriteMaker.frame(_extras(id)[n - 2][1], 0))
	return _portraits[hash]


static var _portraits: Dictionary = {}   ## Look hash -> one standing frame.


static func _extras(id: String) -> Array:
	var d := info(id)
	return Outfits.extras(id, look_of(id), d.get("outfits"))


## Entrance music track (Audio.play_music): "theme_<id>", or the path of a
## song imported in Create a Wrestler (see MyMusic). A song that's gone
## falls back to their own theme.
static func theme(id: String) -> String:
	var t := str(info(id).get("theme", id))
	if MyMusic.is_song(t):
		if FileAccess.file_exists(t):
			return t
		t = id if WRESTLERS.has(id) else str(info(id).get("of", "hank"))
		if not WRESTLERS.has(t):
			t = "hank"
	return "theme_" + t


## The announcer saying their name (only the built-ins have one).
static func voice(id: String) -> String:
	if id == PREVIEW_ID:
		id = str(_preview.get("of", ""))
	return "name_" + id if WRESTLERS.has(id) else ""


## A sheet drawn from `look`. Drawing takes most of a second, so each one is
## kept (in memory and in SHEET_CACHE) and drawn only once.
static func look_texture(look: Dictionary) -> Texture2D:
	var hash := JSON.stringify(look, "", true).md5_text()
	if _sheets.has(hash):
		return _sheets[hash]
	var path := SHEET_CACHE + hash + ".png"
	var img: Image = null
	if FileAccess.file_exists(path):
		img = Image.load_from_file(path)
	if img == null or img.get_size() != SpriteMaker.sheet_size():
		img = SpriteMaker.sheet(look)
		DirAccess.make_dir_recursive_absolute(SHEET_CACHE)
		img.save_png(path)
	var tex := ImageTexture.create_from_image(img)
	_sheets[hash] = tex
	return tex


## Set (or, with {}, clear) the wrestler being previewed as PREVIEW_ID: a
## whole entry, like a made-up wrestler's. "of" is who they are in the editor.
static func set_preview(entry: Dictionary) -> void:
	_preview = entry


## Save a made-up wrestler (id "" = a new one). Returns its id.
static func save_created(id: String, entry: Dictionary) -> String:
	_load()
	if id == "" or not _created.has(id):
		var n := 1
		while _created.has(CUSTOM_PREFIX + str(n)):
			n += 1
		id = CUSTOM_PREFIX + str(n)
	_created[id] = entry
	_save()
	return id


## Save edits to a built-in wrestler.
static func save_edit(id: String, entry: Dictionary) -> void:
	_load()
	_edited[id] = entry
	_save()


## Delete a made-up wrestler, or throw away the edits to a built-in.
static func remove(id: String) -> void:
	_load()
	_created.erase(id)
	_edited.erase(id)
	_save()


## Save to (and load from) another file: tests use their own.
static func use_save_file(path: String) -> void:
	save_path = path
	reload_saves()


## Read the save file again (tests, or after it changed on disk). Not
## "reload": Roster.reload() would reload the script itself.
static func reload_saves() -> void:
	_loaded = false
	_load()


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_created = {}
	_edited = {}
	if not FileAccess.file_exists(save_path):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not data is Dictionary:
		push_warning("Roster: couldn't read " + save_path)
		return
	for entry in data.get("created", []):
		if entry is Dictionary and entry.has("id") and entry.has("look"):
			_created[entry["id"]] = _fix_numbers(entry)
	var edited: Dictionary = data.get("edited", {})
	for id in edited:
		if WRESTLERS.has(id):
			_edited[id] = _fix_numbers(edited[id])


## JSON has no whole numbers: put back the ones the game counts with.
static func _fix_numbers(entry: Dictionary) -> Dictionary:
	if entry.has("jumps"):
		entry["jumps"] = int(entry["jumps"])
	return entry


static func _save() -> void:
	var created: Array = []
	for id in _created:
		var entry: Dictionary = _created[id]
		entry["id"] = id
		created.append(entry)
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		push_warning("Roster: couldn't save " + save_path)
		return
	f.store_string(JSON.stringify({"created": created, "edited": _edited}, "\t"))
