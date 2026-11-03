class_name Titles
extends RefCounted
## The championship belts: what they look like, and who holds them.
##
## Five belts, the same ones Career mode fights over (Career.BELTS):
##  world    - the World Heavyweight Championship: a big gold plate with a
##             red stone and a crown, on a black strap.
##  tv       - the TV Championship: a silver plate shaped like a TV, its
##             screen lit blue, on a blue strap.
##  house    - the House Championship: a bronze plate shaped like a house
##             (a roof and a door), on a brown strap.
##  tag      - the Tag Team Championship: two gold plates on a red strap, one
##             for each of the champions.
##  hardcore - the Hardcore Championship: a dented, cracked plate held on
##             with duct tape, on a battered black strap.
## Every belt comes two ways: held up (held_texture(), a sprite of its own)
## and worn round the waist (drawn into the sprite sheet by SpriteMaker when
## a look has "belt" set, see Roster.sheet()).
##
## Who holds them: in a career, the career's champions (Career.belts). In Vs
## (and tournaments) there's a separate line of champions, saved in VS_FILE:
## they start vacant, and a Vs title match (GameSettings.title_match) crowns
## the winner. Champions come out wearing the belt (scripts/entrance.gd),
## hold it up in the ring, and hand it to the referee for the bell.

const VS_FILE := "user://titles.cfg"
const BELTS := ["world", "tv", "house", "tag", "hardcore"]
const NAMES := {"world": "World Heavyweight Championship", "tv": "TV Championship",
		"house": "House Championship", "tag": "Tag Team Championship", "hardcore": "Hardcore Championship"}
const SHORT := {"world": "World", "tv": "TV", "house": "House", "tag": "Tag Team", "hardcore": "Hardcore"}
## Colors (0-255): strap, plate, plate shadow, the stone in the middle, the
## plate's shine, and (dark straps) the stitching along the edges.
const LOOKS := {
	"world": {"strap": [28, 24, 32, 255], "plate": [240, 198, 64, 255], "plate_d": [168, 122, 28, 255],
			"gem": [220, 30, 44, 255], "shine": [255, 246, 190, 255], "trim": [200, 150, 40, 255]},
	"tv": {"strap": [40, 80, 190, 255], "plate": [205, 212, 226, 255], "plate_d": [118, 128, 146, 255],
			"gem": [90, 200, 255, 255], "shine": [255, 255, 255, 255]},
	"house": {"strap": [110, 66, 36, 255], "plate": [214, 140, 80, 255], "plate_d": [140, 84, 44, 255],
			"gem": [70, 170, 80, 255], "shine": [255, 214, 170, 255]},
	"tag": {"strap": [150, 24, 32, 255], "plate": [240, 198, 64, 255], "plate_d": [168, 122, 28, 255],
			"gem": [240, 240, 246, 255], "shine": [255, 246, 190, 255]},
	"hardcore": {"strap": [44, 40, 40, 255], "plate": [160, 164, 170, 255], "plate_d": [92, 94, 100, 255],
			"gem": [170, 20, 24, 255], "shine": [210, 214, 220, 255], "trim": [150, 150, 146, 255]},
}
## Your own looks for the belts (title menu > Ring & Belts), saved in
## DESIGN_FILE: belt -> {strap, plate, gem, trim: RingDesign.PALETTE names,
## style: the belt whose plate shape it has}. look() lays them over LOOKS.
const DESIGN_FILE := "user://belt_designs.cfg"
const DESIGN_PARTS := ["strap", "plate", "gem", "trim"]
const DESIGN_NAMES := {"strap": "Strap", "plate": "Plate", "gem": "Stone", "trim": "Stitching"}
const STYLE_NAMES := {"world": "Big Gold", "tv": "Television", "house": "House", "tag": "Twin Plates", "hardcore": "Busted Up"}
## Which belt shows when someone holds two (the World title outranks the rest).
const RANK := ["world", "hardcore", "tv", "house", "tag"]
## Old saves' belts under their old names.
const OLD_NAMES := {"mid": "tv"}

