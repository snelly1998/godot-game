class_name WrestlerView
extends Node3D
## Shows one Wrestler as a pixel-art sprite in the 3D arena. The real
## wrestler (physics, moves, hitboxes) lives on the flat 2D plane; this node
## just follows it every frame and picks the right sprite.

## Frames in the sprite sheet, left to right (see art/README.txt).
enum Frame { IDLE, WALK_A, WALK_B, RUN, AIR, JAB, LARIAT, UPPERCUT, KICK,
		ELBOW_DROP, GRAB, HURT, BLOCK, DIZZY, KNEE, BOUNCE, LIE_UP, LIE_DOWN, GETUP,
		CLINCH, SUPLEX_LIFT, BRIDGE, PRESS_UP, PRESS_THROW, HEADLOCK, DDT_FALL, TOSS, WHIP, CARRIED,
		BIG_BOOT, HEADBUTT, LEG_SWEEP, STOMP, LEG_DROP, CHAIR_SWING, CLIMB,
		CHAIR_WINDUP, CHAIR_FOLLOW, TAUNT,
		WALK_0, WALK_1, WALK_2, WALK_3, WALK_4, WALK_5, WALK_6, WALK_7,
		RUN_0, RUN_1, RUN_2, RUN_3, RUN_4, RUN_5, BREATHE,
		CROUCH, RISE, APEX, FALL, TUCK,
		JAB_WIND, LARIAT_WIND, UPPERCUT_WIND, BOOT_WIND, HEADBUTT_WIND, SWEEP_WIND,
		SPEAR_WIND, STOMP_WIND, GRAB_WIND, ELBOW_WIND, KICK_WIND, LEGDROP_WIND }

const WALK_CYCLE := [Frame.WALK_0, Frame.WALK_1, Frame.WALK_2, Frame.WALK_3,
		Frame.WALK_4, Frame.WALK_5, Frame.WALK_6, Frame.WALK_7]
const RUN_CYCLE := [Frame.RUN_0, Frame.RUN_1, Frame.RUN_2, Frame.RUN_3, Frame.RUN_4, Frame.RUN_5]

## The thrower's poses for each throw, as [pose, until this far through].
## Past 1.0 is the recovery after the throw lands, which keeps the last pose.
const THROW_POSES := {
	"german_suplex": [[Frame.CLINCH, 0.2], [Frame.SUPLEX_LIFT, 0.6], [Frame.BRIDGE, 99.0]],
	"gorilla_press": [[Frame.CLINCH, 0.2], [Frame.PRESS_UP, 0.75], [Frame.PRESS_THROW, 99.0]],
	"ddt": [[Frame.HEADLOCK, 0.4], [Frame.DDT_FALL, 99.0]],
	"hip_toss": [[Frame.CLINCH, 0.35], [Frame.TOSS, 99.0]],
	"irish_whip": [[Frame.WHIP, 99.0]],
	"falling_powerbomb": [[Frame.PRESS_UP, 1.0], [Frame.PRESS_THROW, 99.0]],
	"sky_toss": [[Frame.CLINCH, 0.3], [Frame.PRESS_UP, 99.0]],
	"air_toss": [[Frame.CLINCH, 0.35], [Frame.TOSS, 99.0]],
	"air_suplex": [[Frame.CLINCH, 0.2], [Frame.SUPLEX_LIFT, 99.0]],
}

