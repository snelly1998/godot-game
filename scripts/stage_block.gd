@tool
class_name StageBlock
extends StaticBody2D
## A solid block of the stage: the ring, or the ringside floor. It builds
## its own collision from `width` and `thickness`, so you can resize it in
## the Inspector and see it update. The top edge sits at this node's y.
##
## The 2D collision only knows left/right and up/down. `depth` is how far the
## block reaches toward (and away from) the camera, centered on the fighting
## line: wrestlers walk around in depth too, and only stand on the ring while
## they're within its depth (see Wrestler._update_ring_collision()).
##
## "@tool" makes the _draw() below run inside the editor too.

@export var width: float = 760.0:
	set(value):
		width = value
		queue_redraw()
@export var thickness: float = 150.0:
	set(value):
		thickness = value
		queue_redraw()
## Turn on for the ring: draws the posts and ropes, and wrestlers bounce off them.
@export var has_ropes: bool = false:
	set(value):
		has_ropes = value
		queue_redraw()
## Front to back, in pixels (the same scale as `width`). The ring is about square.
@export var depth: float = 600.0
## Barbed Wire match: the ropes are wrapped in wire (they cut instead of bouncing you back).
@export var barbed: bool = false
## Where the block's middle is in depth (+ toward the camera). The ring and the
## floor sit on the fighting line (0); props like the announce tables don't.
@export var depth_center: float = 0.0
## Slam someone onto it (or land on it hard) and it breaks: an announce table,
## a wooden crate. Once broken it's gone (nothing stands on it).
@export var breakable: bool = false
## What it is, for the 3D view: "ring", "floor", "announce_table", "crate", "road_case"...
@export var kind: String = ""
@export var top_color: Color = Color(0.85, 0.85, 0.9)
@export var side_color: Color = Color(0.55, 0.2, 0.25)

const ROPE_INSET := 12.0      ## Ropes sit this far in from the ring's edge.
const ROPE_HEIGHT := 95.0     ## Height of the top rope above the mat.
const ROPE_HEIGHTS := [30.0, 55.0, 80.0]
const SAG_MAX := 42.0         ## The furthest the ropes stretch out.
const SAG_SPRING := 520.0     ## How hard stretched ropes pull back straight...
const SAG_DAMPING := 7.0      ## ...and how fast the twang dies down.
const SAG_FOLLOW := 420.0     ## Pixels a second the ropes give as someone leans back into them.

var rope_shake: float = 0.0  ## 1 right after a bounce, fades to 0. The 3D ropes read this too.
## How far each side's ropes are pushed out of the ring right now, in pixels
## (right, left, front, back; see rope_index()). Below 0 they've sprung back
## in past straight. The 3D ropes bend by this much (arena.gd).
var rope_sag: Array[float] = [0.0, 0.0, 0.0, 0.0]
## Where along each side the ropes are pushed: -1 at one post, 1 at the other
## (back to front for the side ropes, left to right for the front and back).
var rope_sag_at: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _sag_speed: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _sag_pressed: Array[float] = [0.0, 0.0, 0.0, 0.0]  ## Leant on this physics frame: how hard.
var broken: bool = false      ## A breakable block someone went through.
## Props (anything but the ring and the floor) each get their own physics
## layer, so a wrestler can stand on one prop without bumping into another
## that's at the same x but further back. Set by main.gd (0 = not a prop).
var prop_layer: int = 0

signal broke  ## Someone went through it.


func _ready() -> void:
	if Engine.is_editor_hint():
		return  # Only build collision when the game runs.
	add_to_group("stage_blocks")  # Wrestlers and items look for things to stand on here.
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, thickness)
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.position = Vector2(0, thickness / 2.0)
	add_child(collision)


func _process(delta: float) -> void:
	if rope_shake > 0.0:
		rope_shake = maxf(rope_shake - delta * 2.5, 0.0)
		queue_redraw()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not has_ropes:
		return
	# Each side's ropes are a spring: leant on, they give; let go, they twang
	# back past straight and wobble out.
	for i in 4:
		if _sag_pressed[i] > 0.0:
			var before := rope_sag[i]
			rope_sag[i] = move_toward(rope_sag[i], _sag_pressed[i], SAG_FOLLOW * delta)
			_sag_speed[i] = (rope_sag[i] - before) / delta
			_sag_pressed[i] = 0.0
		elif rope_sag[i] != 0.0 or _sag_speed[i] != 0.0:
			_sag_speed[i] += (-SAG_SPRING * rope_sag[i] - SAG_DAMPING * _sag_speed[i]) * delta
			rope_sag[i] = clampf(rope_sag[i] + _sag_speed[i] * delta, -SAG_MAX * 0.6, SAG_MAX)
			if absf(rope_sag[i]) < 0.05 and absf(_sag_speed[i]) < 2.0:
				rope_sag[i] = 0.0
				_sag_speed[i] = 0.0


