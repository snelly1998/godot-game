class_name SpriteMaker
extends RefCounted
## Draws a wrestler's sprite sheet in the game, from a look (colors, hair,
## mask, outfit...). Create a Wrestler uses it, so a made-up wrestler gets a
## full sheet like the built-in ones.
##
## This is the same drawing code as tools/gen_sprites.py, line for line, and
## the poses come from the file it writes (art/poses.json). The built-in
## wrestlers' looks are in art/looks.json, so they can be edited too.
## Change the drawing in both places (tests/creator_test.gd checks that they
## still match).
##
## A look is a Dictionary:
##  trunks, boots  - [r, g, b, a] colors (0-255). Trunks are the pants too.
##  mask           - a luchador mask color, or null
##  look           - the rest, all optional: skin, skin_d (back limbs), hair
##                   ("top", "sides", "long", "pompadour", "none"), hair_color,
##                   torso (width, 9-15), beard, mustache, glasses, hat, hat_band,
##                   mask_trim, cuffs, jacket, tie, pants (true), eyebrow (true),
##                   tattoos (sleeves of ink), chest_tattoo,
##                   and props shown in some finishers: cans, snake, snake_mark,
##                   sock, guitar, worms, sledge. paint (face paint), eye_paint,
##                   mask_hair (true: long hair out the back of a mask).
##                   And belt: a Titles belt worn round the waist.

const POSES_FILE := "res://art/poses.json"
const LOOKS_FILE := "res://art/looks.json"

static var _poses: Array = []
static var _data: Dictionary = {}
static var _looks: Dictionary = {}


static func poses() -> Array:
	if _poses.is_empty():
		_data = (load(POSES_FILE) as JSON).data
		_poses = _data["poses"]
	return _poses


## A built-in sheet's look ("hank_a"...), or {} if there isn't one.
static func builtin_look(sheet_name: String) -> Dictionary:
	if _looks.is_empty():
		_looks = (load(LOOKS_FILE) as JSON).data
	return (_looks.get(sheet_name, {}) as Dictionary).duplicate(true)


static func pose_index(pose_name: String) -> int:
	var list := poses()
	for i in list.size():
		if list[i][0] == pose_name:
			return i
	return 0


## How big a sheet from sheet() is.
static func sheet_size() -> Vector2i:
	var cols := WrestlerView.SHEET_COLS
	return Vector2i(cols, ceili(poses().size() / float(cols))) * int(_data["size"])


## How wide a sheet from sheet() is.
static func sheet_width() -> int:
	return sheet_size().x


## The whole sheet: 48x48 frames in a grid SHEET_COLS across, in order
## (WrestlerView.use_sheet() reads it).
static func sheet(look: Dictionary) -> Image:
	var list := poses()
	var s: int = _data["size"]
	var cols := WrestlerView.SHEET_COLS
	var size := sheet_size()
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in list.size():
		out.blit_rect(frame(look, i), Rect2i(0, 0, s, s), Vector2i((i % cols) * s, (i / cols) * s))
	return out


static func sheet_texture(look: Dictionary) -> ImageTexture:
	return ImageTexture.create_from_image(sheet(look))


## Just one frame (0 = standing): quick, for the editor's preview.
static func frame(look: Dictionary, index: int) -> Image:
	poses()
	return _draw(_poses[index][1], look)


# ------------------------------------------------------------ the drawing

static func _c(v) -> Color:
	return Color8(int(v[0]), int(v[1]), int(v[2]), int(v[3]) if v.size() > 3 else 255)


## int(c * k) for each channel, like the Python.
static func _shade(v, k: float) -> Color:
	return Color8(int(int(v[0]) * k), int(int(v[1]) * k), int(int(v[2]) * k), 255)


static func _v(a) -> Vector2:
	return Vector2(a[0], a[1])