## Which frame each move uses.
const MOVE_FRAMES := {
	"jab": Frame.JAB, "lariat": Frame.LARIAT, "running_lariat": Frame.LARIAT,
	"uppercut": Frame.UPPERCUT, "grab": Frame.GRAB, "flying_elbow": Frame.JAB,
	"elbow_drop": Frame.ELBOW_DROP, "dropkick": Frame.KICK,
	"rising_knee": Frame.KNEE, "spear": Frame.RUN, "running_spear": Frame.RUN,
	"big_boot": Frame.BIG_BOOT, "headbutt": Frame.HEADBUTT, "leg_sweep": Frame.LEG_SWEEP,
	"stomp": Frame.STOMP, "leg_drop": Frame.LEG_DROP, "chair_shot": Frame.CHAIR_SWING,
	"signature_boot": Frame.BIG_BOOT, "signature_elbow": Frame.JAB, "signature_rocket": Frame.KICK,
	"signature_spear": Frame.RUN,
}
## The pose held during each move's startup, before it can hit.
const WINDUP_FRAMES := {
	"jab": Frame.JAB_WIND, "flying_elbow": Frame.JAB_WIND,
	"lariat": Frame.LARIAT_WIND, "running_lariat": Frame.LARIAT_WIND,
	"uppercut": Frame.UPPERCUT_WIND, "big_boot": Frame.BOOT_WIND, "headbutt": Frame.HEADBUTT_WIND,
	"leg_sweep": Frame.SWEEP_WIND, "spear": Frame.SPEAR_WIND, "running_spear": Frame.SPEAR_WIND,
	"stomp": Frame.STOMP_WIND, "grab": Frame.GRAB_WIND, "elbow_drop": Frame.ELBOW_WIND,
	"dropkick": Frame.KICK_WIND, "rising_knee": Frame.TUCK, "leg_drop": Frame.LEGDROP_WIND,
}
const WALK_CYCLE_TIME := 0.64          ## One full walk cycle (both steps) at top speed.
const RUN_CYCLE_TIME := 0.42           ## One full stride running off the ropes.
const BREATHE_TIME := 0.7              ## Idle breathing: in, then out.
const LAND_TIME := 0.09                ## Crouch this long after landing.
const FLIP_TIME := 0.38                ## A double jump is a front flip this long.
const APEX_SPEED := 220.0              ## Slower than this up or down = top of the jump.

var wrestler: Wrestler                ## Set by arena.gd.
var _cycle: float = 0.0               ## 0..1 through the walk or run cycle.
var _idle_time: float = 0.0
var _land_left: float = 0.0
var _flip_left: float = 0.0
var _was_on_floor: bool = true
var _last_vy: float = 0.0
var _last_facing: int = 1
var _sprite_y: float = 0.0            ## Sprite height that keeps the feet on the mat.

@onready var pivot: Node3D = $Pivot
@onready var sprite: Sprite3D = $Pivot/Sprite3D
@onready var shield: MeshInstance3D = $Pivot/Shield
@onready var tag: Label3D = $Tag
@onready var stars: Label3D = $Stars
@onready var shadow: MeshInstance3D = $Shadow
@onready var hitbox_debug: MeshInstance3D = $HitboxDebug
@onready var dust: CPUParticles3D = $Dust


func _ready() -> void:
	sprite.texture = wrestler.sprite_sheet
	sprite.pixel_size *= wrestler.sprite_scale
	_sprite_y = 24.0 * sprite.pixel_size
	sprite.position.y = _sprite_y - pivot.position.y  # Keep the feet on the mat.
	_last_facing = wrestler.facing
	sprite.hframes = Frame.size()
	tag.text = wrestler.tag
	tag.modulate = wrestler.body_color.lightened(0.3)
	# Each view needs its own debug material so the colors don't clash.
	hitbox_debug.material_override = hitbox_debug.material_override.duplicate()
	wrestler.slammed.connect(_on_slammed)


## Puff of dust off the canvas. Bigger slams kick up more.
func _on_slammed(strength: float) -> void:
	dust.amount = clampi(int(strength / 12.0), 6, 40)
	dust.global_position = Vector3(position.x, shadow.global_position.y, position.z)
	dust.restart()

