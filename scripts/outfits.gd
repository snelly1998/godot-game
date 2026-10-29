class_name Outfits
extends RefCounted
## Alternate ring gear. Everyone has their main gear and the alternate
## colors from art/ (outfits 0 and 1), then the extra outfits here, which are
## drawn in the game from their main look (SpriteMaker), so they need no
## new art. You pick one on the character select screen.
##
## An outfit is a change to the main look: new trunks / boots / mask colors,
## and "look" keys to change (null takes one off). Only the gear changes: skin,
## hair and the rest of the face stay theirs unless an outfit says otherwise.
## A made-up wrestler saves their own outfits as whole looks ("outfits" in
## their Roster entry); anyone without any gets GENERIC.

## Their outfits 0 and 1 (the sheets in art/).
const BASE_NAMES := ["Main gear", "Alternate"]
const MAX_EXTRA := 4  ## Outfits a made-up wrestler can save, on top of their main gear.

## Keys of a look that are the wrestler, not their gear: an outfit keeps them.
const BODY_KEYS := ["skin", "skin_d", "hair", "hair_color", "torso", "beard", "mustache", "eyebrow"]

const BLACK := [30, 30, 36, 255]
const WHITE := [240, 240, 240, 255]
const GOLD := [240, 200, 60, 255]
const RED := [200, 40, 50, 255]