static func _disc(img: Image, cx: float, cy: float, r: float, col: Color) -> void:
	var s := img.get_width()
	for y in range(int(cy - r) - 1, int(cy + r) + 2):
		for x in range(int(cx - r) - 1, int(cx + r) + 2):
			if x >= 0 and x < s and y >= 0 and y < s and (x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r:
				img.set_pixel(x, y, col)


static func _seg(img: Image, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := int(maxf(absf(b.x - a.x), absf(b.y - a.y)) * 2) + 1
	for i in n + 1:
		var t := float(i) / n
		_disc(img, a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, w / 2.0, col)


static func _put(img: Image, x: float, y: float, col: Color) -> void:
	var ix := int(x)
	var iy := int(y)
	if ix >= 0 and ix < img.get_width() and iy >= 0 and iy < img.get_height():
		img.set_pixel(ix, iy, col)


static func _outline(img: Image) -> Image:
	var s := img.get_width()
	var out := img.duplicate() as Image
	var line := _c(_data["outline"])
	for y in s:
		for x in s:
			if img.get_pixel(x, y).a8 == 0:
				for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var nx: int = x + d.x
					var ny: int = y + d.y
					if nx >= 0 and nx < s and ny >= 0 and ny < s and img.get_pixel(nx, ny).a8 > 0:
						out.set_pixel(x, y, line)
						break
	return out


static func _third(a: Vector2, b: Vector2) -> Vector2:
	return Vector2((a.x * 2 + b.x) / 3, (a.y * 2 + b.y) / 3)


## Tattoo ink: a few marks down a limb or the chest.
static func _ink(img: Image, a: Vector2, b: Vector2, col: Color, ks: Array = [0.25, 0.55, 0.85]) -> void:
	for k in ks:
		var x := int(a.x + (b.x - a.x) * k)
		var y := int(a.y + (b.y - a.y) * k)
		for yy in [y, y + 1]:
			if x >= 0 and x < img.get_width() and yy >= 0 and yy < img.get_height() and img.get_pixel(x, yy).a8 > 0:
				img.set_pixel(x, yy, col)


## A band of wrist tape three quarters of the way down the forearm.
static func _cuff(img: Image, el: Vector2, ha: Vector2, col: Color) -> void:
	_disc(img, el.x + (ha.x - el.x) * 0.75, el.y + (ha.y - el.y) * 0.75, 2.2, col)


static func _mid(a: Vector2, b: Vector2) -> Vector2:
	return Vector2((a.x + b.x) / 2, (a.y + b.y) / 2)


static func _part(a: Vector2, b: Vector2, k: float) -> Vector2:
	return Vector2(a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k)


## A title belt round the waist, just above the hips: the strap all the way
## round, the plate on the front, with the stone in the middle.
static func _belt(img: Image, neck: Vector2, hip: Vector2, torso: float, k: Dictionary) -> void:
	var s := img.get_width()
	var length := maxf(Vector2(neck.x - hip.x, neck.y - hip.y).length(), 1.0)
	var up := Vector2((neck.x - hip.x) / length, (neck.y - hip.y) / length)
	var front := Vector2(-up.y, up.x)
	var half := torso / 2.0
	for y in s:
		for x in s:
			var a := (x - hip.x) * up.x + (y - hip.y) * up.y         # Up the body from the hips.
			var c := (x - hip.x) * front.x + (y - hip.y) * front.y   # Across it, toward the front.
			if a >= 1.5 and a <= 6.5 and c >= half - 4.5 and c <= half + 1.0:
				var rim := a < 2.5 or a > 5.5 or c < half - 3.5
				var stone := a >= 3.5 and a < 4.5 and c >= half - 2.5 and c < half - 1.0
				img.set_pixel(x, y, _c(k["gem"]) if stone else (_c(k["plate_d"]) if rim else _c(k["plate"])))
			elif a >= 2.5 and a <= 5.5 and absf(c) <= half + 0.6:
				var edge := k.has("trim") and (a < 3.3 or a > 4.7)  # Gold stitching, so a black strap shows on black trunks.
				img.set_pixel(x, y, _c(k["trim"]) if edge else _c(k["strap"]))


static func _draw(p: Dictionary, sheet_look: Dictionary) -> Image:
	var s: int = _data["size"]
	var look: Dictionary = sheet_look.get("look", {})
	if look == null:
		look = {}
	var trunks_v: Array = sheet_look["trunks"]
	var trunks := _c(trunks_v)
	var boots := _c(sheet_look["boots"])
	var mask = sheet_look.get("mask")
	var skin := _c(look.get("skin", _data["skin"]))
	var skin_d := _c(look.get("skin_d", _data["skin_d"]))
	var hair_col := _c(look.get("hair_color", _data["hair"]))
	var outline_col := _c(_data["outline"])
	var white := Color8(255, 255, 255)
	var torso: float = look.get("torso", 10)
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var tr_d := _shade(trunks_v, 0.7)
	var bsh := _v(p["bsh"]); var bel := _v(p["bel"]); var bha := _v(p["bha"])
	var fsh := _v(p["fsh"]); var fel := _v(p["fel"]); var fha := _v(p["fha"])
	var bhip := _v(p["bhip"]); var bkn := _v(p["bkn"]); var bft := _v(p["bft"])
	var fhip := _v(p["fhip"]); var fkn := _v(p["fkn"]); var fft := _v(p["fft"])
	var neck := _v(p["neck"]); var hip := _v(p["hip"]); var head := _v(p["head"])
	var jacket = look.get("jacket")
	# Back limbs (darker), torso, front limbs.
	_seg(img, bsh, bel, 4, skin_d); _seg(img, bel, bha, 4, skin_d)
	_seg(img, bhip, bkn, 5, skin_d); _seg(img, bkn, bft, 5, skin_d); _seg(img, _mid(bkn, bft), bft, 5, boots)
	if jacket:  # Sleeves.
		_seg(img, bsh, bel, 4, _shade(jacket, 0.78))
		_seg(img, bel, _third(bel, bha), 4, _shade(jacket, 0.78))
	if look.get("tattoos"):  # Sleeves of ink.
		_ink(img, bsh, bel, _c(look["tattoos"])); _ink(img, bel, bha, _c(look["tattoos"]), [0.3])
	if look.get("cuffs"):  # The back wrist's tape goes on now, so the torso and front arm cover it.
		_cuff(img, bel, bha, _shade(look["cuffs"], 0.78))
	if look.get("pants"):
		_seg(img, bhip, bkn, 5, _shade(trunks_v, 0.75))
		_seg(img, bkn, _mid(bkn, bft), 5, _shade(trunks_v, 0.75))
	_seg(img, neck, hip, torso, _c(jacket) if jacket else skin)
	if jacket:  # Shirt and tie down the front.
		for i in 8:
			var t := i / 10.0
			var tie_col := _c(look.get("tie", [240, 240, 240, 255])) if i > 1 else Color8(240, 240, 240)
			_put(img, int(neck.x + (hip.x - neck.x) * t + 2), int(neck.y + (hip.y - neck.y) * t), tie_col)
	# Trunks: lower part of the torso + the top of the legs.
	var length := Vector2(neck.x - hip.x, neck.y - hip.y).length()
	if length == 0.0:
		length = 1.0
	_seg(img, Vector2(hip.x + (neck.x - hip.x) * 3 / length, hip.y + (neck.y - hip.y) * 3 / length), hip, torso, trunks)
	_seg(img, bhip, _part(bhip, bkn, 0.3), 5, tr_d)
	if look.get("chest_tattoo"):  # A big piece down the middle of the chest.
		var ink := _c(look["chest_tattoo"])
		_ink(img, neck, hip, ink, [0.08, 0.18, 0.28])
		_ink(img, neck - Vector2(2, 0), hip - Vector2(2, 0), ink, [0.12])
		_ink(img, neck + Vector2(2, 0), hip + Vector2(2, 0), ink, [0.12])
	var leg := trunks if look.get("pants") else skin
	_seg(img, fhip, fkn, 5, leg); _seg(img, fkn, fft, 5, leg); _seg(img, _mid(fkn, fft), fft, 5, boots)
	_seg(img, fhip, _part(fhip, fkn, 0.3), 5, trunks)
	if look.get("belt") and Titles.LOOKS.has(look["belt"]):  # A champion: the title round the waist.
		_belt(img, neck, hip, torso, Titles.LOOKS[look["belt"]])
	_disc(img, head.x, head.y, 4.6, _c(mask) if mask else (_c(look["paint"]) if look.get("paint") else skin))  # paint: face paint
	var eye = p.get("eye", [2, -1])
	var pose_hair: String = p.get("hair", "top")
	var upright := pose_hair == "top"   # Standing poses: the face looks right, the top of the head is up.
	var px := func(x: int, y: int, col: Color, only_on_body := false) -> void:
		var ix := int(head.x + x)
		var iy := int(head.y + y)
		if ix >= 0 and ix < s and iy >= 0 and iy < s and (not only_on_body or img.get_pixel(ix, iy).a8 > 0):
			img.set_pixel(ix, iy, col)
	if mask:  # Luchador mask: eye holes, maybe with a trim around them.
		if eye:
			var ex: int = int(eye[0]); var ey: int = int(eye[1])
			if look.get("mask_trim") and upright:
				var trim := _c(look["mask_trim"])
				for dx in range(ex - 1, ex + 3):
					px.call(dx, ey - 1, trim, true); px.call(dx, ey + 1, trim, true)
				for dy in range(-4, 4):
					px.call(-1, dy, trim, true)  # Stripe over the top.
			px.call(ex, ey, white); px.call(ex + 1, ey, white)
		if look.get("mask_hair") and pose_hair == "top":  # Long hair out the back of the mask.
			for dx in [-5, -4]:
				for dy in range(0, 6):
					px.call(dx, dy, hair_col)
	else:  # No mask: hair, eyes and the rest of the face.
		var style: String = look.get("hair", "top")
		if style != "none":
			var cells: Array = []
			if pose_hair == "top":
				var top := []
				for dx in range(-4, 3):
					for dy in [-4, -3]:
						top.append(Vector2i(dx, dy))
				var back := []  # "sides": bald on top, long at the back.
				for dx in [-5, -4, -3]:
					for dy in range(-1, 5):
						back.append(Vector2i(dx, dy))
				var pomp := top.duplicate()
				for dx in range(-3, 4):
					pomp.append(Vector2i(dx, -5))
				pomp.append_array([Vector2i(3, -4), Vector2i(4, -4), Vector2i(-4, -1), Vector2i(-4, 0), Vector2i(-4, 1),
						Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)])
				if style == "top":
					cells = top
				elif style == "sides":
					cells = back
				elif style == "pompadour":
					cells = pomp
				else:
					cells = top + back + [Vector2i(-5, 5), Vector2i(-4, 6)]
			elif pose_hair == "right":
				var top := []
				for dx in [3, 4]:
					for dy in range(-3, 4):
						top.append(Vector2i(dx, dy))
				var back := []
				for dx in range(-1, 6):
					for dy in [3, 4, 5]:
						back.append(Vector2i(dx, dy))
				cells = top if style == "top" else (back if style == "sides" else top + back)
			for c in cells:
				px.call(c.x, c.y, hair_col, not (style in ["sides", "pompadour"]) or c.y > -5)
		if eye and upright and look.get("eye_paint"):  # Painted around the eye, the eye itself white.
			for dx in [-1, 0, 1, 2]:
				for dy in [-1, 0, 1]:
					px.call(int(eye[0]) + dx, int(eye[1]) + dy, _c(look["eye_paint"]), true)
		if eye:
			px.call(int(eye[0]), int(eye[1]), white if upright and look.get("eye_paint") else outline_col)
		if upright and eye:
			var ex: int = int(eye[0]); var ey: int = int(eye[1])
			if look.get("eyebrow"):  # One eyebrow raised high.
				px.call(ex, ey - 2, outline_col); px.call(ex + 1, ey - 3, outline_col)
			if look.get("mustache"):  # Horseshoe mustache.
				var m := _c(look["mustache"])
				for dx in range(1, 5):
					px.call(dx, 1, m)
				for dy in [2, 3, 4]:
					px.call(1, dy, m); px.call(4, dy, m)
			if look.get("beard"):
				var b := _c(look["beard"])
				for dx in range(0, 4):
					px.call(dx, 3, b); px.call(dx, 4, b)
			if look.get("glasses"):
				for dx in range(0, 5):
					px.call(dx, -1, _c(look["glasses"]))
				px.call(3, -1, white)
			if look.get("hat"):  # Cowboy hat: a wide brim and a crown.
				var hat := _c(look["hat"])
				for dx in range(-7, 7):
					px.call(dx, -4, hat)
				for dy in [-7, -6, -5]:
					for dx in range(-3, 4):
						px.call(dx, dy, hat)
				for dx in range(-3, 4):
					px.call(dx, -5, _c(look.get("hat_band", look["hat"])))
	_seg(img, fsh, fel, 4, skin); _seg(img, fel, fha, 4, skin)
	if jacket:
		_seg(img, fsh, fel, 4, _c(jacket))
		_seg(img, fel, _third(fel, fha), 4, _c(jacket))
	if look.get("tattoos") and not jacket:
		_ink(img, fsh, fel, _c(look["tattoos"])); _ink(img, fel, fha, _c(look["tattoos"]), [0.3])
	var prop = p.get("prop")
	if prop == "cans" and look.get("cans"):  # A can in each fist.
		for h in [fha, bha]:
			for dy in [-3, -2, -1, 0]:
				for dx in [-1, 0, 1]:
					_put(img, int(h.x + dx), int(h.y + dy), _c(look["cans"]) if dy > -3 else Color8(225, 228, 235))
	if prop in ["snake_held", "snake_drape"] and look.get("snake"):
		# A big snake: held up between the hands, or laid out over the mat in front.
		var snake := _c(look["snake"])
		var a := bha
		var b := fha
		var pts: Array[Vector2] = []
		if prop == "snake_held":
			pts = [Vector2(a.x - 2, a.y + 6), a, Vector2((a.x + b.x) / 2, minf(a.y, b.y) - 3), b, Vector2(b.x + 4, b.y - 3)]
		else:
			pts = [a, Vector2(b.x + 1, b.y + 3), Vector2(b.x + 5, b.y + 6), Vector2(b.x - 2, 46), Vector2(s - 2, 45)]
		for i in pts.size() - 1:
			_seg(img, pts[i], pts[i + 1], 3, snake)
		for i in pts.size() - 1:  # Diamond markings down its back.
			var m := _mid(pts[i], pts[i + 1])
			if m.x >= 0 and m.x < s and m.y >= 0 and m.y < s:
				_put(img, m.x, m.y, _c(look.get("snake_mark", [240, 210, 70, 255])))
		var tip: Vector2 = pts[-1]
		_disc(img, tip.x, tip.y, 2.0, snake)
		if tip.x + 1 >= 0 and tip.x + 1 < s and tip.y - 1 >= 0 and tip.y - 1 < s:
			_put(img, tip.x + 1, tip.y - 1, outline_col)
	if prop is String and (prop as String).begins_with("guitar") and look.get("guitar"):
		var body := _c(look["guitar"])
		var wood := Color8(70, 45, 30)
		if prop == "guitar":         # Body at the hip, neck up and forward.
			_seg(img, Vector2(30, 29), Vector2(42, 19), 2, wood)
			_disc(img, 27, 31, 4.2, body); _disc(img, 27, 31, 1.2, outline_col)
		elif prop == "guitar_back":  # Raised behind the head.
			_seg(img, Vector2(17, 13), Vector2(25, 21), 2, wood)
			_disc(img, 11, 8, 4.5, body); _disc(img, 11, 8, 1.2, outline_col)
		else:                        # Smashed: a broken neck and flying splinters.
			_seg(img, fha, Vector2(42, 20), 2, wood)
			for xy in [Vector2i(43, 15), Vector2i(45, 18), Vector2i(41, 13), Vector2i(46, 22), Vector2i(44, 25), Vector2i(40, 17), Vector2i(47, 16)]:
				img.set_pixel(xy.x, xy.y, body)
	if prop == "water":  # A spray of water up into the lights.
		for xy in [Vector2i(25, 5), Vector2i(27, 3), Vector2i(29, 2), Vector2i(31, 2), Vector2i(33, 3), Vector2i(26, 2),
				Vector2i(28, 0), Vector2i(30, 0), Vector2i(32, 1), Vector2i(35, 4)]:
			img.set_pixel(xy.x, xy.y, Color8(180, 220, 255))
	if prop == "sledge" and look.get("sledge"):  # A sledgehammer, carrying on from the forearm.
		var d := (fha - fel).length()
		if d == 0.0:
			d = 1.0
		var tip := Vector2(fha.x + (fha.x - fel.x) / d * 10, fha.y + (fha.y - fel.y) / d * 10)
		_seg(img, fha, tip, 2, Color8(110, 75, 45))
		_disc(img, tip.x, tip.y, 2.6, _c(look["sledge"]))
	if prop == "worms" and look.get("worms"):  # Worms wriggling out of each fist.
		var worm := _c(look["worms"])
		var bits := [Vector2i(-1, 1), Vector2i(0, 2), Vector2i(1, 1), Vector2i(0, 3), Vector2i(-1, 4), Vector2i(1, 4), Vector2i(2, 3)]
		for k in 2:
			var h: Vector2 = fha if k == 0 else bha
			for i in range(k, bits.size(), 1 + k):
				_put(img, int(h.x + bits[i].x), int(h.y + bits[i].y), worm)
	if prop == "sock" and look.get("sock"):  # A grubby sock puppet on the hand.
		_disc(img, fha.x + 1, fha.y, 2.8, _c(look["sock"]))
		_put(img, int(fha.x + 2), int(fha.y - 1), outline_col)
	if look.get("cuffs"):  # Fringed arm bands / wrist tape.
		_cuff(img, fel, fha, _c(look["cuffs"]))
	return _outline(img)
