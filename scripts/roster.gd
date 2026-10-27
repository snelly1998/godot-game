class_name Roster
extends RefCounted
## The wrestlers you can pick on the character select screen. Each one is
## plain data: the sprite sheets, a few stats, and the moves they're best at.
## To add a wrestler, draw a sheet (same 71-frame layout as art/wrestler_p1.png)
## and add an entry here.
##
##  sheets      - main look, then an alternate color used in mirror matches
##  weight      - heavier = flies less far when hit
##  speed       - walk/run speed multiplier
##  jump        - jump height multiplier
##  jumps       - jumps before landing (2 = ground + double jump)
##  power       - damage multiplier for everything they do
##  favorites   - their signature-style moves: extra damage multiplier per move
##                ("throws" covers every throw)
##  scale       - how big they look (doesn't change hitboxes)
##  signature   - full meter + heavy (a move in Wrestler.SIGNATURES)
##  finisher    - ready after landing the signature (Finishers.TIMELINES)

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
		"signature": "signature_rocket", "signature_name": "RAYO ROCKET", "finisher": "lightning_springboard",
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
}
const ORDER := ["hank", "duke", "rayo", "boulder"]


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
	w.signature = d["signature"]
	w.signature_name = d["signature_name"]
	w.finisher = d["finisher"]


## 0..1 bars for the select screen.
static func stat_bars(id: String) -> Dictionary:
	var d: Dictionary = WRESTLERS[id]
	return {
		"Power": clampf((d["power"] - 0.8) / 0.4, 0.05, 1.0),
		"Speed": clampf((d["speed"] - 0.8) / 0.4, 0.05, 1.0),
		"Weight": clampf((d["weight"] - 0.7) / 0.6, 0.05, 1.0),
		"Air": clampf((d["jump"] - 0.9) / 0.2 * 0.6 + (d["jumps"] - 2) * 0.4, 0.05, 1.0),
	}