static var _file := VS_FILE
static var _vs: Dictionary = {}
static var _vs_loaded := false
static var _held: Dictionary = {}   ## Belt -> ImageTexture, drawn once.
static var _designs: Dictionary = {}
static var _designs_loaded := false
static var _design_file := DESIGN_FILE


## Which match types can be for a belt in Vs: the tag belts in a tag match
## (or a Tornado Tag), the singles belts in the rest (but not the ones with no
## single winner).
static func allowed(belt: String, match_type: String) -> bool:
	if match_type in ["rumble", "gauntlet", "chamber"]:
		return false
	return (belt == "tag") == (match_type in ["tag", "tornado"])


## The belts on offer for a Vs `match_type`, "" (no title) first.
static func choices(match_type: String) -> Array[String]:
	var out: Array[String] = [""]
	for b in BELTS:
		if allowed(b, match_type):
			out.append(b)
	return out


# ------------------------------------------------------------ who holds them

## The Vs champions: belt -> Array of Roster ids (two for the tag belts).
static func vs_belts() -> Dictionary:
	if not _vs_loaded:
		_vs_loaded = true
		var cfg := ConfigFile.new()
		if cfg.load(_file) == OK:
			for b in BELTS:
				_vs[b] = Array(cfg.get_value("titles", b, []))
	return _vs


static func vs_champions(belt: String) -> Array:
	return vs_belts().get(belt, [])


## Crown new Vs champions (an empty list leaves it vacant), and save.
static func crown_vs(belt: String, ids: Array) -> void:
	vs_belts()[belt] = ids.duplicate()
	var cfg := ConfigFile.new()
	for b in BELTS:
		cfg.set_value("titles", b, vs_belts().get(b, []))
	cfg.save(_file)


## For tests: keep the Vs champions in another file (starting empty), so a
## test run doesn't touch the real ones.
static func use_file(path: String) -> void:
	_file = path
	_vs = {}
	_vs_loaded = false
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


## The belt `id` holds in `belts` (belt -> ids), the highest-ranked one, or "".
static func belt_of(id: String, belts: Dictionary) -> String:
	for b in RANK:
		if (belts.get(b, []) as Array).has(id):
			return b
	for old in OLD_NAMES:
		if (belts.get(old, []) as Array).has(id):
			return OLD_NAMES[old]
	return ""


## "HANK", or "HANK & DUKE", or "Vacant".
static func holder_line(ids: Array) -> String:
	var names: Array[String] = []
	for id in ids:
		names.append(Roster.info(id)["tag"] if Roster.has(id) else String(id).to_upper())
	return " & ".join(names) if not names.is_empty() else "Vacant"


# ------------------------------------------------------------ your own designs

static func designs() -> Dictionary:
	if not _designs_loaded:
		_designs_loaded = true
		_designs = {}
		var cfg := ConfigFile.new()
		if cfg.load(_design_file) == OK:
			for b in BELTS:
				var d: Dictionary = cfg.get_value("belts", b, {})
				if not d.is_empty():
					_designs[b] = d
	return _designs


## For tests: keep the designs in another file (starting with none).
static func use_design_file(path: String) -> void:
	_design_file = path
	_designs = {}
	_designs_loaded = false
	_held.clear()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


static func _save_designs() -> void:
	var cfg := ConfigFile.new()
	for b in designs():
		cfg.set_value("belts", b, _designs[b])
	cfg.save(_design_file)
	_held.clear()  # (Drawn again with the new look.)


static func designed(belt: String) -> bool:
	return designs().has(belt)


## What's picked for `part` of `belt` ("" for the belt's own).
static func design_pick(belt: String, part: String) -> String:
	return str(designs().get(belt, {}).get(part, ""))


## The plate's shape: `belt`'s own, or the one picked for it.
static func style_of(belt: String) -> String:
	var s := design_pick(belt, "style")
	return s if s in BELTS else belt


## Step `part` (a DESIGN_PARTS color, or "style") of `belt` on by `step`.
static func cycle_design(belt: String, part: String, step: int = 1) -> void:
	var d: Dictionary = designs().get(belt, {}).duplicate()
	if part == "style":
		d["style"] = BELTS[posmod(BELTS.find(style_of(belt)) + step, BELTS.size())]
	else:
		var i := RingDesign.index_of(design_pick(belt, part))
		if i < 0:  # Start from the color nearest the belt's own.
			i = _nearest(_c(LOOKS[belt].get(part, LOOKS[belt]["plate"])))
		d[part] = RingDesign.PALETTE[posmod(i + step, RingDesign.PALETTE.size())][0]
	_designs[belt] = d
	_save_designs()


