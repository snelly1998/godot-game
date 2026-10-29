class_name Archetypes
extends RefCounted
## Wrestler archetypes: what kind of wrestler someone is. Each one swaps some
## of the standard moves for its own (same buttons, different move, its own
## animation) and changes how they move and take punishment.
##
## Every Roster entry has an "archetype" (one of ORDER). A wrestler without
## one (a made-up one saved before there were archetypes, say) gets one
## guessed from their stats: see of().
##
##  name    - shown on the select screen and in the move list
##  blurb   - one line on how they play
##  moves   - standard move or throw -> this archetype's own version
##            (Wrestler.MOVES / Wrestler.THROWS; the version's "like" is the move it replaces)
##  feel    - multipliers on Wrestler's movement: ground_accel, air_accel, gravity, max_fall_speed
##  jumps   - at least this many jumps (High Flyers get a triple jump)
##  traits  - true/false perks the game checks with Wrestler.has_trait():
##            kip_up       - always springs up off their back
##            armor        - heavy strikes on the ground shrug off light hits (ARMOR_DAMAGE)
##            too_big      - can't be lifted (LIFTS) except by a Giant or Powerhouse
##            lifts_anyone - can lift a Giant
##            shake_off    - hit stun wears off faster (SHAKE_OFF)
##            counters     - wider reversal windows (COUNTER_WINDOW)
##            strong_grip  - holds last longer before they break free (GRIP)

const ORDER := ["cruiser", "flyer", "technician", "bruiser", "powerhouse", "giant"]

const ARCHETYPES := {
	"cruiser": {
		"name": "Cruiserweight", "short": "CRUISER",
		"blurb": "Quick on their feet and quicker with their kicks.",
		"moves": {"big_boot": "spin_kick", "uppercut": "flip_kick", "running_spear": "running_knee",
				"ddt": "tornado_ddt"},
		"feel": {"ground_accel": 1.35, "air_accel": 1.2},
		"traits": {"kip_up": true},
	},
	"flyer": {
		"name": "High Flyer", "short": "HIGH FLYER",
		"blurb": "Floats through the air. Triple jump, dives and splashes.",
		"moves": {"flying_elbow": "flying_crossbody", "leg_drop": "shooting_star", "running_lariat": "running_dive",
				"spear": "flying_forearm"},
		"feel": {"gravity": 0.88, "max_fall_speed": 0.92, "air_accel": 1.3},
		"jumps": 3,
		"traits": {"kip_up": true},
	},
	"technician": {
		"name": "Technician", "short": "TECHNICIAN",
		"blurb": "Suplexes, holds and counters. Reverses more than anyone.",
		"moves": {"big_boot": "euro_uppercut", "leg_sweep": "drop_toe_hold", "german_suplex": "dragon_suplex",
				"ddt": "brainbuster"},
		"feel": {},
		"traits": {"counters": true},
	},
	"bruiser": {
		"name": "Bruiser", "short": "BRUISER",
		"blurb": "A brawler. Big rights, headbutts and piledrivers. Hard to stun.",
		"moves": {"big_boot": "big_right", "lariat": "discus_lariat", "headbutt": "head_smash",
				"ddt": "piledriver"},
		"feel": {},
		"traits": {"shake_off": true},
	},
	"powerhouse": {
		"name": "Powerhouse", "short": "POWERHOUSE",
		"blurb": "Lifts anyone, giants too. Power slams and bombs.",
		"moves": {"big_boot": "forearm_smash", "spear": "shoulder_tackle", "gorilla_press": "military_press",
				"ddt": "powerbomb"},
		"feel": {"ground_accel": 0.9},
		"traits": {"lifts_anyone": true, "strong_grip": true},
	},
	"giant": {
		"name": "Giant", "short": "GIANT",
		"blurb": "Slow, huge, too big to lift. Heavy hits plough through jabs.",
		"moves": {"big_boot": "giant_chop", "spear": "giant_boot", "uppercut": "skull_crush",
				"gorilla_press": "chokeslam"},
		"feel": {"ground_accel": 0.75, "air_accel": 0.85},
		"traits": {"armor": true, "too_big": true, "lifts_anyone": true},
	},
}

