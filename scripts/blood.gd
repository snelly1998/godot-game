class_name Blood
extends Node
## Blood: a wrestler gets busted open, bleeds more as the match goes on,
## and leaves drops on the mat. It's all looks: nothing here touches the
## gameplay.
##
## Settings > Gameplay > Blood (GameSettings.blood):
##  "on"       - weapons, tables, barbed wire, staples and hard crashes into
##               the barricade can cut someone, and so can a finisher or a
##               really big hit (more often in the hardcore matches, BRUTAL).
##  "hardcore" - only the weapons, tables, wire, staples and crashes.
##  "off"      - none.
## Once someone's cut (Wrestler.blood above 0), every hit opens it up more,
## up to 1 (a crimson mask). WrestlerView draws it on the face with
## overlay(): the same blood pixels for everyone, since every sheet has the
## same poses (art/poses.json), so it lines up whoever it is.
##
## main.gd adds one to a match and calls setup().

const BRUTAL := ["cage", "backstage", "shed", "tlc", "nhb", "staple", "barbed", "chamber", "fca", "hardcore", "street"]
## [chance of a cut, how much it bleeds] for each way to get one.
const CUTS := {"weapon": [0.45, 0.35], "staple": [0.7, 0.3], "barbed": [0.6, 0.35], "table": [0.35, 0.3],
		"crash": [0.25, 0.25], "finisher": [0.2, 0.3], "big_hit": [0.04, 0.2]}
const BIG_HIT := 12.0          ## Damage for a strike to count as a big one ("on" only).
const MORE_PER_DAMAGE := 0.012 ## How much more a cut bleeds per point of damage after that.
const HARD_MATCH := 2.0        ## The BRUTAL matches: finishers and big hits cut this much more often.
const MAX_STAINS := 60         ## Drops on the mat (the oldest go first).
const STAIN_COLOR := Color(0.42, 0.02, 0.03, 0.9)
const DRIP_COLOR := Color(0.7, 0.03, 0.05)

var main: Node
var mode: String = "on"
var hard_match := false
var _tracked := {}             ## Wrestler -> true once its signals are connected.
var _drip := {}                ## Wrestler -> seconds to the next drip.
var _stains: Array[MeshInstance3D] = []
var _stain_mesh: QuadMesh

static var _overlays: Array[ImageTexture] = []


func setup(match_main: Node, blood_mode: String) -> void:
	main = match_main
	mode = blood_mode
	hard_match = main.match_type in BRUTAL
	_stain_mesh = QuadMesh.new()
	_stain_mesh.size = Vector2(0.09, 0.07)
	_stain_mesh.orientation = PlaneMesh.FACE_Y
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = STAIN_COLOR
	_stain_mesh.material = m
	for w in main.wrestlers:
		_track(w)


func _process(delta: float) -> void:
	if mode == "off":
		return
	for w in main.wrestlers:  # Over the Top entrants come in during the match.
		if not _tracked.has(w):
			_track(w)
	for w: Wrestler in _drip.keys():
		if not is_instance_valid(w) or w.blood <= 0.0 or not w.is_in_play():
			continue
		_drip[w] = float(_drip[w]) - delta
		if _drip[w] <= 0.0:
			_drip[w] = randf_range(1.6, 3.2) / (0.5 + w.blood)
			_drop(w)


func _track(w: Wrestler) -> void:
	_tracked[w] = true
	if mode == "off":
		return
	w.weapon_hit.connect(func(target: Wrestler): _try_cut(target, "weapon"))
	w.stapled.connect(func(): _try_cut(w, "staple"))
	w.barbed_wire.connect(func(): _try_cut(w, "barbed"))
	w.table_broken.connect(func(): _try_cut(w, "table"))
	w.prop_broken.connect(func(_block): _try_cut(w, "table"))
	w.wall_crash.connect(func(hard: bool):
		if hard:
			_try_cut(w, "crash"))
	w.finisher_impact.connect(func(_move_name: String):
		var victim := w.finisher_target()
		if victim and mode == "on":
			_try_cut(victim, "finisher"))
	w.struck.connect(_on_struck.bind(w))


## A cut opens (or, if they're already bleeding, opens up more).
func _try_cut(w: Wrestler, how: String) -> void:
	if w == null or not is_instance_valid(w) or w.character == "":
		return  # (Not the training bag.)
	var odds: Array = CUTS[how]
	var chance: float = odds[0]
	if hard_match and how in ["finisher", "big_hit"]:
		chance *= HARD_MATCH
	if w.blood > 0.0:
		chance = 1.0
	if randf() < chance:
		bleed(w, float(odds[1]))


## Make `w` bleed `amount` more (0 to 1 in all).
func bleed(w: Wrestler, amount: float) -> void:
	var first := w.blood <= 0.0
	w.blood = clampf(w.blood + amount, 0.0, 1.0)
	if first:
		_drip[w] = 0.4
		_spray(w, 10)