func _process(delta: float) -> void:
	visible = wrestler.is_in_play() or wrestler.state == Wrestler.State.APRON
	shadow.visible = visible
	if not visible:
		return
	position = Arena.to_3d(wrestler.global_position, wrestler.depth)

	# 2D's y axis points down and 3D's points up, so rotations flip sign.
	_update_motion(delta)
	pivot.rotation.z = -wrestler.carry_rotation
	if _flip_left > 0.0:
		pivot.rotation.z -= wrestler.facing * TAU * (1.0 - _flip_left / FLIP_TIME)
	sprite.flip_h = wrestler.facing < 0
	sprite.frame = _pick_frame(delta)
	# Squash and stretch ease back to normal, scaled from the feet.
	sprite.scale = sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-16.0 * delta))
	sprite.position.y = _sprite_y * sprite.scale.y - pivot.position.y

	var color := Color.WHITE
	if wrestler.is_flashing():
		color = Color(4, 4, 4)  # Over 1 = brighter than the texture: a hit flash.
	elif wrestler.state == Wrestler.State.DIZZY:
		color = Color(1.3, 1.3, 0.6)
	if wrestler.is_blinking():
		color.a = 0.3
	sprite.modulate = color * wrestler.tint

	# Shake in place during hitlag.
	var shaking := wrestler.is_hitlagged() and wrestler.state == Wrestler.State.HITSTUN
	sprite.position.x = randf_range(-0.04, 0.04) if shaking else 0.0

	shield.visible = wrestler.state == Wrestler.State.SHIELD
	shield.scale = Vector3.ONE * (0.5 + 0.5 * wrestler.shield_ratio())
	stars.visible = wrestler.state == Wrestler.State.DIZZY
	stars.rotation.y += delta * 6.0

	_update_shadow()
	_update_hitbox_debug()


func _pick_frame(delta: float) -> int:
	if wrestler.pose_override != "":
		return Frame.get(wrestler.pose_override.to_upper(), Frame.IDLE)  # A finisher's choreography.
	if wrestler.state == Wrestler.State.NORMAL and wrestler.is_firing():
		return Frame.JAB  # Arm out, pistol pointed.
	if wrestler.state == Wrestler.State.NORMAL and wrestler.loading_gun:
		return Frame.BLOCK  # Fumbling a bullet in.
	match wrestler.state:
		Wrestler.State.ATTACK:
			if wrestler.current_move == "chair_shot":
				# Wind up, swing, follow through (matches the chair's arc).
				var t := wrestler.move_time()
				return Frame.CHAIR_WINDUP if t < 0.12 else (Frame.CHAIR_SWING if t < 0.24 else Frame.CHAIR_FOLLOW)
			if wrestler.move_time() < float(Wrestler.move_data(wrestler.current_move)["startup"]):
				return WINDUP_FRAMES.get(wrestler.current_move, MOVE_FRAMES.get(wrestler.current_move, Frame.JAB))
			return MOVE_FRAMES.get(wrestler.current_move, Frame.JAB)
		Wrestler.State.SHIELD:
			return Frame.BLOCK
		Wrestler.State.GRABBED:
			return Frame.CARRIED if wrestler.is_being_thrown() else Frame.HURT
		Wrestler.State.HITSTUN:
			return Frame.HURT
		Wrestler.State.DIZZY:
			return Frame.DIZZY
		Wrestler.State.HOLDING:
			return Frame.CLINCH
		Wrestler.State.THROWING:
			var t := wrestler.throw_progress()
			for step in THROW_POSES.get(wrestler.current_throw, [[Frame.GRAB, 99.0]]):
				if t < step[1]:
					return step[0]
			return Frame.GRAB
		Wrestler.State.RUNNING:
			if not wrestler.is_on_floor():
				return Frame.RISE if wrestler.velocity.y < 0.0 else Frame.FALL
			_cycle = fposmod(_cycle + delta / RUN_CYCLE_TIME, 1.0)
			return RUN_CYCLE[int(_cycle * RUN_CYCLE.size()) % RUN_CYCLE.size()]
		Wrestler.State.KNOCKDOWN:
			if wrestler.is_bouncing():
				return Frame.BOUNCE
			return Frame.LIE_UP if wrestler.down_face_up else Frame.LIE_DOWN
		Wrestler.State.GETUP:
			return Frame.GETUP
		Wrestler.State.CLIMBING:
			return Frame.PRESS_UP if wrestler.is_reaching() else Frame.CLIMB
		Wrestler.State.APRON:
			return Frame.IDLE
	if not wrestler.is_on_floor():
		if _flip_left > 0.0:
			return Frame.TUCK
		var vy := wrestler.velocity.y
		if vy < -APEX_SPEED:
			return Frame.RISE
		return Frame.APEX if vy < APEX_SPEED else Frame.FALL
	if _land_left > 0.0:
		return Frame.CROUCH
	var speed := absf(wrestler.velocity.x)
	if speed > 20.0:
		# Step faster the faster we move, so the feet don't skate.
		_cycle = fposmod(_cycle + delta / WALK_CYCLE_TIME * clampf(speed / wrestler.run_speed, 0.4, 1.3), 1.0)
		_idle_time = 0.0
		return WALK_CYCLE[int(_cycle * WALK_CYCLE.size()) % WALK_CYCLE.size()]
	# Stopping: finish the current step (to a planted-feet frame) before standing still.
	var step := int(_cycle * WALK_CYCLE.size()) % 4
	if step != 0:
		_cycle = fposmod(_cycle + delta / WALK_CYCLE_TIME, 1.0)
		return WALK_CYCLE[int(_cycle * WALK_CYCLE.size()) % WALK_CYCLE.size()]
	_idle_time += delta
	return Frame.BREATHE if fmod(_idle_time, BREATHE_TIME * 2.0) > BREATHE_TIME else Frame.IDLE