## Roster id -> extra outfits.
const EXTRA := {
	"hank": [
		{"name": "Black and white", "trunks": BLACK, "boots": WHITE, "look": {"cuffs": WHITE}},
		{"name": "Stars and stripes", "trunks": [40, 90, 210, 255], "boots": WHITE, "look": {"cuffs": RED}},
	],
	"duke": [
		{"name": "Cream and gold", "trunks": GOLD, "boots": WHITE, "look": {"hat": WHITE, "hat_band": GOLD, "cuffs": GOLD}},
		{"name": "Black and orange", "trunks": BLACK, "boots": BLACK, "look": {"hat": BLACK, "hat_band": [240, 140, 40, 255], "cuffs": [240, 140, 40, 255]}},
	],
	"rayo": [
		{"name": "Silver", "trunks": [190, 195, 205, 255], "boots": BLACK, "mask": [190, 195, 205, 255], "look": {"mask_trim": BLACK, "cuffs": BLACK}},
		{"name": "Green and gold", "trunks": [40, 150, 70, 255], "boots": GOLD, "mask": [40, 150, 70, 255], "look": {"mask_trim": GOLD, "cuffs": GOLD}},
	],
	"boulder": [
		{"name": "Blue", "trunks": [40, 90, 210, 255], "boots": BLACK, "look": {"cuffs": [40, 90, 210, 255]}},
		{"name": "White and gold", "trunks": WHITE, "boots": GOLD, "look": {"cuffs": GOLD}},
	],
	"colossus": [
		{"name": "Purple", "trunks": [130, 50, 170, 255], "boots": BLACK},
		{"name": "Suit", "trunks": BLACK, "boots": BLACK, "look": {"jacket": BLACK, "tie": RED, "pants": true}},
	],
	"clover": [
		{"name": "Red and gold", "trunks": RED, "boots": GOLD, "look": {"hat": RED, "hat_band": GOLD}},
		{"name": "Black", "trunks": BLACK, "boots": [40, 150, 70, 255], "look": {"hat": BLACK, "hat_band": [40, 150, 70, 255]}},
	],
	"silas": [
		{"name": "Black", "trunks": BLACK, "boots": BLACK},
		{"name": "Snakeskin", "trunks": [150, 120, 50, 255], "boots": [60, 45, 30, 255], "look": {"snake": [40, 40, 46, 255], "snake_mark": GOLD}},
	],
	"clint": [
		{"name": "Red", "trunks": [150, 30, 40, 255], "boots": BLACK},
		{"name": "Blue jeans", "trunks": [60, 80, 130, 255], "boots": BLACK, "look": {"pants": true}},
	],
	"digger": [
		{"name": "Biker", "trunks": [60, 80, 130, 255], "boots": BLACK, "look": {"pants": true, "cuffs": BLACK}},
		{"name": "Grey", "trunks": [100, 100, 110, 255], "boots": BLACK, "look": {"cuffs": [180, 180, 190, 255]}},
	],
	"rex": [
		{"name": "Gold robe", "trunks": GOLD, "boots": GOLD, "look": {"jacket": GOLD, "tie": WHITE, "cuffs": null}},
		{"name": "Red", "trunks": RED, "boots": WHITE, "look": {"cuffs": WHITE}},
	],
	"jacques": [
		{"name": "Blue", "trunks": [40, 50, 100, 255], "boots": BLACK},
		{"name": "Brown", "trunks": [110, 75, 50, 255], "boots": [60, 45, 30, 255]},
	],
	"mangler": [
		{"name": "Unmasked", "trunks": [60, 45, 30, 255], "boots": [35, 30, 28, 255], "mask": null, "look": {"hair": "long"}},
		{"name": "Tie-dye", "trunks": [235, 100, 175, 255], "boots": [35, 30, 28, 255], "mask": null, "look": {"hair": "long", "cuffs": [150, 220, 60, 255]}},
	],
	"santos": [
		{"name": "Purple", "trunks": [130, 50, 170, 255], "boots": BLACK, "look": {"cuffs": GOLD}},
		{"name": "Black and gold", "trunks": BLACK, "boots": GOLD, "look": {"cuffs": GOLD}},
	],
	"hustle": [
		{"name": "Camo", "trunks": [90, 105, 60, 255], "boots": [90, 105, 60, 255], "look": {"pants": true, "cuffs": [90, 105, 60, 255]}},
		{"name": "Red", "trunks": RED, "boots": WHITE, "look": {"cuffs": RED}},
	],
	"ronan": [
		{"name": "Navy", "trunks": [40, 50, 100, 255], "boots": BLACK, "look": {"cuffs": [40, 50, 100, 255]}},
		{"name": "Black and gold", "trunks": BLACK, "boots": BLACK, "look": {"cuffs": GOLD}},
	],
	"hayden": [
		{"name": "Cowboy", "trunks": WHITE, "boots": [110, 75, 50, 255], "look": {"hat": [110, 75, 50, 255], "hat_band": BLACK}},
		{"name": "Red and black", "trunks": RED, "boots": BLACK},
	],
	"mcmann": [
		{"name": "Grey suit", "trunks": [110, 110, 120, 255], "boots": [20, 18, 20, 255], "look": {"jacket": [110, 110, 120, 255], "tie": [40, 90, 210, 255]}},
		{"name": "Black suit", "trunks": BLACK, "boots": [20, 18, 20, 255], "look": {"jacket": BLACK, "tie": GOLD}},
	],
	"shay": [
		{"name": "Tracksuit", "trunks": [40, 150, 70, 255], "boots": WHITE, "look": {"jacket": [40, 150, 70, 255], "tie": WHITE}},
		{"name": "Black", "trunks": BLACK, "boots": BLACK, "look": {"jacket": BLACK, "tie": BLACK}},
	],
	"brent": [
		{"name": "Red", "trunks": RED, "boots": BLACK, "look": {"glasses": BLACK}},
		{"name": "Silver", "trunks": [190, 195, 205, 255], "boots": [240, 110, 180, 255]},
	],
	"johnny": [
		{"name": "Gold jumpsuit", "trunks": GOLD, "boots": WHITE, "look": {"jacket": GOLD, "tie": WHITE}},
		{"name": "Red jumpsuit", "trunks": RED, "boots": WHITE, "look": {"jacket": RED, "tie": GOLD}},
	],
	"inferno": [
		{"name": "Unmasked", "trunks": RED, "boots": BLACK, "mask": null, "look": {"hair": "long", "beard": [30, 26, 28, 255]}},
		{"name": "Corporate", "trunks": BLACK, "boots": BLACK, "mask": null, "look": {"hair": "none", "beard": [40, 34, 30, 255], "jacket": BLACK, "tie": RED, "pants": true}},
	],
	"bastion": [
		{"name": "Red and black", "trunks": RED, "boots": BLACK},
		{"name": "Silver", "trunks": [190, 195, 205, 255], "boots": BLACK},
	],
	"kirk": [
		{"name": "Gold", "trunks": GOLD, "boots": WHITE},
		{"name": "Black", "trunks": BLACK, "boots": BLACK},
	],
	"jace": [
		{"name": "Green and black", "trunks": [40, 150, 70, 255], "boots": BLACK, "look": {"hair_color": [40, 180, 80, 255]}},
		{"name": "Rainbow", "trunks": [60, 90, 200, 255], "boots": RED, "look": {"hair_color": [230, 70, 150, 255], "eye_paint": [240, 200, 60, 255]}},
	],
	"mack": [
		{"name": "Shattered", "trunks": BLACK, "boots": BLACK, "look": {"hair_color": [235, 235, 235, 255], "jacket": BLACK, "tie": GOLD}},
		{"name": "Green", "trunks": [40, 150, 70, 255], "boots": BLACK},
	],
	"goldbrick": [
		{"name": "Red", "trunks": RED, "boots": BLACK},
		{"name": "Silver", "trunks": [190, 195, 205, 255], "boots": BLACK},
	],
	"stingray": [
		{"name": "Surfer", "trunks": [240, 120, 40, 255], "boots": WHITE, "look": {"hair": "top", "hair_color": [250, 225, 120, 255], "paint": [240, 120, 40, 255], "eye_paint": [40, 120, 220, 255], "pants": null}},
		{"name": "Pack red", "trunks": RED, "boots": BLACK, "look": {"paint": WHITE, "eye_paint": RED}},
	],
	"shin": [
		{"name": "Purple and gold", "trunks": [130, 50, 170, 255], "boots": GOLD},
		{"name": "White", "trunks": WHITE, "boots": RED},
	],
	"rusty": [
		{"name": "Polka dots", "trunks": [240, 200, 60, 255], "boots": BLACK, "look": {"jacket": [240, 200, 60, 255], "tie": BLACK}},
		{"name": "Red", "trunks": RED, "boots": WHITE},
	],
	"ricky": [
		{"name": "Blue", "trunks": [40, 90, 210, 255], "boots": [40, 90, 210, 255]},
		{"name": "White", "trunks": WHITE, "boots": WHITE},
	],
	"billion": [
		{"name": "Tuxedo", "trunks": BLACK, "boots": BLACK, "look": {"jacket": BLACK, "tie": GOLD, "pants": true}},
		{"name": "Green", "trunks": [40, 150, 70, 255], "boots": GOLD},
	],
	"flawless": [
		{"name": "Pink", "trunks": [235, 100, 175, 255], "boots": BLACK},
		{"name": "Black and gold", "trunks": BLACK, "boots": GOLD},
	],
	"yokohama": [
		{"name": "Red", "trunks": RED},
		{"name": "White", "trunks": WHITE},
	],
	"sheik": [
		{"name": "White", "trunks": WHITE, "boots": RED},
		{"name": "Blue", "trunks": [40, 90, 210, 255], "boots": WHITE},
	],
	"marty": [
		{"name": "Heartthrobs pink", "trunks": [230, 90, 160, 255], "boots": WHITE},
		{"name": "Leather", "trunks": BLACK, "boots": BLACK, "look": {"jacket": BLACK, "tie": BLACK}},
	],
	"anvil": [
		{"name": "Black and pink", "trunks": BLACK, "boots": [240, 110, 180, 255]},
		{"name": "Red", "trunks": RED, "boots": BLACK},
	],
	"owen": [
		{"name": "Black", "trunks": BLACK, "boots": BLACK},
		{"name": "Silver", "trunks": [190, 195, 205, 255], "boots": [40, 90, 210, 255]},
	],
	"bulldog": [
		{"name": "Red", "trunks": RED, "boots": [30, 60, 160, 255]},
		{"name": "Black", "trunks": BLACK, "boots": BLACK},
	],
	"kojo": [
		{"name": "Gold", "trunks": GOLD, "boots": [40, 150, 70, 255]},
		{"name": "Pink", "trunks": [235, 100, 175, 255], "boots": WHITE},
	],
	"bigeli": [
		{"name": "Pink", "trunks": [235, 100, 175, 255], "boots": WHITE},
		{"name": "Green", "trunks": [40, 150, 70, 255], "boots": GOLD},
	],
	"xander": [
		{"name": "Gold", "trunks": GOLD, "boots": [150, 60, 200, 255]},
		{"name": "Blue", "trunks": [70, 170, 240, 255], "boots": WHITE},
	],
}

