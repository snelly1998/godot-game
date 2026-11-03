class_name LadderView
extends Node3D
## The ladder (the Item), as a real 3D model: two steel legs of rails and
## rungs, hinged at the top. Open, it's an A-frame you can climb; folded, it's
## one flat ladder that lies on the floor, gets carried about, or leans up in
## a corner or against the ropes. Knocked over, it pivots on its far foot.
##
## Everything is made up front, so the instant replay can record each piece
## (see Replay._watch()).

const L := 2.4                ## Height of the open ladder, meters (Item.SIZES: 240 px).
const FOOT := 0.65            ## Each foot this far out from the middle (Item.LADDER_FOOT).
const WIDE := 0.5             ## Rail to rail.
const RUNGS := 7
const STEEL := Color(0.7, 0.71, 0.76)
const RUNG := Color(0.45, 0.46, 0.5)
const CORNER_LEAN := 0.32     ## Leaning in a corner, this far off upright (radians)...
const ROPE_LEAN := 0.42       ## ...and against the ropes.

var item: Item
var _body: Node3D
var _legs: Array[Node3D] = []  ## -x and +x legs, hinged at the top.
var _gone_for: float = -1.0


func _init() -> void:
	_body = Node3D.new()
	add_child(_body)
	var leg_len := Vector2(FOOT, L).length()
	for side in [-1, 1]:
		var leg := Node3D.new()
		leg.position = Vector3(0, L, 0)
		_body.add_child(leg)
		_legs.append(leg)
		var lean: float = 0.02 * side  # Folded, the legs sit just apart.
		for z in [-1, 1]:
			TableView._box(Vector3(0.06, leg_len, 0.05), Vector3(lean, -leg_len / 2.0, z * WIDE / 2.0), STEEL, leg)
		for i in RUNGS:
			var y := -leg_len * (i + 1) / (RUNGS + 1.0)
			TableView._box(Vector3(0.05, 0.045, WIDE), Vector3(lean, y, 0), RUNG, leg)
	# The hinge cap on top.
	TableView._box(Vector3(0.14, 0.08, WIDE + 0.08), Vector3(0, L, 0), Color(0.15, 0.15, 0.17), _body)


func _process(delta: float) -> void:
	if not is_instance_valid(item):
		# Knocked over and cleared away: gone (kept in the tree a while for the replay).
		if _gone_for < 0.0:
			_gone_for = 0.0
			visible = false
		_gone_for += delta
		if _gone_for > 15.0:
			queue_free()
		return
	position = Arena.to_3d(item.smooth_position(), item.smooth_depth())
	var open := not item.folded and item.propped == null and item.rope_lean == Vector2.ZERO
	var spread := atan2(FOOT, L) if open else 0.0
	_legs[0].rotation.z = -spread  # The -x leg swings out to the left...
	_legs[1].rotation.z = spread   # ...and the +x one to the right.
	var basis := Basis.IDENTITY
	var pivot := Vector3.ZERO  # The point of the ladder that sits at `position`.
	match item.mode:
		Item.Mode.CARRIED:
			# Held flat to the camera under the arm, tipped well over toward
			# where they're facing, gripped in the middle.
			var facing: int = item.holder.facing if is_instance_valid(item.holder) else 1
			basis = Basis(Vector3.BACK, -(item.hold_angle + 0.85) * facing) * Basis(Vector3.UP, PI / 2.0)
			pivot = Vector3(0, L * 0.5, 0)
			position.z += 0.1
		Item.Mode.TOPPLING, Item.Mode.BROKEN:
			# Pivoting on the far foot (Item._topple() moved us there).
			basis = Basis(Vector3.BACK, -item.spin)
			pivot = Vector3(item.topple_dir * FOOT * 0.77, 0, 0)
			if item.mode == Item.Mode.BROKEN and item._broken_time > 0.8:
				visible = false
		_:
			if item.propped:
				basis = _lean_basis(Arena.to_3d(item.propped.global_position, item.propped.depth) - position, CORNER_LEAN)
			elif item.rope_lean != Vector2.ZERO:
				basis = _lean_basis(Vector3(item.rope_lean.x, 0, item.rope_lean.y), ROPE_LEAN)
			elif item.folded:
				# Lying flat on the floor (or flying, thrown).
				basis = Basis(Vector3.BACK, PI / 2.0 - item.spin)
				pivot = Vector3(0, L / 2.0, 0)
				position.y += 0.04
			else:
				basis = Basis(Vector3.BACK, sin(item.shake * 60.0) * item.shake * 0.25)  # A hit makes it wobble.
	_body.basis = basis
	_body.position = -(basis * pivot)


## Folded and leaning toward `toward` (flat, in 3D): the rungs run across it,
## the top resting on the ropes (or the turnbuckle).
func _lean_basis(toward: Vector3, angle: float) -> Basis:
	toward.y = 0.0
	var d := toward.normalized() if toward.length() > 0.01 else Vector3.RIGHT
	var axis := Vector3.UP.cross(d).normalized()  # Turning up about this tips it toward d.
	var yaw := atan2(axis.x, axis.z)  # Rungs (+z) along the axis, across the way it leans.
	return Basis(axis, angle) * Basis(Vector3.UP, yaw)
