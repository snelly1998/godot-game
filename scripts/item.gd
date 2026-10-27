class_name Item
extends Node2D
## A weapon that drops into the match: a steel chair, a table or a ladder.
## Like the wrestlers, it lives on the flat 2D plane, and the 3D arena shows
## it as a pixel sprite (see Arena.add_item_view()).
##
##  Chair  - walk up and press grab to pick it up. Strike swings it, heavy
##           throws it, grab drops it. It bends out of shape after a few shots.
##  Table  - stands where it lands. Slam someone (or knock them flat) on top
##           of it and they go straight through it, which hurts a lot.
##  Ladder - stands where it lands. Press up next to it to climb, then jump
##           off the top. The higher you dive from, the harder you hit.

enum Kind { CHAIR, TABLE, LADDER }
enum Mode { FALLING, RESTING, CARRIED, THROWN, BROKEN }

## Size on the 2D plane (feet at the bottom middle, like a wrestler).
## A folding chair, a full-size wrestling table, and an A-frame ladder well over a wrestler's height.
const SIZES := {Kind.CHAIR: Vector2(40, 55), Kind.TABLE: Vector2(150, 58), Kind.LADDER: Vector2(90, 240)}
const GRAVITY := 1900.0
const CHAIR_HITS := 4                  ## Chair shots before the chair is wrecked.
const THROWN_CHAIR := {                ## A thrown chair hits like this.
	"type": "strike", "damage": 10.0, "base_knockback": 300.0, "knockback_growth": 6.0, "angle": 30.0,
}
const TABLE_DAMAGE := 8.0              ## Extra damage for going through a table...
const TABLE_DOWN_TIME := 0.6           ## ...and extra time lying in the wreckage.

var kind: Kind = Kind.CHAIR
var mode: Mode = Mode.FALLING
var velocity := Vector2.ZERO
var holder: Wrestler = null            ## Who's carrying it (chairs only).
var thrower: Wrestler = null           ## Who threw it, so it can't hit them.
var hits_left: int = CHAIR_HITS
var spin: float = 0.0                  ## Rotation while flying, for the 3D view.
var stages: Array = []                 ## The ring and the floor, to land on. Set by main.gd.
var _broken_time: float = 0.0


func _ready() -> void:
	add_to_group("items")


func size() -> Vector2:
	return SIZES[kind]


## The top of the ladder, where a climber's feet end up.
func top_y() -> float:
	return global_position.y - size().y


func can_pick_up() -> bool:
	return kind == Kind.CHAIR and mode == Mode.RESTING


func is_standing() -> bool:
	return mode == Mode.RESTING


func _physics_process(delta: float) -> void:
	match mode:
		Mode.FALLING, Mode.THROWN:
			velocity.y += GRAVITY * (0.5 if mode == Mode.THROWN else 1.0) * delta
			var before := global_position
			global_position += velocity * delta
			spin += delta * 12.0 * signf(velocity.x) if mode == Mode.THROWN else 0.0
			if mode == Mode.THROWN:
				_check_thrown_hit()
			var ground := _ground_below(before.y)
			if velocity.y > 0.0 and not is_nan(ground) and global_position.y >= ground:
				global_position.y = ground
				_land()
			elif global_position.y > 1400.0:
				queue_free()  # Fell off the edge of the world.
		Mode.CARRIED:
			if holder == null or not is_instance_valid(holder):
				drop()
				return
			global_position = holder.global_position + Vector2(22.0 * holder.facing, -36.0)
		Mode.BROKEN:
			_broken_time += delta
			if _broken_time > 0.8:
				queue_free()


## The highest stage surface under us that we were above last frame.
func _ground_below(previous_y: float) -> float:
	var best := NAN
	for s in stages:
		var block := s as StageBlock
		if absf(global_position.x - block.global_position.x) > block.width / 2.0:
			continue
		var top := block.global_position.y
		if previous_y <= top + 1.0 and (is_nan(best) or top < best):
			best = top
	return best


func _land() -> void:
	velocity = Vector2.ZERO
	spin = 0.0
	if mode == Mode.THROWN:
		thrower = null
	mode = Mode.RESTING


func _check_thrown_hit() -> void:
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if w == thrower or not w.is_in_play():
			continue
		var r := Rect2(w.global_position - Vector2(22, 100), Vector2(44, 100))
		if r.has_point(global_position + Vector2(0, -size().y / 2.0)):
			var fake_attacker := thrower if thrower else w
			if w.receive_hit(THROWN_CHAIR, fake_attacker):
				_use_up_hit()
				velocity = Vector2(-velocity.x * 0.2, -250.0)
				mode = Mode.FALLING
				thrower = null
			return


## Pick up (chairs). Returns true if it worked.
func pick_up(by: Wrestler) -> bool:
	if not can_pick_up():
		return false
	holder = by
	mode = Mode.CARRIED
	return true


func drop() -> void:
	holder = null
	if mode == Mode.CARRIED:
		mode = Mode.FALLING
		velocity = Vector2(0, -100)


func throw_from(by: Wrestler) -> void:
	holder = null
	thrower = by
	mode = Mode.THROWN
	global_position = by.global_position + Vector2(30.0 * by.facing, -60.0)
	velocity = Vector2(1000.0 * by.facing, -120.0)  # Flat and fast, about half the ring.


## A chair shot landed. Chairs only take so many.
func _use_up_hit() -> void:
	hits_left -= 1
	if hits_left <= 0:
		smash()


func chair_shot_landed() -> void:
	_use_up_hit()


## Break apart (a table someone went through, or a wrecked chair).
func smash() -> void:
	if holder:
		holder.lose_item()
	holder = null
	mode = Mode.BROKEN
	_broken_time = 0.0
	remove_from_group("items")


## Is `w` (lying down at their feet position) on top of this table?
func is_under(w: Wrestler) -> bool:
	return kind == Kind.TABLE and mode == Mode.RESTING \
			and absf(w.global_position.x - global_position.x) < size().x / 2.0 + 10.0 \
			and absf(w.global_position.y - global_position.y) < 40.0
