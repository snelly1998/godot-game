class_name TableView
extends Node3D
## A folding wrestling table (the Item), as a real 3D model in the arena: a
## wood top with a black edge, and steel legs that fold flat under it. It
## stands open, folds up to be carried, leans up in a corner, and snaps in
## two when someone goes through it, leaving the wreckage (and the splinters,
## see Splinters) on the floor for the rest of the match.
##
## Everything is made up front, so the instant replay can record each piece
## (see Replay._watch()).

const W := 1.5            ## Long side, meters (Item.SIZES: 150 px).
const D := 0.62           ## Front to back.
const H := 0.58           ## Height of the top (58 px).
const TOP := 0.05         ## Thickness of the top.
const LEG_IN := 0.16      ## Legs this far in from each end.
const WOOD := Color(0.74, 0.53, 0.31)
const EDGE := Color(0.08, 0.08, 0.09)
const STEEL := Color(0.62, 0.63, 0.68)
const KEEP := 4           ## Wrecks left lying about. Older ones get cleared away.

static var _wood_tex: Texture2D
static var _wrecks: Array[TableView] = []

var item: Item
var fx: ImpactFx
var _body: Node3D         ## Moves and turns the whole table (carried, propped...).
var _halves: Array[Node3D] = []   ## Left and right halves, hinged at the middle of the top.
var _legs: Array[Node3D] = []     ## The two leg frames, hinged under the top.
var _broken_for: float = -1.0     ## Seconds since it snapped (-1: still whole).
var _ground_y: float = 0.0        ## The floor under the wreckage (3D).
var _floor_2d: float = 0.0        ## The floor under it (2D y), kept up to date until it breaks.
var _left_alone: bool = false
var _snapped_from: Array = []     ## [body basis, body position, y] when it broke.


func _init() -> void:
	if _wood_tex == null:
		_wood_tex = _draw_wood()
	_body = Node3D.new()
	add_child(_body)
	for side in [-1, 1]:
		var half := Node3D.new()
		half.position = Vector3(0, H, 0)
		_body.add_child(half)
		_halves.append(half)
		var top := _box(Vector3(W / 2.0, TOP, D), Vector3(side * W / 4.0, -TOP / 2.0, 0), WOOD, half)
		(top.mesh.material as StandardMaterial3D).albedo_texture = _wood_tex
		# The black plastic edge all the way round.
		for z in [-1, 1]:
			_box(Vector3(W / 2.0, TOP + 0.02, 0.03), Vector3(side * W / 4.0, -TOP / 2.0, z * D / 2.0), EDGE, half)
		_box(Vector3(0.03, TOP + 0.02, D + 0.03), Vector3(side * (W / 2.0 - 0.015), -TOP / 2.0, 0), EDGE, half)
		# A U of steel tube: two legs and a bar across the bottom, hinged at the top.
		var legs := Node3D.new()
		legs.position = Vector3(side * (W / 2.0 - LEG_IN), -TOP, 0)
		half.add_child(legs)
		_legs.append(legs)
		var leg_h := H - TOP
		for z in [-1, 1]:
			_box(Vector3(0.035, leg_h, 0.035), Vector3(0, -leg_h / 2.0, z * (D / 2.0 - 0.07)), STEEL, legs)
		_box(Vector3(0.03, 0.03, D - 0.14), Vector3(0, -leg_h + 0.02, 0), STEEL, legs)
		_box(Vector3(0.025, 0.025, D - 0.14), Vector3(0, -leg_h * 0.45, 0), STEEL.darkened(0.2), legs)


