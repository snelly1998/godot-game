class_name BodyParts
extends RefCounted
## Body part damage: every hit lands on the HEAD, the BODY or the LEGS, and
## each wrestler keeps a tally of how worn down each part is (Wrestler.hurt).
## Working one part over makes it pay off:
##  - more damage to that part, up to WORKED_BONUS more once it's fully worn;
##  - worn LEGS limp: slower walking and running, lower jumps;
##  - a worn BODY (the back and ribs) keeps you down longer after a knockdown;
##  - a worn HEAD stuns you longer and makes you groggy (dizzy) on getting up
##    sooner;
##  - a submission on a worn part is harder to escape and quicker to tap;
##  - a finisher that lands on a worn part is harder to kick out of.
## Nothing heals during a fall; a new fall (losing a stock) starts fresh.

const PARTS := ["head", "body", "legs"]
const WORN := 60.0              ## Wear (in damage taken there) for the full effect.
const WORKED_BONUS := 0.3       ## Up to this much more damage to a fully worn part.
const LIMP_SPEED := 0.75        ## Fully worn legs: walk and run at this speed...
const LIMP_JUMP := 0.85         ## ...and jump this high.
const BODY_DOWN_TIME := 0.6     ## Fully worn body: this much longer on the mat.
const HEAD_DIZZY_DROP := 35.0   ## Fully worn head: groggy on getting up this much sooner (toll).
const HEAD_STUN := 0.3          ## ...and stunned this much longer by every hit.
const HOLD_ESCAPE := 0.6        ## A hold on a fully worn part takes this much more to escape...
const HOLD_TAP := 0.3           ## ...and makes them tap this much sooner.
const FINISH_KICK_OUT := 0.5    ## A finisher on a fully worn part: this much harder to kick out of.

## Moves and throws by the part they hit (anything not listed hits the body).
const MOVE_PARTS := {
	# Head (and neck and jaw)
	"jab": "head", "hook": "head", "combo_kick": "head", "combo_uppercut": "head", "combo_hammer": "head",
	"lariat": "head", "uppercut": "head", "running_lariat": "head", "big_boot": "head", "headbutt": "head",
	"chair_shot": "head", "flying_elbow": "head", "dropkick": "head", "rising_knee": "head",
	"leg_drop": "head", "springboard_cutter": "head", "spin_kick": "head", "flip_kick": "head",
	"running_knee": "head", "flying_forearm": "head", "euro_uppercut": "head", "big_right": "head",
	"discus_lariat": "head", "head_smash": "head", "forearm_smash": "head", "giant_boot": "head",
	"skull_crush": "head", "ddt": "head", "tornado_ddt": "head", "brainbuster": "head",
	"piledriver": "head", "chokeslam": "head",
	# Legs
	"leg_sweep": "legs", "drop_toe_hold": "legs", "getup_kick": "legs",
	# Holds
	"camel_clutch": "body", "figure_four": "legs", "crossface": "head", "sharpshooter": "legs",
	"anaconda_vise": "head", "cobra_clutch": "head", "ankle_lock": "legs", "scorpion_deathlock": "legs",
	"billion_dream": "head",
}

## Finishers that don't land on the body.
const FINISHER_PARTS := {
	"hurricane_leg_drop": "head", "serpent_ddt": "head", "ice_cold_stunner": "head", "tombstone_drop": "head",
	"royal_figure_four": "legs", "mangler_claw": "head", "switchblade_edge": "head", "sweet_chin_serenade": "head",
	"brent_sharpshooter": "legs", "go_to_sleep": "head", "cobra_clutch_finish": "head", "viper_rko": "head",
	"pedigree": "head", "curtain_call": "head", "twist_of_fate": "head", "scorpion_death_drop": "head",
	"boma_ye": "head", "billion_dollar_dream": "head", "socko_elbow": "head", "stereo_superkicks": "head",
	"degeneration_pedigree": "head", "midnight_hour": "head", "rocker_dropper": "head",
	"owen_heel_kick": "head", "trouble_in_paradise": "head", "lost_in_the_woods": "head",
}

## Words in a signature's name that say where it lands.
const HEAD_WORDS := ["boot", "knockout", "slap", "roundhouse", "ddt", "bulldog", "neck", "clothesline",
		"elbow", "forearm", "headbutt", "fist", "shin", "chop", "whisper", "club", "superman", "axe"]
const LEG_WORDS := ["legsweep", "leg_sweep", "shuffle"]


## The part `move` (a move, throw, hold or signature) lands on.
static func part_of(move: String) -> String:
	var base := Wrestler.base_move(move)
	if MOVE_PARTS.has(move):
		return MOVE_PARTS[move]
	if MOVE_PARTS.has(base):
		return MOVE_PARTS[base]
	if move.begins_with("signature_"):
		for word in LEG_WORDS:
			if word in move:
				return "legs"
		for word in HEAD_WORDS:
			if word in move:
				return "head"
	return "body"


## The part the finisher with timeline `id` (finishers.gd) lands on.
static func finisher_part(id: String) -> String:
	return FINISHER_PARTS.get(id, "body")


## 0 to 1: how worn down a part with `wear` is.
static func worn(wear: float) -> float:
	return clampf(wear / WORN, 0.0, 1.0)


## Damage multiplier for a hit on a part with `wear`.
static func bonus(wear: float) -> float:
	return 1.0 + WORKED_BONUS * worn(wear)


static func limp_speed(legs: float) -> float:
	return lerpf(1.0, LIMP_SPEED, worn(legs))


static func limp_jump(legs: float) -> float:
	return lerpf(1.0, LIMP_JUMP, worn(legs))
