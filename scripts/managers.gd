class_name Managers
extends RefCounted
## The managers: loose parodies, original names, like the wrestlers. They
## never wrestle. One walks out with their wrestler, stays at ringside the
## whole match, and gets involved (scripts/manager.gd does all that).
##
##  sheets   - the sprite sheet (tools/gen_story.py draws them), and the same
##             without what they carry, once it's been slid into the ring
##  item     - the weapon they slide in (an Item.Kind), or -1
##  tricks   - what they get up to, from TRICKS
##  clients  - the wrestlers they come out with by default (ids that aren't
##             on the roster are skipped)
##  align    - "face" or "heel": career storylines cast them by it

## What a manager can do from ringside:
##  distract - up on the apron, yelling at the ref: no counts, and he
##             doesn't see what goes on behind his back
##  weapon   - slides their item (or a chair) into the ring for their wrestler
##  shot     - a cheap shot at the other guy, by the ropes, with what they carry
##  salt     - a handful of salt in the eyes: dazed
##  trip     - grabs an ankle from the floor as the other guy runs the ropes
##  slap     - up on the apron, a slap across the face
##  rally    - bangs on the apron and gets the crowd going: their wrestler fires up
const TRICKS := ["distract", "weapon", "shot", "salt", "trip", "slap", "rally"]

const MANAGERS := {
	"bearer": {
		"name": "Percy Pallbearer", "tag": "PALLBEARER", "align": "heel",
		"bio": "Pale, in a black suit, and never without the urn. Raise it and his man gets back up.",
		"sheets": ["res://art/manager_bearer.png", "res://art/manager_bearer_empty.png"],
		"item": Item.Kind.URN, "tricks": ["rally", "shot", "weapon", "distract"],
		"clients": ["digger", "inferno"],
	},
	"heyman": {
		"name": "Saul Hayman", "tag": "HAYMAN", "align": "heel",
		"bio": "The advocate. Talks for his client, works the ref, and slides in a chair when nobody's looking.",
		"sheets": ["res://art/manager_heyman.png"],
		"item": Item.Kind.CHAIR, "tricks": ["distract", "weapon", "distract", "trip"],
		"clients": ["bjorn", "spike"],
	},
	"steph": {
		"name": "Steph McMann", "tag": "STEPH", "align": "heel",
		"bio": "The boss's daughter. Slaps people, books people, and brings her husband his sledgehammer.",
		"sheets": ["res://art/manager_steph.png"],
		"item": Item.Kind.SLEDGEHAMMER, "tricks": ["slap", "distract", "weapon"],
		"clients": ["hunter"],
	},
	"liz": {
		"name": "Lady Lizbeth", "tag": "LIZBETH", "align": "face",
		"bio": "The first lady of wrestling. She never cheats: she just gets the crowd behind her man.",
		"sheets": ["res://art/manager_liz.png"],
		"item": -1, "tricks": ["rally", "rally"],
		"clients": ["duke"],
	},
	"fuji": {
		"name": "Mr. Fujiyama", "tag": "FUJIYAMA", "align": "heel",
		"bio": "Tuxedo, bowler hat, a cane, and a pocket full of salt for your eyes.",
		"sheets": ["res://art/manager_fuji.png", "res://art/manager_fuji_empty.png"],
		"item": Item.Kind.CANE, "tricks": ["salt", "shot", "weapon", "distract"],
		"clients": ["yokohama"],
	},
	"jimmy": {
		"name": "Jimmy Heart", "tag": "JIMMY", "align": "heel",
		"bio": "The mouth of the south. Loud jackets, louder megaphone, and he'll hit you with it.",
		"sheets": ["res://art/manager_jimmy.png", "res://art/manager_jimmy_empty.png"],
		"item": Item.Kind.MEGAPHONE, "tricks": ["shot", "distract", "weapon", "trip"],
		"clients": ["johnny", "brent"],
	},
	"heenan": {
		"name": "Bobby \"The Brain\" Keenan", "tag": "KEENAN", "align": "heel",
		"bio": "The Brain. Runs the biggest family in wrestling, trips you from the floor and blames the ref.",
		"sheets": ["res://art/manager_heenan.png"],
		"item": Item.Kind.CHAIR, "tricks": ["distract", "trip", "weapon", "distract"],
		"clients": ["rex", "jacques", "flawless"],
	},
}
const ORDER := ["bearer", "heyman", "steph", "liz", "fuji", "jimmy", "heenan"]

## GameSettings.managers: each player slot's pick. AUTO is their wrestler's own.
const AUTO := "auto"
const NONE := ""


static func ids() -> Array:
	return ORDER.duplicate()


static func has(id: String) -> bool:
	return MANAGERS.has(id)


static func info(id: String) -> Dictionary:
	return MANAGERS[id]


static func name_of(id: String) -> String:
	return MANAGERS[id]["name"] if has(id) else id


static func tag_of(id: String) -> String:
	return MANAGERS[id]["tag"] if has(id) else id.to_upper()


static func alignment(id: String) -> String:
	return MANAGERS[id]["align"] if has(id) else "face"


## Who comes out with `wrestler_id` by default ("" for nobody).
static func default_for(wrestler_id: String) -> String:
	for id in ORDER:
		if wrestler_id in MANAGERS[id]["clients"]:
			return id
	return ""


## Their clients who are on the roster now.
static func clients(id: String) -> Array:
	return (MANAGERS[id]["clients"] as Array).filter(func(c): return Roster.has(c))


## A player's pick (AUTO, NONE or an id) for this wrestler: the manager, or "".
static func resolve(pick: String, wrestler_id: String) -> String:
	if pick == AUTO:
		return default_for(wrestler_id)
	return pick if has(pick) else ""


## The sprite sheet; `empty` is without what they carry.
static func sheet(id: String, empty := false) -> Texture2D:
	var sheets: Array = MANAGERS[id]["sheets"]
	return load(sheets[1] if empty and sheets.size() > 1 else sheets[0])


## Just the standing frame (menus, the career's scenes).
static func portrait(id: String) -> Texture2D:
	var frame := AtlasTexture.new()
	frame.atlas = sheet(id)
	frame.region = Rect2(0, 0, 48, 48)
	return frame


## "Manager: Saul Hayman" for a pick, on the select screen.
static func pick_label(pick: String, wrestler_id: String) -> String:
	if pick == AUTO:
		var d := default_for(wrestler_id)
		return "Manager: %s" % (name_of(d) if d != "" else "none")
	return "Manager: %s" % (name_of(pick) if has(pick) else "none")


## The next pick round the list: their own, none, then everyone.
static func next_pick(pick: String, step := 1) -> String:
	var picks: Array = [AUTO, NONE] + ORDER
	return picks[posmod(picks.find(pick) + step, picks.size())]
