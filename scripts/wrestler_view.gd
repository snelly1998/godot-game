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
		CHAIR_WINDUP, CHAIR_FOLLOW, TAUNT }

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
const WALK_FRAME_TIME := 0.12

var wrestler: Wrestler                ## Set by arena.gd.
var _walk_time: float = 0.0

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
	sprite.position.y = 24.0 * sprite.pixel_size - pivot.position.y  # Keep the feet on the mat.
	sprite.hframes = Frame.size()
	tag.text = wrestler.tag
	tag.modulate = wrestler.body_color.lightened(0.3)
	# Each view needs its own debug material so the colors don't clash.
	hitbox_debug.material_override = hitbox_debug.material_override.duplicate()
	wrestler.slammed.connect(_on_slammed)


## Puff of dust off the canvas. Bigger slams kick up more.
func _on_slammed(strength: float) -> void:
	dust.amount = clampi(int(strength / 12.0), 6, 40)
	dust.global_position = Vector3(position.x, shadow.global_position.y, 0.0)
	dust.restart()

func _process(delta: float) -> void:
	visible = wrestler.is_in_play()
	shadow.visible = visible
	if not visible:
		return
	position = Arena.to_3d(wrestler.global_position)

	# 2D's y axis points down and 3D's points up, so rotations flip sign.
	pivot.rotation.z = -wrestler.carry_rotation
	sprite.flip_h = wrestler.facing < 0
	sprite.frame = _pick_frame(delta)

	var color := Color.WHITE
	if wrestler.is_flashing():
		color = Color(4, 4, 4)  # Over 1 = brighter than the texture: a hit flash.
	elif wrestler.state == Wrestler.State.DIZZY:
		color = Color(1.3, 1.3, 0.6)
	if wrestler.is_blinking():
		color.a = 0.3
	sprite.modulate = color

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
	match wrestler.state:
		Wrestler.State.ATTACK:
			if wrestler.current_move == "chair_shot":
				# Wind up, swing, follow through (matches the chair's arc).
				var t := wrestler.move_time()
				return Frame.CHAIR_WINDUP if t < 0.12 else (Frame.CHAIR_SWING if t < 0.24 else Frame.CHAIR_FOLLOW)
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
			return Frame.RUN
		Wrestler.State.KNOCKDOWN:
			if wrestler.is_bouncing():
				return Frame.BOUNCE
			return Frame.LIE_UP if wrestler.down_face_up else Frame.LIE_DOWN
		Wrestler.State.GETUP:
			return Frame.GETUP
		Wrestler.State.CLIMBING:
			return Frame.CLIMB
	if not wrestler.is_on_floor():
		return Frame.AIR
	if absf(wrestler.velocity.x) > 20.0:
		_walk_time += delta
		var step := int(_walk_time / WALK_FRAME_TIME) % 4
		return [Frame.WALK_A, Frame.IDLE, Frame.WALK_B, Frame.IDLE][step]
	_walk_time = 0.0
	return Frame.IDLE


## A soft dark blob on whatever is under the wrestler (ring or floor).
## We find the ground with a 2D raycast, since that's where the physics is.
func _update_shadow() -> void:
	var from := wrestler.global_position
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 2000), 1)
	var hit := wrestler.get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		shadow.visible = false
		return
	var ground := Arena.to_3d(hit["position"])
	var height := position.y - ground.y
	shadow.global_position = Vector3(position.x, ground.y + 0.01, 0.0)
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
