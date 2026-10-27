class_name StoryPuppet
extends Sprite3D
## Someone in a cut-scene who never fights: the referee, the boss, Cole in a
## hospital bed, a body going into a coffin. A sprite cut from a wrestler
## sheet, standing in one pose, or walking about with the walk cycle (see
## StoryMode._walk_puppet()). Its position is its feet.

var facing: int = 1:
	set(v):
		facing = v
		flip_h = v < 0
var walking: bool = false
var _pose: int = WrestlerView.Frame.IDLE
var _cycle: float = 0.0


func _init(sheet: Texture2D, size := 1.0) -> void:
	texture = sheet
	hframes = WrestlerView.Frame.size()
	pixel_size = 0.025 * size
	alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shaded = true
	offset = Vector2(0, 24)  # Feet at the bottom of the 48-pixel frame.
	frame = _pose


## Stand (or lie) in one of WrestlerView's frames: "idle", "taunt", "lie_up"...
func pose(name: String) -> void:
	_pose = WrestlerView.Frame.get(name.to_upper(), WrestlerView.Frame.IDLE)
	if not walking:
		frame = _pose


## One frame of walking toward `to`, `speed` meters a second.
func step_toward(to: Vector3, speed: float, delta: float) -> void:
	walking = true
	if absf(to.x - position.x) > 0.02:
		facing = 1 if to.x > position.x else -1
	position = position.move_toward(to, speed * delta)
	_cycle = fposmod(_cycle + delta / WrestlerView.WALK_CYCLE_TIME, 1.0)
	frame = WrestlerView.WALK_CYCLE[int(_cycle * WrestlerView.WALK_CYCLE.size()) % WrestlerView.WALK_CYCLE.size()]


func stop() -> void:
	walking = false
	frame = _pose