func _on_struck(_contact: Vector2, power: float, dir: int, blocked: bool, w: Wrestler) -> void:
	if blocked:
		return
	if w.blood <= 0.0:
		if mode == "on" and power >= BIG_HIT:
			_try_cut(w, "big_hit")
		return
	w.blood = clampf(w.blood + power * MORE_PER_DAMAGE, 0.0, 1.0)
	_spray(w, clampi(int(power * w.blood), 3, 12), dir)
	_stain(w)


## A spray of red off their head.
func _spray(w: Wrestler, count: int, dir: int = 0) -> void:
	var arena: Node = main.arena
	if arena == null or arena.fx == null:
		return
	arena.fx._sparks(_head(w), count, dir, DRIP_COLOR, 2.2)


## A drop or two falls off them onto the mat.
func _drop(w: Wrestler) -> void:
	var arena: Node = main.arena
	if arena and arena.fx:
		arena.fx._sparks(_head(w), 2, 0, DRIP_COLOR, 0.6)
	_stain(w)


func _head(w: Wrestler) -> Vector3:
	var lying := w.state in [Wrestler.State.KNOCKDOWN, Wrestler.State.PINNED, Wrestler.State.SUBMITTED, Wrestler.State.GROUND_HELD]
	return Arena.to_3d(w.global_position, w.depth) + Vector3(w.facing * 0.1, 0.25 if lying else 1.0 * w.sprite_scale, 0.05)


## A drop of blood on the mat (or the floor) under them.
func _stain(w: Wrestler) -> void:
	if not w.is_on_floor() or main.arena == null:
		return
	var s: MeshInstance3D
	if _stains.size() >= MAX_STAINS:
		s = _stains.pop_front()
	else:
		s = MeshInstance3D.new()
		s.mesh = _stain_mesh
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		main.arena.add_child(s)
	var feet := Arena.to_3d(w.global_position, w.depth)
	s.position = feet + Vector3(randf_range(-0.35, 0.35), 0.006 + randf() * 0.002, randf_range(-0.15, 0.15))
	s.rotation.y = randf() * TAU
	s.scale = Vector3.ONE * randf_range(0.6, 1.6)
	_stains.append(s)


# ------------------------------------------------------------ on the face

## The blood drawn over a sheet: 1 is a cut (a few streaks down the face),
## 2 a crimson mask (the face covered, running down the chest). A sheet the
## same size as every wrestler's, see SpriteMaker.sheet().
static func overlay(level: int) -> ImageTexture:
	if _overlays.is_empty():
		for l in [1, 2]:
			_overlays.append(ImageTexture.create_from_image(_draw_sheet(l)))
	return _overlays[clampi(level, 1, 2) - 1]


static func level_of(amount: float) -> int:
	return 0 if amount <= 0.0 else (1 if amount < 0.5 else 2)


static func _draw_sheet(level: int) -> Image:
	var list := SpriteMaker.poses()
	var s := 48
	var cols := WrestlerView.SHEET_COLS
	var size := SpriteMaker.sheet_size()
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	var red := Color8(170, 12, 18)
	var dark := Color8(110, 6, 12)
	for i in list.size():
		var p: Dictionary = list[i][1]
		var ox := (i % cols) * s
		var oy := (i / cols) * s
		var head := Vector2(p["head"][0], p["head"][1])
		var eye = p.get("eye", [2, -1])
		var upright: bool = p.get("hair", "top") == "top"
		var px := func(x: int, y: int, col: Color) -> void:
			var ix: int = int(head.x) + x
			var iy: int = int(head.y) + y
			if ix >= 0 and iy >= 0 and ix < s and iy < s:
				if eye and x == int(eye[0]) and y == int(eye[1]):
					return  # (Not over the eye.)
				out.set_pixel(ox + ix, oy + iy, col)
		if level == 1:
			# The cut up on the forehead, and a couple of streaks running down.
			for xy in [[0, -3], [1, -3], [2, -3], [1, -2]]:
				px.call(xy[0], xy[1], red)
			if upright:
				for y in range(-2, 3):
					px.call(2, y, red if y < 1 else dark)
				for y in range(-1, 4):
					px.call(3, y, dark if y % 2 else red)
			else:
				for xy in [[2, -2], [2, -1], [3, -1]]:
					px.call(xy[0], xy[1], red)
		else:
			# The crimson mask: the face covered, darker round the edges.
			for y in range(-4, 5):
				for x in range(-3, 5):
					var d := Vector2(x, y).length()
					if d <= 4.2 and (x >= -1 or y > 0):
						px.call(x, y, dark if d > 3.2 or (x + y) % 3 == 0 else red)
			if upright:
				# And down the chest.
				var neck := Vector2(p["neck"][0], p["neck"][1])
				var hip := Vector2(p["hip"][0], p["hip"][1])
				for k in 6:
					var at := neck.lerp(hip, k / 10.0)
					for dx in [1, 3]:
						var ix: int = int(at.x) + dx
						var iy: int = int(at.y) + (dx - 1)
						if ix >= 0 and iy >= 0 and ix < s and iy < s and (k < 5 or dx == 1):
							out.set_pixel(ox + ix, oy + iy, red if k % 2 == 0 else dark)
	return out