## For anyone not in EXTRA (and made-up wrestlers who haven't saved any).
const GENERIC := [
	{"name": "Blackout", "trunks": BLACK, "boots": BLACK, "mask": "keep", "look": {"jacket": "keep", "cuffs": "keep"}},
	{"name": "White and gold", "trunks": WHITE, "boots": GOLD, "mask": "keep", "look": {"jacket": "keep", "cuffs": "keep"}},
]


## The extra outfits for wrestler `id` as [name, look] pairs, made from
## their main look `base`. `saved` is the list Create a Wrestler saved for
## them (whole looks with a "name"), used instead when there is one.
static func extras(id: String, base: Dictionary, saved = null) -> Array:
	var out: Array = []
	if saved is Array:
		for i in saved.size():
			var l: Dictionary = (saved[i] as Dictionary).duplicate(true)
			var name := str(l.get("name", "Outfit %d" % (i + 2)))
			l.erase("name")
			out.append([name, l])
		return out
	for o in EXTRA.get(id, GENERIC):
		out.append([o["name"], dress(base, o)])
	return out


## `base` wearing outfit `o` (see EXTRA). "keep" on a color key means the
## outfit's trunks color, but only if they had that gear on already.
static func dress(base: Dictionary, o: Dictionary) -> Dictionary:
	var l := base.duplicate(true)
	if not l.get("look") is Dictionary:
		l["look"] = {}
	for key in ["trunks", "boots", "mask"]:
		if not o.has(key):
			continue
		if str(o[key]) == "keep":
			if l.get(key) != null:
				l[key] = o["trunks"]
		else:
			l[key] = o[key]
	var gear: Dictionary = l["look"]
	var changes: Dictionary = o.get("look", {})
	for key in changes:
		var v = changes[key]
		if v == null:
			gear.erase(key)
		elif str(v) == "keep":
			if gear.get(key):
				gear[key] = o["trunks"] if key != "cuffs" else o["boots"]
		else:
			gear[key] = v
	return l


## `gear` worn by `person`: the gear's colors and props, their own body.
static func on_body(gear: Dictionary, person: Dictionary) -> Dictionary:
	var l := gear.duplicate(true)
	var mine: Dictionary = l["look"]
	var theirs: Dictionary = person.get("look", {})
	for key in BODY_KEYS:
		if theirs.has(key):
			mine[key] = theirs[key]
		else:
			mine.erase(key)
	return l