func _process(delta: float) -> void:
	if not is_instance_valid(item) or item.mode == Item.Mode.BROKEN:
		_wreck(delta)
		return
	position = Arena.to_3d(item.smooth_position(), item.smooth_depth())
	# The floor under it, for the wreckage: where it stands, or the holder's feet.
	var holder_ok := item.mode == Item.Mode.CARRIED and is_instance_valid(item.holder)
	_floor_2d = item.holder.global_position.y if holder_ok else item.global_position.y
	var folded := item.folded or item.propped != null
	for i in 2:
		_halves[i].rotation = Vector3.ZERO
		_halves[i].position = Vector3(0, H, 0)
		# Folded: the legs swing in flat under the top.
		_legs[i].rotation.z = (1 if i == 0 else -1) * (PI / 2.0 - 0.05) if folded else 0.0
	var basis := Basis.IDENTITY
	var pivot := Vector3.ZERO  # The point of the table that sits at `position`.
	match item.mode:
		Item.Mode.CARRIED:
			# Held up flat to the camera, like a sheet: the long side follows the
			# holder's arms (Wrestler.chair_hold()), gripped near one end.
			var facing: int = item.holder.facing if is_instance_valid(item.holder) else 1
			basis = Basis(Vector3.BACK, PI / 2.0 - (item.hold_angle + 0.25) * facing) * Basis(Vector3.RIGHT, PI / 2.0)
			pivot = Vector3(-W * 0.22, H - 0.03, 0)
			position.z += 0.1  # In front of whoever's holding it.
		_:
			if item.propped:
				basis = _propped_basis()
				pivot = Vector3(-W / 2.0, H, 0)
			elif item.folded:
				# Lying flat on the floor, folded up (or flying, thrown).
				basis = Basis(Vector3.BACK, -item.spin)
				pivot = Vector3(0, H - TOP - 0.04, 0)
	_body.basis = basis
	_body.position = -(basis * pivot)


## Stood up on its end in a corner, its top facing the middle of the ring and
## leaning back a little onto the turnbuckle.
func _propped_basis() -> Basis:
	var to_buckle := Arena.to_3d(item.propped.global_position, item.propped.depth) - position
	to_buckle.y = 0.0
	var d := to_buckle.normalized() if to_buckle.length() > 0.01 else Vector3.RIGHT
	var yaw := atan2(-d.z, d.x)
	var lean := Vector3.UP.cross(d).normalized()
	return Basis(lean, 0.12) * Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, PI / 2.0)


## Snapped: both halves fold in to a V with the middle on the floor, the legs
## buckle, and the splinters fly. Then it lies there.
func _wreck(delta: float) -> void:
	if _broken_for < 0.0:
		if not is_instance_valid(item):
			# Cleared away without breaking (the match ended, or a test): just go.
			if not _left_alone:
				_left_alone = true
				visible = false
				set_process(false)
			return
		_snap()
	_broken_for += delta
	var k := clampf(_broken_for / 0.14, 0.0, 1.0)
	k = 1.0 - (1.0 - k) * (1.0 - k)  # Fast, then settling.
	# Out of whatever pose it was in when it broke (carried, propped): down on the floor.
	_body.basis = _snapped_from[0].slerp(Basis(Vector3.UP, (_snapped_from[0] as Basis).get_euler().y), k)
	_body.position = (_snapped_from[1] as Vector3).lerp(Vector3.ZERO, k)
	position.y = lerpf(_snapped_from[2], _ground_y, k)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_halves[i].position = Vector3(side * 0.04, lerpf(H, 0.06, k), 0)
		# Outer ends up on their buckled legs, the middle on the floor.
		_halves[i].rotation.z = side * 0.42 * k
		_legs[i].rotation.z = -side * 0.9 * k
		_legs[i].rotation.x = side * 0.3 * k
	if k >= 1.0:
		set_process(false)


func _snap() -> void:
	_broken_for = 0.0
	_snapped_from = [_body.basis.orthonormalized(), _body.position, position.y]
	_ground_y = Arena.to_3d(Vector2(0, _floor_2d), 0).y
	var center := _body.global_transform * Vector3(0, H, 0)
	if fx:
		fx.table_break(center, 1.0)
	Splinters.burst(get_parent(), center, Vector3(W, TOP, D), [WOOD, WOOD.darkened(0.3), EDGE, STEEL], _ground_y, 1.0, 12)
	_wrecks = _wrecks.filter(func(w): return is_instance_valid(w))
	_wrecks.append(self)
	if _wrecks.size() > KEEP:
		var old: TableView = _wrecks.pop_front()
		old.visible = false


static func _box(size: Vector3, pos: Vector3, color: Color, parent: Node) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.75
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mesh.material = mat
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = pos
	parent.add_child(node)
	return node


## Chunky pixel wood grain for the top (white-ish, tinted by WOOD).
static func _draw_wood() -> Texture2D:
	var img := Image.create(24, 10, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in img.get_height():
		var band := 0.92 + 0.08 * sin(y * 1.7)
		for x in img.get_width():
			var v := band - (0.12 if (x + y * 5) % 11 == 0 else 0.0) - rng.randf() * 0.05
			img.set_pixel(x, y, Color(v, v, v))
	return ImageTexture.create_from_image(img)