static func reset_design(belt: String) -> void:
	designs().erase(belt)
	_save_designs()


static func _nearest(c: Color) -> int:
	var best := 0
	var dist := INF
	for i in RingDesign.PALETTE.size():
		var p: Color = RingDesign.PALETTE[i][1]
		var d := Vector3(p.r - c.r, p.g - c.g, p.b - c.b).length()
		if d < dist:
			dist = d
			best = i
	return best


## `belt`'s colors (LOOKS' keys), with your design laid over them.
static func look(belt: String) -> Dictionary:
	belt = OLD_NAMES.get(belt, belt)
	var k: Dictionary = (LOOKS.get(belt, LOOKS["world"]) as Dictionary).duplicate()
	for part in DESIGN_PARTS:
		var pick := design_pick(belt, part)
		if pick == "":
			continue
		var c := RingDesign.color_named(pick)
		k[part] = [c.r8, c.g8, c.b8, 255]
		if part == "plate":
			var d := c.darkened(0.3)
			var l := c.lightened(0.6)
			k["plate_d"] = [d.r8, d.g8, d.b8, 255]
			k["shine"] = [l.r8, l.g8, l.b8, 255]
	return k


## Something that changes whenever `belt`'s design does ("" for none), for
## caching a sheet drawn with it.
static func design_key(belt: String) -> String:
	return JSON.stringify(designs().get(belt, {}), "", true) if designed(belt) else ""


# ------------------------------------------------------------ what they look like

## The belt held up (or hung on a wall): about 38x15 pixels.
static func held_texture(belt: String) -> Texture2D:
	if not _held.has(belt):
		_held[belt] = ImageTexture.create_from_image(held_image(belt))
	return _held[belt]