## The archetypes' own moves for the move list: [name, what it does].
const MOVE_NAMES := {
	"spin_kick": ["Spinning Heel Kick", "Spin round and whip the back heel into their head."],
	"flip_kick": ["Backflip Kick", "Flip backwards, kicking them up under the chin on the way over."],
	"running_knee": ["Flying Knee", "Leap off the run, knee first into the jaw."],
	"tornado_ddt": ["Tornado DDT", "Swing round them, then spike them head first."],
	"flying_crossbody": ["Flying Crossbody", "Fly in flat and land across them. You both go down."],
	"shooting_star": ["Shooting Star Press", "A backflip in the air, landing chest first on them."],
	"running_dive": ["Running Dive", "Headfirst off the run, flat out, into them."],
	"flying_forearm": ["Flying Forearm", "Leap across the ring forearm first."],
	"euro_uppercut": ["European Uppercut", "A forearm driven up under the chin. Pops them up for more."],
	"drop_toe_hold": ["Drop Toe Hold", "Drop and hook their ankles: flat on their back."],
	"dragon_suplex": ["Dragon Suplex", "Full nelson, then bridged all the way over."],
	"brainbuster": ["Brainbuster", "Up upside down, then dropped right on the head."],
	"big_right": ["Big Right Hand", "Thrown from the hip. Slow, but it hurts."],
	"discus_lariat": ["Discus Lariat", "Spin all the way round into the lariat. Hits like a truck."],
	"head_smash": ["Headbutt", "Grab them by the ears and headbutt them square."],
	"piledriver": ["Piledriver", "Upside down between your knees, then sit out on it."],
	"forearm_smash": ["Forearm Smash", "A clubbing forearm across the jaw."],
	"shoulder_tackle": ["Shoulder Tackle", "Shoulder down, straight through them."],
	"military_press": ["Military Press", "Hold them up there, arms locked, then drop them."],
	"powerbomb": ["Powerbomb", "Up on your shoulders and down on their back."],
	"giant_chop": ["Overhand Chop", "A huge hand brought down on the chest."],
	"giant_boot": ["Big Boot Charge", "A few long strides and a boot the size of their head."],
	"skull_crush": ["Skull Crusher", "Both fists down on top of the head. Spikes them into the mat."],
	"chokeslam": ["Chokeslam", "By the throat, up high, and down."],
}

## Throws that pick someone up off the mat. A Giant can't be lifted
## (see too_big) except by a Giant or a Powerhouse.
const LIFTS := ["gorilla_press", "military_press", "chokeslam", "falling_powerbomb", "sky_toss",
		"powerbomb", "piledriver", "brainbuster", "back_body_drop"]
const ARMOR_DAMAGE := 6.0      ## Armored heavy strikes keep going through hits this big or smaller...
const ARMOR_TAKEN := 0.75      ## ...and only take this much of the damage.
const SHAKE_OFF := 0.8         ## Bruisers' hit stun lasts this much as long.
const COUNTER_WINDOW := 1.5    ## Technicians' reversal windows are this much longer.
const GRIP := 1.25             ## Powerhouses hold on this much longer.
const LIFT_FAIL_STAGGER := 0.45  ## Tried to lift a Giant: they don't budge, and we reel back this long.


## The archetype of roster entry `d` (Roster.info()): its own, or one
## guessed from its stats.
static func of(d: Dictionary) -> String:
	var own := str(d.get("archetype", ""))
	if ARCHETYPES.has(own):
		return own
	return guess(d)


## Best fit for a wrestler's stats: big and heavy = Giant, light with extra
## jumps = High Flyer, and so on.
static func guess(d: Dictionary) -> String:
	var weight := float(d.get("weight", 1.0))
	var speed := float(d.get("speed", 1.0))
	var jumps := int(d.get("jumps", 2))
	var power := float(d.get("power", 1.0))
	if weight >= 1.35 or float(d.get("scale", 1.0)) >= 1.2:
		return "giant"
	if jumps >= 3 or (weight <= 0.95 and float(d.get("jump", 1.0)) >= 1.05):
		return "flyer"
	if weight <= 0.9 or speed >= 1.12:
		return "cruiser"
	if power >= 1.08 and weight >= 1.1:
		return "powerhouse"
	if power >= 1.06:
		return "bruiser"
	return "technician"


static func info(id: String) -> Dictionary:
	return ARCHETYPES.get(id, {})


static func display_name(id: String) -> String:
	return str(info(id).get("name", ""))


## `move` as archetype `id` does it (the standard move if it has no version of its own).
static func version(id: String, move: String) -> String:
	return str(info(id).get("moves", {}).get(move, move))


## Archetype `id`'s own moves, as [standard move, its version].
static func own_moves(id: String) -> Array:
	var out := []
	var moves: Dictionary = info(id).get("moves", {})
	for m in moves:
		out.append([m, moves[m]])
	return out
