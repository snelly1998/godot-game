class_name RingCamera
extends Camera3D
## Follows the wrestlers like a TV camera: keeps them in frame, pulls back
## when they're far apart, and shakes on big hits. It looks down on the ring
## at an angle, so you can see how far toward or away from it everyone is.

@export var min_distance: float = 5.5
@export var max_distance: float = 10.0
@export var height: float = 1.1           ## How far above the action the camera sits...
@export var tilt: float = 0.42            ## ...plus this much per meter away, so it looks down on the ring.
@export var follow_speed: float = 3.0     ## Higher = snappier.

var wrestlers: Array = []                 ## Set by arena.gd.
var cinematic: bool = false               ## Move in close for a finisher (main.gd).
var extra_points: Array = []              ## More things to keep in shot (the Cash Grab briefcase).
var max_height: float = 3.0               ## Highest the camera follows anyone up (more on top of Hell in a Cell)...
var max_z: float = 3.0                    ## ...and how far toward it.
var x_center: float = 0.0                 ## The middle of where the fight is (No Holds Barred: backstage is off to the side).
## A cut-scene shot (story.gd): {"focus": Vector3, "distance": float}, plus
## optional "tilt", "side" (sideways offset, for an angle), "speed" and
## "cut" (true: jump straight there).
## Empty = follow the action as usual.
var shot: Dictionary = {}
var _side: float = 0.0
var _tilt: float = -1.0
var _focus := Vector3(0, 0.6, 0)
var _distance: float = 8.0
var _trauma: float = 0.0                  ## 0 to 1. Shake strength, fades out.
var _punch: float = 0.0                   ## 0 to 1. A quick zoom-in on a big hit, snaps back.
var _yaw: float = 0.0                     ## Swings round to a low side angle for finishers.
var _base_fov: float = 45.0
var _snap: bool = false


func _ready() -> void:
	_base_fov = fov


func add_shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## Jump straight to the action next frame instead of easing over (a cut).
func snap() -> void:
	_snap = true


## Kick the zoom in for a moment (0.2 for a lariat, 1 for a finisher).
func punch(amount: float) -> void:
	_punch = minf(maxf(_punch, amount), 1.0)


func _process(delta: float) -> void:
	var points: Array[Vector3] = []
	for w in wrestlers:
		if w.is_in_play():
			points.append(Arena.to_3d(w.global_position, w.depth) + Vector3(0, 0.6, 0))
	for p in extra_points:
		points.append(p)
	if points.is_empty():
		points.append(Vector3(0, 0.6, 0))

	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var center := (low + high) / 2.0
	center.x = clampf(center.x, x_center - 4.5, x_center + 4.5)   # Don't chase people off into the void.
	center.y = clampf(center.y, -1.0, max_height)
	center.z = clampf(center.z, -2.5, max_z)
	var spread := maxf(maxf(high.x - low.x, (high.y - low.y) * 1.6), (high.z - low.z) * 1.4)
	var target_distance := clampf(min_distance + spread * 0.5, min_distance, max_distance)
	if cinematic:
		# Close in, but pull back enough to keep a high flyer in the shot.
		target_distance = min_distance * 0.62 + spread * 0.55 + maxf(high.y - low.y - 1.0, 0.0) * 0.9

	var speed := follow_speed * (2.6 if cinematic else 1.0)
	var target_side := 0.0
	var target_tilt := tilt
	if not shot.is_empty():
		center = shot["focus"]
		target_distance = shot["distance"]
		target_side = shot.get("side", 0.0)
		target_tilt = shot.get("tilt", tilt)
		speed = shot.get("speed", follow_speed)

	# Ease toward the target instead of snapping (frame-rate independent).
	var t := 1.0 - exp(-speed * delta)
	if shot.get("cut", false) or _snap:  # Jump straight there (a new scene).
		t = 1.0
		shot.erase("cut")
		_snap = false
	if _tilt < 0.0:
		_tilt = tilt
	_focus = _focus.lerp(center, t)
	_distance = lerpf(_distance, target_distance, t)
	_side = lerpf(_side, target_side, t)
	_tilt = lerpf(_tilt, target_tilt, t)

	# Finishers: swing round to a lower, more dramatic angle.
	_yaw = lerpf(_yaw, 0.38 if cinematic else 0.0, 1.0 - exp(-2.5 * delta))
	var lift := (height + _distance * _tilt) * (1.0 - 0.45 * _yaw / 0.38)
	position = _focus + Vector3(sin(_yaw) * _distance + _side, lift, cos(_yaw) * _distance)
	look_at(_focus + Vector3(0, 0.1, 0))
	_punch = maxf(_punch - delta * 4.0, 0.0)
	fov = _base_fov * (1.0 - 0.14 * _punch * _punch)

	# Screen shake. Squaring the trauma makes small hits subtle, big ones wild.
	_trauma = maxf(_trauma - delta * 1.5, 0.0)
	var shake := _trauma * _trauma * 0.25
	h_offset = randf_range(-shake, shake)
	v_offset = randf_range(-shake, shake)