static func held_image(belt: String) -> Image:
	belt = OLD_NAMES.get(belt, belt)
	var k: Dictionary = look(belt)
	var strap := _c(k["strap"])
	var strap_d := strap.darkened(0.3)
	var plate := _c(k["plate"])
	var plate_d := _c(k["plate_d"])
	var gem := _c(k["gem"])
	var shine := _c(k["shine"])
	var w := 38
	var h := 15
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# The strap: across the middle, the ends sagging a little.
	for x in range(1, w - 1):
		var sag := 1 if x < 5 or x > w - 6 else 0
		for y in range(5 + sag, 10 + sag):
			var col := strap if y < 9 + sag else strap_d
			if k.has("trim") and (y == 5 + sag or y == 9 + sag) and x % 2 == 0:
				col = _c(k["trim"])  # Stitching.
			img.set_pixel(x, y, col)
	for x in [3, 34]:  # Snaps.
		img.set_pixel(x, 7, plate_d)
	match style_of(belt):
		"tag":  # One plate for each of them.
			_plate(img, 13, 7, 5.6, 5.6, plate, plate_d, gem, shine)
			_plate(img, 25, 7, 5.6, 5.6, plate, plate_d, gem, shine)
		"tv":  # A TV: a box with a lit screen, two little antennas.
			_side_plates(img, plate, plate_d, shine)
			_rect(img, 12, 2, 26, 13, plate_d)
			_rect(img, 13, 3, 25, 12, plate)
			_rect(img, 14, 4, 22, 11, gem.darkened(0.35))
			_rect(img, 15, 5, 21, 10, gem)
			img.set_pixel(16, 6, shine); img.set_pixel(17, 6, shine)
			for y in [6, 8, 10]:  # The dial and the speaker.
				img.set_pixel(24, y, plate_d)
			img.set_pixel(16, 1, plate_d); img.set_pixel(15, 0, plate_d)
			img.set_pixel(22, 1, plate_d); img.set_pixel(23, 0, plate_d)
		"house":  # A house: a pointed roof, a door and a window.
			_side_plates(img, plate, plate_d, shine)
			for y in range(0, 6):  # The roof.
				for x in range(19 - y - 2, 19 + y + 3):
					img.set_pixel(x, y + 1, plate_d if y == 5 or x <= 19 - y - 1 or x >= 19 + y + 2 else plate)
			_rect(img, 13, 6, 25, 13, plate_d)
			_rect(img, 14, 7, 24, 12, plate)
			_rect(img, 17, 9, 19, 12, plate_d)        # The door.
			_rect(img, 21, 8, 22, 9, gem)             # A window.
			img.set_pixel(18, 3, shine)
		"hardcore":  # Dented and cracked, taped back on.
			_plate(img, 19, 7, 8.5, 6.6, plate, plate_d, Color.TRANSPARENT, shine)
			for xy in [Vector2i(12, 1), Vector2i(11, 2), Vector2i(26, 12), Vector2i(27, 11), Vector2i(25, 13)]:
				img.set_pixel(xy.x, xy.y, Color.TRANSPARENT)  # Chunks bent off.
			for xy in [Vector2i(17, 3), Vector2i(18, 4), Vector2i(18, 5), Vector2i(19, 6), Vector2i(21, 8),
					Vector2i(22, 9), Vector2i(22, 10), Vector2i(23, 11)]:
				img.set_pixel(xy.x, xy.y, plate_d.darkened(0.3))  # The crack.
			var tape := Color8(190, 192, 186)
			for y in range(1, 14):  # Two strips of duct tape over it.
				for x in [14 + y / 4, 15 + y / 4]:
					if img.get_pixel(x, y).a8 > 0:
						img.set_pixel(x, y, tape if (x + y) % 3 else tape.darkened(0.15))
			img.set_pixel(20, 7, gem); img.set_pixel(21, 7, gem); img.set_pixel(20, 8, gem.darkened(0.3))  # Blood.
			img.set_pixel(24, 4, gem.darkened(0.2))
		_:  # The World title: a big plate, side plates and a crown.
			_plate(img, 19, 7, 9.0, 7.0, plate, plate_d, gem, shine)
			_side_plates(img, plate, plate_d, shine)
			for x in [15, 17, 19, 21, 23]:
				img.set_pixel(x, 0, plate)
			for x in range(15, 24):
				img.set_pixel(x, 1, plate_d)
	return _outline(img)


static func _side_plates(img: Image, plate: Color, plate_d: Color, shine: Color) -> void:
	_plate(img, 7, 7, 2.6, 3.0, plate, plate_d, Color.TRANSPARENT, shine)
	_plate(img, 31, 7, 2.6, 3.0, plate, plate_d, Color.TRANSPARENT, shine)


static func _rect(img: Image, x0: int, y0: int, x1: int, y1: int, col: Color) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			img.set_pixel(x, y, col)


## An oval plate (`rx` by `ry`) with a rim, a shine and a stone in the middle.
static func _plate(img: Image, cx: int, cy: int, rx: float, ry: float, plate: Color, plate_d: Color,
		gem: Color, shine: Color) -> void:
	for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
		for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var d := pow((x - cx) / rx, 2.0) + pow((y - cy) / ry, 2.0)
			if d <= 1.0:
				img.set_pixel(x, y, plate_d if d > 0.62 else plate)
	if ry > 3.5:
		img.set_pixel(cx - int(rx * 0.45), cy - int(ry * 0.45), shine)
		img.set_pixel(cx - int(rx * 0.45) + 1, cy - int(ry * 0.45), shine)
	if gem.a > 0.0:
		img.set_pixel(cx, cy, gem)
		img.set_pixel(cx + 1, cy, gem)
		img.set_pixel(cx, cy + 1, gem)
		img.set_pixel(cx + 1, cy + 1, gem.darkened(0.3))


static func _outline(img: Image) -> Image:
	var out := img.duplicate() as Image
	var line := Color8(20, 16, 24)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a8 > 0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < img.get_width() and n.y < img.get_height() and img.get_pixelv(n).a8 > 0:
					out.set_pixel(x, y, line)
					break
	return out


static func _c(v: Array) -> Color:
	return Color8(int(v[0]), int(v[1]), int(v[2]), int(v[3]) if v.size() > 3 else 255)