## Takeoffs, landings, double-jump flips and turning around. These only
## change how the sprite looks; the gameplay never waits on them.
func _update_motion(delta: float) -> void:
	_land_left = maxf(_land_left - delta, 0.0)
	_flip_left = maxf(_flip_left - delta, 0.0)
	var on_floor := wrestler.is_on_floor()
	var free := wrestler.state == Wrestler.State.NORMAL or wrestler.state == Wrestler.State.RUNNING
	var vy := wrestler.velocity.y
	if free and on_floor and not _was_on_floor:
		_land_left = LAND_TIME
		_flip_left = 0.0
		var impact := clampf(_last_vy / wrestler.max_fall_speed, 0.3, 1.0)
		sprite.scale = Vector3(1.0 + 0.22 * impact, 1.0 - 0.22 * impact, 1.0)
	elif free and not on_floor and vy < -400.0 and vy < _last_vy - 120.0:
		# Just jumped: stretch up. A jump that starts in the air is a flip.
		sprite.scale = Vector3(0.85, 1.18, 1.0)
		if not _was_on_floor:
			_flip_left = FLIP_TIME
	if wrestler.state != Wrestler.State.NORMAL:
		_flip_left = 0.0
	if wrestler.facing != _last_facing and free and on_floor:
		sprite.scale.x = 0.6  # Pivot on the spot instead of snapping round.
	_last_facing = wrestler.facing
	_was_on_floor = on_floor
	_last_vy = vy


## A soft dark blob on whatever is under the wrestler (ring, floor or a table).
func _update_shadow() -> void:
	var ground_y := NAN
	for node in wrestler.get_tree().get_nodes_in_group("stage_blocks"):  # The ring, the floor, the props.
		var block := node as StageBlock
		if block.covers(wrestler.global_position.x, wrestler.depth) \
				and wrestler.global_position.y <= block.global_position.y + 2.0 \
				and (is_nan(ground_y) or block.global_position.y < ground_y):
			ground_y = block.global_position.y
	if is_nan(ground_y):
		shadow.visible = false
		return
	var ground := Arena.to_3d(Vector2(wrestler.global_position.x, ground_y))
	var height := position.y - ground.y
	shadow.global_position = Vector3(position.x, ground.y + 0.01, position.z)
	shadow.scale = Vector3.ONE * clampf(1.0 - height * 0.25, 0.4, 1.0)


func _update_hitbox_debug() -> void:
	hitbox_debug.visible = wrestler.show_hitboxes and wrestler.is_hitbox_active()
	if not hitbox_debug.visible:
		return
	var r := wrestler.hitbox_rect()  # In 2D pixels, relative to the feet.
	var c := r.get_center()
	hitbox_debug.position = Vector3(c.x, -c.y, 0) / Arena.PIXELS_PER_METER
	hitbox_debug.scale = Vector3(r.size.x / Arena.PIXELS_PER_METER, r.size.y / Arena.PIXELS_PER_METER, 0.3)
	var grab := wrestler.current_move == "grab"
	(hitbox_debug.material_override as StandardMaterial3D).albedo_color = \
			Color(0.8, 0.3, 1.0, 0.35) if grab else Color(1.0, 0.2, 0.2, 0.35)