# --- Rope helpers, used by wrestler.gd ---

func rope_left() -> float:
	return global_position.x - width / 2.0 + ROPE_INSET


func rope_right() -> float:
	return global_position.x + width / 2.0 - ROPE_INSET


## The front and back ropes, in depth (+ is toward the camera).
func rope_front() -> float:
	return depth / 2.0 - ROPE_INSET


func rope_back() -> float:
	return -depth / 2.0 + ROPE_INSET


## Is the point at `x`, `z` (depth) over this block?
func covers(x: float, z: float) -> bool:
	return not broken and absf(x - global_position.x) <= width / 2.0 and covers_depth(z)


## Is depth `z` within this block, front to back?
func covers_depth(z: float) -> bool:
	return absf(z - depth_center) <= depth / 2.0


## Smash it (see `breakable`): its collision goes, so whoever's on it drops
## through to the floor.
func break_apart() -> void:
	if broken:
		return
	broken = true
	collision_layer = 0
	broke.emit()


## Inside all four ropes?
func inside_ropes(x: float, z: float) -> bool:
	return x > rope_left() and x < rope_right() and z > rope_back() and z < rope_front()


## True if a wrestler with feet at `feet_y` would run into the ropes.
func is_below_top_rope(feet_y: float) -> bool:
	return feet_y > global_position.y - ROPE_HEIGHT and feet_y <= global_position.y + 2.0


## Someone hit the ropes. With a `side` (see rope_index()), those ropes give
## at `x`, `z` and bounce back, by `strength` (1 = running into them).
func shake_ropes(side: Vector2 = Vector2.ZERO, x: float = 0.0, z: float = 0.0, strength: float = 1.0) -> void:
	rope_shake = 1.0
	if side == Vector2.ZERO or not has_ropes:
		return
	var i := rope_index(side)
	rope_sag_at[i] = _along(side, x, z)
	_sag_speed[i] += 260.0 * strength


## Leaning back into the `side` ropes at `x`, `z` this frame: they stretch out
## to `amount` pixels (and spring back once nobody's on them).
func press_ropes(side: Vector2, x: float, z: float, amount: float) -> void:
	if not has_ropes:
		return
	var i := rope_index(side)
	rope_sag_at[i] = _along(side, x, z)
	_sag_pressed[i] = maxf(_sag_pressed[i], minf(amount, SAG_MAX))


## Let go of stretched ropes with a fling: they snap back in hard.
func snap_ropes(side: Vector2) -> void:
	if not has_ropes:
		return
	var i := rope_index(side)
	_sag_pressed[i] = 0.0
	_sag_speed[i] = -rope_sag[i] * 18.0
	rope_shake = 1.0


## 0 for the right-hand ropes (1, 0), 1 the left (-1, 0), 2 the front (0, 1), 3 the back (0, -1).
static func rope_index(side: Vector2) -> int:
	if side.x > 0.0:
		return 0
	if side.x < 0.0:
		return 1
	return 2 if side.y > 0.0 else 3


## How far along the `side` ropes the point at `x`, `z` is: -1 to 1.
func _along(side: Vector2, x: float, z: float) -> float:
	if side.x != 0.0:
		return clampf(z / (depth / 2.0 - ROPE_INSET), -0.9, 0.9)
	return clampf((x - global_position.x) / (width / 2.0 - ROPE_INSET), -0.9, 0.9)


func _draw() -> void:
	draw_rect(Rect2(-width / 2.0, 0, width, thickness), side_color)
	draw_rect(Rect2(-width / 2.0, 0, width, minf(10.0, thickness)), top_color)
	if not has_ropes:
		return
	var left := -width / 2.0 + ROPE_INSET
	var right := width / 2.0 - ROPE_INSET
	# Turnbuckle posts.
	for x in [left, right]:
		draw_rect(Rect2(x - 5, -ROPE_HEIGHT, 10, ROPE_HEIGHT), Color(0.3, 0.3, 0.35))
		draw_rect(Rect2(x - 7, -ROPE_HEIGHT - 4, 14, 10), Color(0.9, 0.75, 0.2))
	# Ropes, which wobble after someone bounces off them.
	var wobble := sin(Time.get_ticks_msec() / 25.0) * 8.0 * rope_shake
	for h in ROPE_HEIGHTS:
		var points := PackedVector2Array()
		for i in 17:
			var u := i / 16.0
			points.append(Vector2(lerpf(left, right, u), -h + sin(u * PI) * wobble))
		draw_polyline(points, Color(0.9, 0.2, 0.25, 0.6), 3.0)
