class_name Roster
extends RefCounted
## The wrestlers you can pick on the character select screen. Each one is
## plain data: the sprite sheets, a few stats, and the moves they're best at.
## To add a wrestler, draw a sheet (same 103-frame layout as art/wrestler_p1.png)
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

const WRESTLERS := {
	"hank": {
		"name": "Hurricane Hank", "tag": "HANK",
		"bio": "Big, blond and unstoppable. Slow, but he hits like a truck.",
		"sheets": ["res://art/hank_a.png", "res://art/hank_b.png"],
		"weight": 1.25, "speed": 0.88, "jump": 0.94, "jumps": 2, "power": 1.12,
		"favorites": {"big_boot": 1.3, "leg_drop": 1.3},
		"best": "Big Boot, Leg Drop", "scale": 1.08,
		"signature": "signature_boot", "signature_name": "HURRICANE BOOT", "finisher": "hurricane_leg_drop",
	},
	"duke": {
		"name": "Dazzlin' Duke", "tag": "DUKE",
		"bio": "Shades, hat, attitude. Flies off anything for his elbow drop.",
		"sheets": ["res://art/duke_a.png", "res://art/duke_b.png"],
		"weight": 1.0, "speed": 1.05, "jump": 1.03, "jumps": 2, "power": 1.0,
		"favorites": {"elbow_drop": 1.5, "flying_elbow": 1.2},
		"best": "Elbow Drop, Flying Elbow", "scale": 1.0,
		"signature": "signature_elbow", "signature_name": "DAZZLE ELBOW", "finisher": "diamond_elbow",
	},
	"rayo": {
		"name": "El Rayo", "tag": "RAYO",
		"bio": "Masked high-flyer. Light and fast, with a triple jump.",
		"sheets": ["res://art/rayo_a.png", "res://art/rayo_b.png"],
		"weight": 0.8, "speed": 1.15, "jump": 1.08, "jumps": 3, "power": 0.9,
		"favorites": {"dropkick": 1.3, "rising_knee": 1.25},
		"best": "Dropkick, Rising Knee", "scale": 0.9,
		"signature": "signature_rocket", "signature_name": "RAYO ROCKET", "finisher": "relampago_swing",
	},
	"boulder": {
		"name": "The Boulder", "tag": "BOULDER",
		"bio": "Raises one eyebrow, then slams you. Best throws in the game.",
		"sheets": ["res://art/boulder_a.png", "res://art/boulder_b.png"],
		"weight": 1.1, "speed": 1.0, "jump": 1.0, "jumps": 2, "power": 1.05,
		"favorites": {"throws": 1.25, "spear": 1.2},
		"best": "Every throw, Spear", "scale": 1.03,
		"signature": "signature_spear", "signature_name": "BOULDER SPEAR", "finisher": "boulder_slam",
	},
	# The legends update. Loose parodies, original names.
	"colossus": {
		"name": "The Colossus", "tag": "COLOSSUS",
		"bio": "Seven feet of giant. Barely jumps, barely flies, hits like a wrecking ball.",
		"sheets": ["res://art/colossus_a.png", "res://art/colossus_b.png"],
		"weight": 1.5, "speed": 0.78, "jump": 0.86, "jumps": 2, "power": 1.2,
		"favorites": {"jab": 1.3, "lariat": 1.25, "headbutt": 1.2},
		"best": "Jab, Lariat, Headbutt", "scale": 1.3, "body": 1.2,
		"signature": "signature_knockout", "signature_name": "KNOCKOUT PUNCH", "finisher": "colossus_chokeslam",
	},
	"clover": {
		"name": "Wee Clover", "tag": "CLOVER",
		"bio": "A tiny leprechaun with a mean shin kick. Hard to hit, easy to launch.",
		"sheets": ["res://art/clover_a.png", "res://art/clover_b.png"],
		"weight": 0.62, "speed": 1.2, "jump": 1.08, "jumps": 3, "power": 0.82,
		"favorites": {"leg_sweep": 1.4, "dropkick": 1.3, "headbutt": 1.3},
		"best": "Leg Sweep, Dropkick, Headbutt", "scale": 0.66, "body": 0.72,
		"signature": "signature_shin", "signature_name": "SHAMROCK SHIN KICK", "finisher": "clover_splash",
	},
	"silas": {
		"name": "Silas the Serpent", "tag": "SILAS",
		"bio": "Quiet, cold, and always carrying a bag. You don't want to know what's in it.",
		"sheets": ["res://art/silas_a.png", "res://art/silas_b.png"],
		"weight": 1.05, "speed": 0.98, "jump": 0.98, "jumps": 2, "power": 1.05,
		"favorites": {"ddt": 1.5, "lariat": 1.2},
		"best": "DDT, Lariat", "scale": 1.04,
		"signature": "signature_clothesline", "signature_name": "SHORT-ARM CLOTHESLINE", "finisher": "serpent_ddt",
	},
	"clint": {
		"name": "Ice Cold Clint", "tag": "CLINT",
		"bio": "Bald, mean and thirsty. Kicks you in the gut, then drops you with the Stunner.",
		"sheets": ["res://art/clint_a.png", "res://art/clint_b.png"],
		"weight": 1.08, "speed": 1.05, "jump": 1.0, "jumps": 2, "power": 1.08,
		"favorites": {"stomp": 1.4, "big_boot": 1.2, "jab": 1.2},
		"best": "Stomp, Big Boot, Jab", "scale": 1.03,
		"signature": "signature_press", "signature_name": "THESZ PRESS", "finisher": "ice_cold_stunner",
	},
	"digger": {
		"name": "The Gravedigger", "tag": "DIGGER",
		"bio": "Sits straight up when you think he's done. Then it's lights out.",
		"sheets": ["res://art/digger_a.png", "res://art/digger_b.png"],
		"weight": 1.28, "speed": 0.92, "jump": 0.96, "jumps": 2, "power": 1.12,
		"favorites": {"uppercut": 1.3, "throws": 1.15},
		"best": "Uppercut, every throw", "scale": 1.14, "body": 1.08,
		"signature": "signature_old_school", "signature_name": "OLD SCHOOL", "finisher": "tombstone_drop",
	},
	"rex": {
		"name": "Dandy Rex Royal", "tag": "REX",
		"bio": "Sixteen-time champ (he says). Chops, struts, and the figure four. WOOO!",
		"sheets": ["res://art/rex_a.png", "res://art/rex_b.png"],
		"weight": 0.98, "speed": 1.02, "jump": 1.0, "jumps": 2, "power": 1.02,
		"favorites": {"lariat": 1.3, "jab": 1.2},
		"best": "Lariat (the chop), Jab", "scale": 1.0,
		"signature": "signature_chop", "signature_name": "KNIFE-EDGE CHOP", "finisher": "royal_figure_four", "hold": "figure_four",
	},
	"jacques": {
		"name": "Jacques the Giant", "tag": "JACQUES",
		"bio": "The biggest man in the game. One jump, all power. Just try to slam him.",
		"sheets": ["res://art/jacques_a.png", "res://art/jacques_b.png"],
		"weight": 1.6, "speed": 0.7, "jump": 0.82, "jumps": 1, "power": 1.25,
		"favorites": {"headbutt": 1.4, "throws": 1.2},
		"best": "Headbutt, every throw", "scale": 1.42, "body": 1.25,
		"signature": "signature_giant_headbutt", "signature_name": "GIANT HEADBUTT", "finisher": "giant_sitdown",
	},
	"mangler": {
		"name": "The Mangler", "tag": "MANGLER",
		"bio": "Masked, unhinged and impossible to keep down. Brings a sock to every fight.",
		"sheets": ["res://art/mangler_a.png", "res://art/mangler_b.png"],
		"weight": 1.15, "speed": 0.94, "jump": 0.98, "jumps": 2, "power": 1.08,
		"favorites": {"ddt": 1.35, "rising_knee": 1.25, "elbow_drop": 1.2},
		"best": "DDT, Rising Knee, Elbow Drop", "scale": 1.06, "body": 1.04,
		"signature": "signature_running_knee", "signature_name": "RUNNING KNEE", "finisher": "mangler_claw",
	},
	"santos": {
		"name": "Switchblade Santos", "tag": "SANTOS",
		"bio": "Slick hair, gold chains, a toothpick, and the best crucifix powerbomb around.",
		"sheets": ["res://art/santos_a.png", "res://art/santos_b.png"],
		"weight": 1.1, "speed": 1.0, "jump": 0.98, "jumps": 2, "power": 1.06,
		"favorites": {"falling_powerbomb": 1.4, "jab": 1.2},
		"best": "Powerbomb, Jab", "scale": 1.06,
		"signature": "signature_backhand", "signature_name": "BAD GUY BACKHAND", "finisher": "switchblade_edge", "hold": "crossface",
	},
	"hustle": {
		"name": "Big Jon Hustle", "tag": "HUSTLE",
		"bio": "Never gives up. Shoulder blocks, the shuffle, and you can't see him coming.",
		"sheets": ["res://art/hustle_a.png", "res://art/hustle_b.png"],
		"weight": 1.12, "speed": 1.02, "jump": 1.0, "jumps": 2, "power": 1.06,
		"favorites": {"spear": 1.25, "elbow_drop": 1.25, "throws": 1.1},
		"best": "Spear (the shoulder), Elbow Drop", "scale": 1.05,
		"signature": "signature_shoulder", "signature_name": "SHOULDER BLOCK", "finisher": "hustle_adjustment", "hold": "crossface",
	},
	"ronan": {
		"name": "Ronan the Ruler", "tag": "RONAN",
		"bio": "Head of the table. Superman punch, then a spear that folds you in half.",
		"sheets": ["res://art/ronan_a.png", "res://art/ronan_b.png"],
		"weight": 1.15, "speed": 1.06, "jump": 1.02, "jumps": 2, "power": 1.1,
		"favorites": {"spear": 1.35, "running_spear": 1.35, "jab": 1.15},
		"best": "Spear, Jab", "scale": 1.08,
		"signature": "signature_superman", "signature_name": "SUPERMAN PUNCH", "finisher": "rulers_spear",
	},
	"hayden": {
		"name": "Heartthrob Hayden", "tag": "HAYDEN",
		"bio": "The showstopper. Kips up, flies off the top, and tunes up the band.",
		"sheets": ["res://art/hayden_a.png", "res://art/hayden_b.png"],
		"weight": 0.92, "speed": 1.1, "jump": 1.06, "jumps": 2, "power": 1.0,
		"favorites": {"big_boot": 1.35, "flying_elbow": 1.25, "elbow_drop": 1.2},
		"best": "Big Boot (the superkick), Flying Elbow", "scale": 0.98,
		"signature": "signature_superkick", "signature_name": "SUPERKICK", "finisher": "sweet_chin_serenade",
	},
	"mcmann": {
		"name": "Mr. McMann", "tag": "McMANN",
		"bio": "The boss. Wrestles in a suit, power-walks everywhere, and fires people.",
		"sheets": ["res://art/mcmann_a.png", "res://art/mcmann_b.png"],
		"weight": 1.0, "speed": 0.9, "jump": 0.92, "jumps": 2, "power": 0.95,
		"favorites": {"jab": 1.3, "chair_shot": 1.4},
		"best": "Jab (the slap), Chair Shot", "scale": 1.02,
		"signature": "signature_slap", "signature_name": "THE BOSS'S SLAP", "finisher": "pink_slip",
	},
	"shay": {
		"name": "Shay McMann", "tag": "SHAY",
		"bio": "The boss's kid. Can't punch, will jump off anything. Coast to coast!",
		"sheets": ["res://art/shay_a.png", "res://art/shay_b.png"],
		"weight": 0.95, "speed": 1.08, "jump": 1.1, "jumps": 2, "power": 0.95,
		"favorites": {"dropkick": 1.35, "elbow_drop": 1.3, "flying_elbow": 1.2},
		"best": "Dropkick, Elbow Drop", "scale": 1.0,
		"signature": "signature_shuffle", "signature_name": "SHUFFLE PUNCHES", "finisher": "coast_to_coast",
	},
	"brent": {
		"name": "Brent Hartley", "tag": "BRENT",
		"bio": "The excellence of execution. Pink shades, crisp technique, the Sharpshooter.",
		"sheets": ["res://art/brent_a.png", "res://art/brent_b.png"],
		"weight": 1.0, "speed": 1.0, "jump": 1.0, "jumps": 2, "power": 1.05,
		"favorites": {"leg_sweep": 1.3, "elbow_drop": 1.25, "throws": 1.15},
		"best": "Leg Sweep, Elbow Drop, every throw", "scale": 1.0,
		"signature": "signature_legsweep", "signature_name": "RUSSIAN LEGSWEEP", "finisher": "brent_sharpshooter", "hold": "sharpshooter",
	},
	"johnny": {
		"name": "Jukebox Johnny", "tag": "JOHNNY",
		"bio": "Sideburns, a white jumpsuit, a guitar, and a hip shake. Says he's the greatest ever.",
		"sheets": ["res://art/johnny_a.png", "res://art/johnny_b.png"],
		"weight": 1.02, "speed": 1.0, "jump": 0.98, "jumps": 2, "power": 0.98,
		"favorites": {"chair_shot": 1.4, "jab": 1.2, "ddt": 1.2},
		"best": "Chair Shot, Jab, DDT", "scale": 1.0,
		"signature": "signature_hip_attack", "signature_name": "HIP SHAKE ATTACK", "finisher": "shimmy_rattle_roll",
	},
}
const ORDER := ["hank", "duke", "rayo", "boulder", "colossus", "jacques", "clover", "silas", "clint", "digger",
		"rex", "mangler", "santos", "hayden", "brent", "hustle", "ronan", "mcmann", "shay", "johnny"]


## Make `w` into wrestler `id`. `alt` picks the alternate colors.
## Call it once, before the wrestler is added to the arena.
static func apply(w: Wrestler, id: String, alt: bool) -> void:
	var d: Dictionary = WRESTLERS[id]
	w.character = id
	w.sprite_sheet = load(d["sheets"][1 if alt else 0])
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


## 0..1 bars for the select screen.
static func stat_bars(id: String) -> Dictionary:
	var d: Dictionary = WRESTLERS[id]
	return {
		"Power": clampf((d["power"] - 0.8) / 0.4, 0.05, 1.0),
		"Speed": clampf((d["speed"] - 0.8) / 0.4, 0.05, 1.0),
		"Weight": clampf((d["weight"] - 0.7) / 0.6, 0.05, 1.0),
		"Air": clampf((d["jump"] - 0.9) / 0.2 * 0.6 + (d["jumps"] - 2) * 0.4, 0.05, 1.0),
	}
