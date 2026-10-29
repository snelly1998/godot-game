class_name LadderRun
extends RefCounted
## Fetching a ladder for a top-rope finisher hit out on the floor (see
## Wrestler._start_finisher): the ref goes (or, with no ref, whoever's doing
## the finisher), pulls one out from under the ring, carries it over on his
## shoulder and stands it up where the dive comes from. With no ring
## (backstage) it comes from the nearest wall.
##
## Whoever's carrying it calls step() every frame and goes where it says,
## in the pose it says.

const SPEED := 380.0          ## Running over, and carrying it back.
const PULL_TIME := 0.55       ## Down on one knee, sliding it out from under the apron.
const SET_TIME := 0.4         ## Standing it up.
const HOP_SPEED := 900.0      ## Up onto (or down off) the ring.
const CARRY_HEIGHT := 80.0    ## On the shoulder.
const TUCK := 110.0           ## How far under the ring it was.

enum Phase { FETCH, PULL, CARRY, SET, DONE }

var item: Item
var spot: Vector3             ## Where it stands: x, feet y, depth.
var pickup: Vector3           ## Where we pull it out.
var phase := Phase.FETCH
var pose := "run"
var facing := 1
var _t := 0.0
var _ring: StageBlock
var _floor_y: float
var _out := Vector2.ZERO      ## From under the ring out to the pickup spot (x, depth).


## `ring` is null when there isn't one; `walls` is the floor's edges (x, depth).
func _init(ladder: Item, at: Vector3, ring: StageBlock, floor_y: float, walls: Rect2) -> void:
	item = ladder
	spot = at
	_floor_y = floor_y
	_ring = ring if ring and ring.width > 0.0 else null
	var w := walls.abs()
	if _ring:
		# The nearest side of the ring to where it's going.
		var half := Vector2(_ring.width / 2.0, _ring.depth / 2.0)
		var rel := Vector2(at.x - _ring.global_position.x, at.z - _ring.depth_center)
		if absf(rel.x) - half.x > absf(rel.y) - half.y:
			_out = Vector2(signf(rel.x), 0.0)
			pickup = Vector3(_ring.global_position.x + _out.x * (half.x + 40.0), floor_y,
					_ring.depth_center + clampf(rel.y, -half.y + 90.0, half.y - 90.0))
		else:
			_out = Vector2(0.0, signf(rel.y) if rel.y != 0.0 else 1.0)
			pickup = Vector3(_ring.global_position.x + clampf(rel.x, -half.x + 120.0, half.x - 120.0), floor_y,
					_ring.depth_center + _out.y * (half.y + 40.0))
	else:
		# Off the nearest wall.
		var gaps := [at.x - w.position.x, w.end.x - at.x, at.z - w.position.y, w.end.y - at.z]
		var i: int = gaps.find(gaps.min())
		_out = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)][i]
		pickup = Vector3(at.x, floor_y, at.z)
		if i < 2:
			pickup.x = w.position.x + 30.0 if i == 0 else w.end.x - 30.0
		else:
			pickup.z = w.position.y + 30.0 if i == 2 else w.end.y - 30.0
	item.mode = Item.Mode.HAULED
	item.folded = true
	_tuck(1.0)


func done() -> bool:
	return phase == Phase.DONE


## Stand it up right away (if whoever was fetching it never got there).
func finish() -> void:
	if phase == Phase.DONE or not is_instance_valid(item):
		return
	item.global_position = Vector2(spot.x, spot.y)
	item.depth = spot.z
	item.spin = 0.0
	item.folded = false  # Opened up into an A-frame.
	item.mode = Item.Mode.RESTING
	phase = Phase.DONE


## Move whoever's fetching it (at `at`: x, feet y, depth) along. Returns where they are now.
func step(at: Vector3, delta: float) -> Vector3:
	if not is_instance_valid(item):
		phase = Phase.DONE
	var p := at
	match phase:
		Phase.FETCH:
			pose = "run"
			p = _walk(p, pickup, delta)
			if _flat(p).distance_to(_flat(pickup)) < 3.0:
				phase = Phase.PULL
				_t = 0.0
		Phase.PULL:
			_t += delta
			pose = "kneel_both"
			_face(-_out.x)
			_tuck(1.0 - clampf(_t / PULL_TIME, 0.0, 1.0))
			if _t >= PULL_TIME:
				phase = Phase.CARRY
		Phase.CARRY:
			pose = "run"
			p = _walk(p, spot, delta)
			_carry(p)
			if _flat(p).distance_to(_flat(spot)) < 3.0:
				phase = Phase.SET
				_t = 0.0
		Phase.SET:
			_t += delta
			pose = "press_up"
			# Swing it up on end (folded, it stands from its middle).
			var u := clampf(_t / SET_TIME, 0.0, 1.0)
			item.global_position = Vector2(spot.x, lerpf(p.y - CARRY_HEIGHT, spot.y - item.size().y / 2.0, u))
			item.depth = spot.z
			item.spin = PI / 2.0 * u
			if _t >= SET_TIME:
				finish()
		Phase.DONE:
			pose = "idle"
	p.y = move_toward(p.y, ground_y(_ring, _floor_y, p.x, p.z), HOP_SPEED * delta)
	return p


## The ring's mat under (x, z), or else the floor.
static func ground_y(ring: StageBlock, floor_y: float, x: float, z: float) -> float:
	if ring and ring.width > 0.0 and ring.covers(x, z):
		return ring.global_position.y
	return floor_y


func _walk(p: Vector3, to: Vector3, delta: float) -> Vector3:
	var gap := _flat(to) - _flat(p)
	var d := gap.limit_length(SPEED * delta)
	_face(d.x)
	return Vector3(p.x + d.x, p.y, p.z + d.y)


func _face(dx: float) -> void:
	if absf(dx) > 0.1:
		facing = 1 if dx > 0.0 else -1


## Lying flat and folded (LadderView: `position` is its middle), `amount`
## of the way under the ring (or by the wall).
func _tuck(amount: float) -> void:
	var under := -_out * TUCK * amount
	item.global_position = Vector2(pickup.x + under.x, _floor_y)
	item.depth = pickup.z + under.y
	item.spin = 0.0


## On the shoulder, sticking out either side.
func _carry(p: Vector3) -> void:
	item.global_position = Vector2(p.x, p.y - CARRY_HEIGHT)
	item.depth = p.z
	item.spin = 0.0


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)
